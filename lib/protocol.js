// Protocol logic shared by the voter app, EA, trustees, tallier and auditor.
"use strict";
const c = require("./crypto");

// ---------- election parameters
function paramsHash(p) {
  const keyH = c.H(p.YE[0], p.YE[1], p.YC[0], p.YC[1]);
  const modeH = c.H(p.vmin, p.vmax, p.uniq, p.sq, p.smin, p.smax);
  return c.H(p.eid, keyH, modeH, p.Kep, p.weighted);
}
function paramInputs(p) {
  return {
    eid: p.eid, Kep: p.Kep, weighted: p.weighted, YE: p.YE, YC: p.YC,
    vmin: p.vmin, vmax: p.vmax, uniq: p.uniq, sq: p.sq, smin: p.smin, smax: p.smax,
  };
}
// Plain check of the choice space (the circuit enforces the same rules).
function validBallot(p, v, w) {
  if (v.some((x) => x < p.vmin || x > p.vmax)) return false;
  if (p.uniq && new Set(v.map(String)).size !== v.length) return false;
  const s = v.reduce((a, x) => a + (p.sq ? x * x : x), 0n);
  const smax = p.weighted ? BigInt(w) : p.smax;
  return s >= p.smin && s <= smax;
}

// ---------- voter credential (Phase 1)
function newVoter(w = 1n) {
  const sk = c.randField();
  const idc = c.H(sk);
  return { sk, w: BigInt(w), idc, leaf: c.H(idc, BigInt(w)) };
}
const nullifier = (sk, eid) => c.H(sk, eid);
// nf * H with H = pedersenH() (unknown dlog to G); matches NULLIFIER_BASE() in lib.circom.
const nfPoint = (sk, eid) => c.mulRaw(c.pedersenH(), nullifier(sk, eid));

function makeEscrow(voter, p) {
  const ct = c.enc(nfPoint(voter.sk, p.eid), p.YC);
  return {
    esc: c.ctFlat(ct),
    input: {
      paramsHash: paramsHash(p), idc: voter.idc, esc: c.ctFlat(ct),
      ...paramInputs(p), sk: voter.sk, r: ct.r,
    },
  };
}

// Leaf of the escrow tree: H(escrow) with Poseidon(4).
const escLeaf = (escFlat) => c.H(...escFlat.map(BigInt));

// ---------- cancellation entry (Phase 4): re-randomised escrow + proof input
function makeCancelEntry(escFlat, p, escTree, leafIndex) {
  const r = c.randScalar();
  const out = c.ctFlat(c.rerand(c.ctFromFlat(escFlat), p.YC, r));
  const path = escTree.proof(leafIndex);
  return {
    entry: out,
    input: {
      paramsHash: paramsHash(p), escRoot: escTree.root(), out, ...paramInputs(p),
      esc: escFlat.map(BigInt), pathElements: path.pathElements, pathIndices: path.pathIndices, r,
    },
  };
}

// ---------- ballot (Phase 2)
function makeBallot(voter, p, tree, leafIndex, epoch, v) {
  v = v.map(BigInt);
  if (!validBallot(p, v, voter.w)) throw new Error("ballot outside the choice space");
  const enf = c.enc(nfPoint(voter.sk, p.eid), p.YC);
  const tau = c.H(...c.ctFlat(enf)); // hash of the encrypted nullifier: fresh per ballot, not derivable from sk
  const cts = v.map((x) => c.encValue(x, p.YE));
  const path = tree.proof(leafIndex);
  const root = tree.root();
  const pub = {
    paramsHash: paramsHash(p), root, tau, epoch: BigInt(epoch),
    enf: c.ctFlat(enf), ballot: cts.map(c.ctFlat),
  };
  const input = {
    ...pub, ...paramInputs(p),
    sk: voter.sk, w: voter.w, pathElements: path.pathElements, pathIndices: path.pathIndices,
    v, r: cts.map((x) => x.r), rnf: enf.r,
  };
  return { pub, input };
}

// ---------- tally helpers (Phase 5, version 1: tags without mixing; Phase 6)
// trustee keys: { E: {shares, vk}, C: {shares, vk}, Z: {shares, vk} }
function blindAndTag(enfFlat, keys, Qz, Qc, tag) {
  const ct = c.ctFromFlat(enfFlat);
  const lz = c.lagrangeAt0(Qz);
  // each trustee k in Qz: (z_k a, z_k b) with one DLEQ against Z_k = z_k G
  const blind = Qz.map((k) => {
    const d = c.proveDLEQ(keys.Z.shares[k], [c.gen(), ct.c1, ct.c2], tag);
    return { k, za: d.vals[1], zb: d.vals[2], proof: d.proof };
  });
  let a = c.ZERO;
  let b = c.ZERO;
  blind.forEach((x, i) => {
    a = c.add(a, c.mul(x.za, lz[i]));
    b = c.add(b, c.mul(x.zb, lz[i]));
  });
  // decrypt (a, b) under YC with trustees in Qc
  const lc = c.lagrangeAt0(Qc);
  const decs = Qc.map((k) => {
    const d = c.proveDLEQ(keys.C.shares[k], [c.gen(), a], tag);
    return { k, d: d.vals[1], proof: d.proof };
  });
  let S = c.ZERO;
  decs.forEach((x, i) => (S = c.add(S, c.mul(x.d, lc[i]))));
  const T = c.sub(b, S);
  return { blind, decs, T };
}

// Group ballots by tag, drop cancelled tags, keep the latest posting index.
function filterLatest(ballots, tags, cancelledTags = new Set()) {
  const best = new Map();
  ballots.forEach((bl, i) => {
    const key = c.ptKey(tags[i]);
    if (cancelledTags.has(key)) return;
    const cur = best.get(key);
    if (!cur || ballots[cur].index < bl.index) best.set(key, i);
  });
  return [...best.values()].sort((x, y) => ballots[x].index - ballots[y].index);
}

function aggregate(ballotsCts, C) {
  const A = Array.from({ length: C }, () => ({ c1: c.ZERO, c2: c.ZERO }));
  for (const b of ballotsCts) for (let j = 0; j < C; j++) A[j] = c.ctAdd(A[j], c.ctFromFlat(b[j]));
  return A;
}

const CANCEL_TAG = 1000000n; // Fiat-Shamir domain offset for cancellation-list tags

module.exports = {
  CANCEL_TAG, escLeaf, makeCancelEntry,
  paramsHash, paramInputs, validBallot, newVoter, nullifier, nfPoint, makeEscrow, makeBallot,
  blindAndTag, filterLatest, aggregate,
};
