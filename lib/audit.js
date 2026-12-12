// Public auditor: re-checks everything that is not proven on-chain
// (escrow proofs and escrow leaves, tag derivation, cancellations, filtering,
// aggregation) from chain events and the published transcript.
"use strict";
const c = require("./crypto");
const pr = require("./protocol");
const { verify } = require("./prover");

const big = (x) => BigInt(x);
const pt = (p) => [big(p[0]), big(p[1])];

// Serialise with BigInts as decimal strings.
function serialise(obj) {
  return JSON.stringify(obj, (_, v) => (typeof v === "bigint" ? v.toString() : v));
}

// batches: [{ leaves, escLeaves, idc, w, esc, proofs }]
async function auditRegistration(batches, paramsHashValue, escrowDir) {
  let checked = 0;
  for (const b of batches) {
    for (let i = 0; i < b.leaves.length; i++) {
      if (big(b.leaves[i]) === 0n) {
        if (b.escLeaves && big(b.escLeaves[i]) !== 0n) throw new Error("escrow leaf without voter leaf");
        continue;
      }
      if (c.H(big(b.idc[i]), big(b.w[i])) !== big(b.leaves[i])) throw new Error("leaf does not match idc/w");
      if (b.escLeaves && pr.escLeaf(b.esc[i]) !== big(b.escLeaves[i])) throw new Error("escrow leaf does not match the escrow");
      const pub = [paramsHashValue, b.idc[i], ...b.esc[i]].map(String);
      if (!(await verify(escrowDir, "escrow", b.proofs[i], pub))) throw new Error("escrow proof invalid");
      checked++;
    }
  }
  return checked;
}

// Re-derive one tag from an encrypted nullifier and its transcript entry.
function verifyTagEntry(ct, e, vkZ, vkC, Qz, Qc, tag) {
  const lz = c.lagrangeAt0(Qz);
  const lc = c.lagrangeAt0(Qc);
  let a = c.ZERO;
  let b = c.ZERO;
  e.blind.forEach((x, n) => {
    const za = pt(x.za);
    const zb = pt(x.zb);
    const ok = c.verifyDLEQ([c.gen(), ct.c1, ct.c2], [pt(vkZ[x.k]), za, zb], { c: big(x.proof.c), s: big(x.proof.s) }, tag);
    if (!ok || x.k !== Qz[n]) throw new Error("bad blinding proof");
    a = c.add(a, c.mul(za, lz[n]));
    b = c.add(b, c.mul(zb, lz[n]));
  });
  let S = c.ZERO;
  e.decs.forEach((x, n) => {
    const d = pt(x.d);
    const ok = c.verifyDLEQ([c.gen(), a], [pt(vkC[x.k]), d], { c: big(x.proof.c), s: big(x.proof.s) }, tag);
    if (!ok || x.k !== Qc[n]) throw new Error("bad decryption proof");
    S = c.add(S, c.mul(d, lc[n]));
  });
  const T = c.sub(b, S);
  if (!c.eq(T, pt(e.T))) throw new Error("tag mismatch");
  return T;
}

// Version-1 filter audit. cancel: posted cancellation entries (flat[4]).
function auditFilter({ ballots, cancel = [], transcript, vkZ, vkC, postedAggregate, C }) {
  const { Qz, Qc, entries, kept, cancelEntries = [] } = transcript;
  if (entries.length !== ballots.length) throw new Error("transcript does not cover every ballot");
  if (cancelEntries.length !== cancel.length) throw new Error("transcript does not cover every cancellation");
  const tags = ballots.map((bl, i) => {
    if (entries[i].index !== bl.index) throw new Error("ballot order mismatch");
    return verifyTagEntry(c.ctFromFlat(bl.enf), entries[i], vkZ, vkC, Qz, Qc, BigInt(bl.index));
  });
  const cancelled = new Set(
    cancel.map((f, i) => c.ptKey(verifyTagEntry(c.ctFromFlat(f), cancelEntries[i], vkZ, vkC, Qz, Qc, pr.CANCEL_TAG + BigInt(i))))
  );
  const keptCheck = pr.filterLatest(ballots, tags, cancelled);
  if (keptCheck.join(",") !== kept.join(",")) throw new Error("filter result differs");
  const A = pr.aggregate(kept.map((i) => ballots[i].ballot), C);
  const flat = A.flatMap(c.ctFlat).map(String);
  if (flat.join(",") !== postedAggregate.map(String).join(",")) throw new Error("posted aggregate differs");
  return { ballots: ballots.length, counted: kept.length, cancelled: cancelled.size };
}

module.exports = { serialise, auditRegistration, verifyTagEntry, auditFilter };
