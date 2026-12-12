// Phase 5, version 2: mix, tag, cancel, keep the latest ballot per credential.
//
//   1. Build one tuple per posted ballot: (E_nf, E_idx bits, ballot), where the
//      posting index is encrypted bit by bit (trivially, so anyone can rebuild it).
//   2. m mixers shuffle the tuples, and separately the cancellation list, with proofs.
//   3. Trustees blind every encrypted nullifier with z and decrypt it to the tag z*nf*G.
//   4. Tuples whose tag appears in the cancellation list are dropped.
//   5. Within each group of equal tags, threshold comparisons on the encrypted
//      indices find the latest ballot; only "newer or not" is revealed.
//   6. Output: the ballot ciphertexts of the kept tuples.
//
// Nothing links an output tuple to a posted ballot unless every mixer colludes.
"use strict";
const c = require("./crypto");
const h = require("./hom");
const pr = require("./protocol");
const { shuffleProve, shuffleVerify } = require("./shuffle");
const { greaterThan, verifyGreaterThan } = require("./cgate");

const CANCEL_TAG = pr.CANCEL_TAG;

const kappaFor = (n) => Math.max(1, (Math.max(n, 1) - 1).toString(2).length);
const bitsOf = (v, k) => Array.from({ length: k }, (_, i) => (v >> i) & 1);

function buildTuples(ballots, kappa) {
  return ballots.map((bl) => [
    c.ctFromFlat(bl.enf),
    ...bitsOf(bl.index, kappa).map((b) => h.trivial(BigInt(b))),
    ...bl.ballot.map(c.ctFromFlat),
  ]);
}
const schema = (kappa, C, YE, YC) => [YC, ...Array(kappa).fill(YC), ...Array(C).fill(YE)];
const idxBits = (t, kappa) => t.slice(1, 1 + kappa);

function verifyTag(ct, entry, vkZ, vkC, Qz, Qc, tag) {
  const lz = c.lagrangeAt0(Qz);
  let a = c.ZERO;
  let b = c.ZERO;
  if (entry.blind.length !== Qz.length || entry.decs.length !== Qc.length) throw new Error("tag: wrong quorum size");
  entry.blind.forEach((x, n) => {
    if (x.k !== Qz[n]) throw new Error("tag: unexpected blinding trustee");
    if (!c.verifyDLEQ([c.gen(), ct.c1, ct.c2], [vkZ[x.k], x.za, x.zb], x.proof, tag)) throw new Error(`tag: bad blinding proof by ${x.k}`);
    a = c.add(a, c.mul(x.za, lz[n]));
    b = c.add(b, c.mul(x.zb, lz[n]));
  });
  const lc = c.lagrangeAt0(Qc);
  let S = c.ZERO;
  entry.decs.forEach((x, n) => {
    if (x.k !== Qc[n]) throw new Error("tag: unexpected decryption trustee");
    if (!c.verifyDLEQ([c.gen(), a], [vkC[x.k], x.d], x.proof, tag)) throw new Error(`tag: bad decryption proof by ${x.k}`);
    S = c.add(S, c.mul(x.d, lc[n]));
  });
  const T = c.sub(b, S);
  if (!c.eq(T, entry.T)) throw new Error("tag: recorded tag differs");
  return T;
}

function groupsOf(tags, cancelled) {
  const groups = new Map();
  tags.forEach((T, i) => {
    const k = c.ptKey(T);
    if (cancelled.has(k)) return;
    if (!groups.has(k)) groups.set(k, []);
    groups.get(k).push(i);
  });
  return [...groups.values()];
}

/**
 * Run Phase 5.
 * @param ballots  [{ index, enf: flat[4], ballot: [flat[4]] x C }] in posting order (from chain events)
 * @param cancel   [ciphertext {c1, c2}] re-randomised escrows of cancelled credentials
 * @param keys     trustee secrets { C: {shares}, Z: {shares} }
 * @param opts     { C, YE, YC, mixers, rounds, Qz, Qc, Qg }
 */
function runPhase5(ballots, cancel, keys, opts) {
  const { C, YE, YC, mixers, rounds, Qz, Qc, Qg } = opts;
  const t0 = Date.now();
  const kappa = kappaFor(ballots.length);
  const keysMain = schema(kappa, C, YE, YC);
  let cur = buildTuples(ballots, kappa);
  let curL = cancel.map((ct) => [ct]);

  const mixStages = [];
  for (let m = 0; m < mixers; m++) {
    const main = shuffleProve(cur, keysMain, rounds, BigInt(m));
    const canc = shuffleProve(curL, [YC], rounds, CANCEL_TAG + BigInt(m));
    mixStages.push({ main, cancel: canc });
    cur = main.output;
    curL = canc.output;
  }
  const tMix = Date.now();

  const tagEntries = cur.map((t, i) => {
    const r = pr.blindAndTag(c.ctFlat(t[0]), keys, Qz, Qc, BigInt(i));
    return { blind: r.blind, decs: r.decs, T: r.T };
  });
  const cancelEntries = curL.map((t, i) => {
    const r = pr.blindAndTag(c.ctFlat(t[0]), keys, Qz, Qc, CANCEL_TAG + BigInt(i));
    return { blind: r.blind, decs: r.decs, T: r.T };
  });
  const cancelled = new Set(cancelEntries.map((e) => c.ptKey(e.T)));
  const tTag = Date.now();

  const ctx = { YC, sharesC: keys.C.shares, Qg, Qc };
  const comparisons = [];
  const kept = [];
  for (const members of groupsOf(tagEntries.map((e) => e.T), cancelled)) {
    let win = members[0];
    for (const cand of members.slice(1)) {
      const id = BigInt(comparisons.length + 1);
      const r = greaterThan(idxBits(cur[cand], kappa), idxBits(cur[win], kappa), ctx, id);
      comparisons.push({ a: cand, b: win, record: r.record });
      if (r.result) win = cand;
    }
    kept.push(win);
  }
  kept.sort((x, y) => x - y);
  const tCmp = Date.now();

  const final = kept.map((i) => cur[i].slice(1 + kappa));
  const droppedByCancel = tagEntries.filter((e) => cancelled.has(c.ptKey(e.T))).length;
  return {
    final,
    transcript: { kappa, rounds, mixers, Qz, Qc, Qg, mixStages, tagEntries, cancelEntries, comparisons, kept },
    stats: {
      ballots: ballots.length, cancelEntries: cancel.length, droppedByCancel, comparisons: comparisons.length, counted: kept.length,
      ms: { mix: tMix - t0, tags: tTag - tMix, comparisons: tCmp - tTag },
    },
  };
}

/**
 * Public audit of Phase 5 from the posted ballots, the cancellation input and the transcript.
 * pub: { C, YE, YC, vkZ, vkC }. Throws on the first inconsistency; returns the final ballots.
 */
function auditPhase5(ballots, cancel, transcript, pub) {
  const { kappa, rounds, mixers, Qz, Qc, Qg, mixStages, tagEntries, cancelEntries, comparisons, kept } = transcript;
  if (kappa !== kappaFor(ballots.length)) throw new Error("wrong index bit length");
  if (mixStages.length !== mixers) throw new Error("wrong number of mix stages");
  const keysMain = schema(kappa, pub.C, pub.YE, pub.YC);
  let cur = buildTuples(ballots, kappa);
  let curL = cancel.map((ct) => [ct]);
  mixStages.forEach((st, m) => {
    shuffleVerify(cur, st.main.output, keysMain, st.main.proof, rounds, BigInt(m));
    shuffleVerify(curL, st.cancel.output, [pub.YC], st.cancel.proof, rounds, CANCEL_TAG + BigInt(m));
    cur = st.main.output;
    curL = st.cancel.output;
  });

  if (tagEntries.length !== cur.length || cancelEntries.length !== curL.length) throw new Error("tags missing");
  const tags = cur.map((t, i) => verifyTag(t[0], tagEntries[i], pub.vkZ, pub.vkC, Qz, Qc, BigInt(i)));
  const ctags = curL.map((t, i) => verifyTag(t[0], cancelEntries[i], pub.vkZ, pub.vkC, Qz, Qc, CANCEL_TAG + BigInt(i)));
  const cancelled = new Set(ctags.map(c.ptKey));

  const ctx = { YC: pub.YC, vkC: pub.vkC, Qg, Qc };
  const winners = [];
  let n = 0;
  for (const members of groupsOf(tags, cancelled)) {
    let win = members[0];
    for (const cand of members.slice(1)) {
      const cmp = comparisons[n];
      if (!cmp || cmp.a !== cand || cmp.b !== win) throw new Error("comparison schedule differs");
      n++;
      if (verifyGreaterThan(idxBits(cur[cand], kappa), idxBits(cur[win], kappa), cmp.record, ctx, BigInt(n))) win = cand;
    }
    winners.push(win);
  }
  if (n !== comparisons.length) throw new Error("extra comparisons in transcript");
  winners.sort((x, y) => x - y);
  if (winners.join(",") !== kept.join(",")) throw new Error("kept ballots differ from the verified filter");
  return kept.map((i) => cur[i].slice(1 + kappa));
}

// Aggregate the final ballots (list of [ciphertext] x C) into C ciphertexts.
function aggregateFinal(final, C) {
  const A = Array.from({ length: C }, () => ({ c1: c.ZERO, c2: c.ZERO }));
  for (const b of final) for (let j = 0; j < C; j++) A[j] = h.hAdd(A[j], b[j]);
  return A;
}

module.exports = { runPhase5, auditPhase5, aggregateFinal, kappaFor, buildTuples };
