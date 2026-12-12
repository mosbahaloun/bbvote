// Homomorphic operations on exponential ElGamal ciphertexts {c1, c2}, threshold
// decryption with DLEQ proofs, and a SHA-256 Fiat-Shamir hash for large proofs.
"use strict";
const nodeCrypto = require("crypto");
const c = require("./crypto");

// Fiat-Shamir: SHA-256 over 32-byte big-endian encodings, reduced mod L.
function fsHash(list) {
  const h = nodeCrypto.createHash("sha256");
  for (const x of list) h.update(Buffer.from(c.mod(BigInt(x), 1n << 256n).toString(16).padStart(64, "0"), "hex"));
  return BigInt("0x" + h.digest("hex")) % c.L;
}

const INV2 = (c.L + 1n) / 2n; // 2^-1 mod L

const trivial = (m) => ({ c1: c.ZERO, c2: c.mulFixed(c.gen(), BigInt(m)) });
const hAdd = (a, b) => ({ c1: c.add(a.c1, b.c1), c2: c.add(a.c2, b.c2) });
const hNeg = (a) => ({ c1: c.neg(a.c1), c2: c.neg(a.c2) });
const hSub = (a, b) => hAdd(a, hNeg(b));
const hScale = (a, k) => ({ c1: c.mul(a.c1, k), c2: c.mul(a.c2, k) });
const signed = (a, s) => (s === 1 ? a : hNeg(a));
// Re-randomise under key Y with randomness r (r = 0 leaves the ciphertext unchanged).
const rerandWith = (a, Y, r) => ({ c1: c.add(a.c1, c.mulFixed(c.gen(), r)), c2: c.add(a.c2, c.mulFixed(Y, r)) });
const ctEq = (a, b) => c.eq(a.c1, b.c1) && c.eq(a.c2, b.c2);
const ctList = (cts) => cts.flatMap((x) => [x.c1[0], x.c1[1], x.c2[0], x.c2[1]]);

// ---- threshold decryption (shares: {k: x_k}, vk: {k: x_k * G})
function partial(ct, share, k, tag) {
  const d = c.proveDLEQ(share, [c.gen(), ct.c1], tag);
  return { k, d: d.vals[1], proof: d.proof };
}
function combine(ct, partials) {
  const lam = c.lagrangeAt0(partials.map((p) => p.k));
  let S = c.ZERO;
  partials.forEach((p, i) => (S = c.add(S, c.mul(p.d, lam[i]))));
  return c.sub(ct.c2, S);
}
function thresholdDecrypt(ct, shares, Q, tag) {
  const partials = Q.map((k) => partial(ct, shares[k], k, tag));
  return { partials, M: combine(ct, partials) };
}
function verifyDecrypt(ct, partials, vk, Q, tag) {
  if (partials.length !== Q.length) throw new Error("wrong number of partial decryptions");
  partials.forEach((p, i) => {
    if (p.k !== Q[i]) throw new Error("unexpected decryption quorum");
    if (!c.verifyDLEQ([c.gen(), ct.c1], [vk[p.k], p.d], p.proof, tag)) throw new Error(`bad partial decryption by trustee ${p.k}`);
  });
  return combine(ct, partials);
}

module.exports = {
  fsHash, INV2, trivial, hAdd, hNeg, hSub, hScale, signed, rerandWith, ctEq, ctList,
  partial, combine, thresholdDecrypt, verifyDecrypt,
};
