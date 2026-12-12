// Threshold comparison of encrypted integers with conditional gates
// (Schoenmakers and Tuyls, ASIACRYPT 2004).
//
// All values are exponential ElGamal ciphertexts under the credential key YC.
// A conditional gate turns [x] (x in {-1, 1}) and [y] into [x*y]: each party in
// Qg multiplies both by a secret random sign s and re-randomises, proving it
// with an OR-proof; then [s*x] is threshold-decrypted (revealing only a random
// sign) and [x*y] = (s*x) * [s*y]. If at least one party in Qg is honest, the
// revealed sign says nothing about x.
//
// greaterThan([x bits], [y bits]) uses two gates per bit and reveals only the
// final bit [x > y].
"use strict";
const nodeCrypto = require("crypto");
const c = require("./crypto");
const h = require("./hom");

const randomSign = () => (nodeCrypto.randomInt(2) === 0 ? 1 : -1);

// Statement for sign s: D1 = X' - s*X and D2 = Y' - s*Y are encryptions of 0,
// i.e. D.c1 = r*G and D.c2 = r*YC for some r.
function stmt(X, Y, Xp, Yp, s) {
  return [h.hSub(Xp, h.signed(X, s)), h.hSub(Yp, h.signed(Y, s))];
}
// Commitments recomputed from (challenge, responses): a = z*G - ch*D.c1, b = z*YC - ch*D.c2
function commitsFrom(S, ch, z, YC) {
  return S.map((D, i) => [
    c.sub(c.mulFixed(c.gen(), z[i]), c.mul(D.c1, ch)),
    c.sub(c.mulFixed(YC, z[i]), c.mul(D.c2, ch)),
  ]);
}
function flipChallenge(X, Y, Xp, Yp, comPlus, comMinus, tag) {
  return h.fsHash([tag, ...h.ctList([X, Y, Xp, Yp]), ...comPlus.flat(2), ...comMinus.flat(2)]);
}

// Cramer-Damgard-Schoenmakers OR-proof that (Xp, Yp) = s*(X, Y) re-randomised, s in {1, -1}.
function proveFlip(X, Y, Xp, Yp, s, r, YC, tag) {
  const fake = -s;
  const ch = {};
  const z = {};
  const com = {};
  ch[fake] = c.randScalar();
  z[fake] = [c.randScalar(), c.randScalar()];
  com[fake] = commitsFrom(stmt(X, Y, Xp, Yp, fake), ch[fake], z[fake], YC);
  const w = [c.randScalar(), c.randScalar()];
  com[s] = w.map((wi) => [c.mulFixed(c.gen(), wi), c.mulFixed(YC, wi)]);
  const e = flipChallenge(X, Y, Xp, Yp, com[1], com[-1], tag);
  ch[s] = c.mod(e - ch[fake], c.L);
  z[s] = [c.mod(w[0] + ch[s] * r[0], c.L), c.mod(w[1] + ch[s] * r[1], c.L)];
  return { cPlus: ch[1], cMinus: ch[-1], zPlus: z[1], zMinus: z[-1] };
}
function verifyFlip(X, Y, Xp, Yp, p, YC, tag) {
  const comPlus = commitsFrom(stmt(X, Y, Xp, Yp, 1), p.cPlus, p.zPlus, YC);
  const comMinus = commitsFrom(stmt(X, Y, Xp, Yp, -1), p.cMinus, p.zMinus, YC);
  const e = flipChallenge(X, Y, Xp, Yp, comPlus, comMinus, tag);
  return c.mod(p.cPlus + p.cMinus, c.L) === e;
}

function decodeSign(M) {
  if (c.eq(M, c.gen())) return 1;
  if (c.eq(M, c.neg(c.gen()))) return -1;
  throw new Error("conditional gate: decrypted value is not +-1");
}

// ctx (prover): { YC, sharesC, Qg, Qc }   ctx (verifier): { YC, vkC, Qg, Qc }
function condGate(X, Y, ctx, tag) {
  const steps = [];
  let x = X;
  let y = Y;
  ctx.Qg.forEach((k, i) => {
    const s = randomSign();
    const r = [c.randScalar(), c.randScalar()];
    const xn = h.rerandWith(h.signed(x, s), ctx.YC, r[0]);
    const yn = h.rerandWith(h.signed(y, s), ctx.YC, r[1]);
    const t = tag * 16n + BigInt(i);
    steps.push({ k, X: xn, Y: yn, proof: proveFlip(x, y, xn, yn, s, r, ctx.YC, t) });
    x = xn;
    y = yn;
  });
  const dec = h.thresholdDecrypt(x, ctx.sharesC, ctx.Qc, tag);
  const v = decodeSign(dec.M);
  return { out: h.signed(y, v), record: { steps, partials: dec.partials, v } };
}
function verifyCondGate(X, Y, record, ctx, tag) {
  if (record.steps.length !== ctx.Qg.length) throw new Error("conditional gate: wrong number of parties");
  let x = X;
  let y = Y;
  record.steps.forEach((st, i) => {
    if (st.k !== ctx.Qg[i]) throw new Error("conditional gate: unexpected party");
    if (!verifyFlip(x, y, st.X, st.Y, st.proof, ctx.YC, tag * 16n + BigInt(i))) throw new Error(`conditional gate: bad sign-flip proof by trustee ${st.k}`);
    x = st.X;
    y = st.Y;
  });
  const v = decodeSign(h.verifyDecrypt(x, record.partials, ctx.vkC, ctx.Qc, tag));
  if (v !== record.v) throw new Error("conditional gate: recorded sign differs");
  return h.signed(y, v);
}

// [a*b] for a in {0, 1}: with a' = 2a - 1, a*b = (a'*b + b) / 2.
function toSign(A) {
  return h.hSub(h.hScale(A, 2n), h.trivial(1n));
}
function mult01(A, B, ctx, tag, gates) {
  const g = condGate(toSign(A), B, ctx, tag);
  gates.push(g.record);
  return h.hScale(h.hAdd(g.out, B), h.INV2);
}
function verifyMult01(A, B, record, ctx, tag) {
  const out = verifyCondGate(toSign(A), B, record, ctx, tag);
  return h.hScale(h.hAdd(out, B), h.INV2);
}

// Circuit, least significant bit first:
//   t_0 = 0;  t_{i+1} = x_i(1 - y_i) + [x_i == y_i] * t_i;   result t_k = [x > y]
function step(xi, yi, p) {
  const e = h.hAdd(h.hSub(h.hSub(h.trivial(1n), xi), yi), h.hScale(p, 2n)); // [x_i == y_i]
  const g = h.hSub(xi, p); // [x_i and not y_i]
  return { e, g };
}

function greaterThan(xb, yb, ctx, tag) {
  if (xb.length !== yb.length) throw new Error("bit lengths differ");
  const gates = [];
  let t = h.trivial(0n);
  xb.forEach((xi, i) => {
    const p = mult01(xi, yb[i], ctx, tag * 1024n + BigInt(2 * i), gates);
    const { e, g } = step(xi, yb[i], p);
    const q = mult01(e, t, ctx, tag * 1024n + BigInt(2 * i + 1), gates);
    t = h.hAdd(g, q);
  });
  const fin = h.thresholdDecrypt(t, ctx.sharesC, ctx.Qc, tag * 1024n + 1023n);
  const result = decodeBit(fin.M);
  return { result, record: { gates, final: fin.partials, result } };
}

function verifyGreaterThan(xb, yb, record, ctx, tag) {
  if (record.gates.length !== 2 * xb.length) throw new Error("comparison: wrong number of gates");
  let t = h.trivial(0n);
  xb.forEach((xi, i) => {
    const p = verifyMult01(xi, yb[i], record.gates[2 * i], ctx, tag * 1024n + BigInt(2 * i));
    const { e, g } = step(xi, yb[i], p);
    const q = verifyMult01(e, t, record.gates[2 * i + 1], ctx, tag * 1024n + BigInt(2 * i + 1));
    t = h.hAdd(g, q);
  });
  const result = decodeBit(h.verifyDecrypt(t, record.final, ctx.vkC, ctx.Qc, tag * 1024n + 1023n));
  if (result !== record.result) throw new Error("comparison: recorded result differs");
  return result;
}

function decodeBit(M) {
  if (c.eq(M, c.ZERO)) return false;
  if (c.eq(M, c.gen())) return true;
  throw new Error("comparison: decrypted value is not a bit");
}

module.exports = { proveFlip, verifyFlip, condGate, verifyCondGate, greaterThan, verifyGreaterThan };
