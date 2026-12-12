// Verifiable re-encryption shuffle of ciphertext tuples.
//
// A mixer outputs O[j] = rerand(I[pi[j]], R[j]) for a secret permutation pi
// and fresh randomness R. Each component of a tuple is re-randomised under its
// own key (keys[x]), so tuples can mix ballots (election key) with encrypted
// nullifiers and indices (credential key).
//
// Proof: cut-and-choose with `rounds` shadow shuffles S_r = rerand(I[sigma_r], A_r).
// A Fiat-Shamir bit per round asks the mixer to open either I -> S_r or
// S_r -> O; either opening alone reveals nothing about pi. Soundness error is
// 2^-rounds. This is a simple, auditable prototype; a deployment should use an
// efficient argument such as Bayer-Groth (e.g. the Verificatum mix-net).
"use strict";
const nodeCrypto = require("crypto");
const c = require("./crypto");
const h = require("./hom");

function randomPerm(n) {
  const p = Array.from({ length: n }, (_, i) => i);
  for (let i = n - 1; i > 0; i--) {
    const j = nodeCrypto.randomInt(i + 1);
    [p[i], p[j]] = [p[j], p[i]];
  }
  return p;
}
function isPerm(p, n) {
  if (!Array.isArray(p) || p.length !== n) return false;
  const seen = new Set(p);
  return seen.size === n && p.every((x) => Number.isInteger(x) && x >= 0 && x < n);
}
const inversePerm = (p) => {
  const inv = Array(p.length);
  p.forEach((v, i) => (inv[v] = i));
  return inv;
};
const randMatrix = (n, w) => Array.from({ length: n }, () => Array.from({ length: w }, () => c.randScalar()));

function applyMix(list, keys, perm, rand) {
  return perm.map((src, j) => list[src].map((ct, x) => h.rerandWith(ct, keys[x], rand[j][x])));
}
const listFlat = (list) => list.flatMap((t) => h.ctList(t));

function challenge(input, output, shadows, tag) {
  return h.fsHash([tag, BigInt(input.length), ...listFlat(input), ...listFlat(output), ...shadows.flatMap(listFlat)]);
}

function shuffleProve(input, keys, rounds, tag = 0n) {
  if (rounds > 200) throw new Error("at most 200 rounds per challenge hash");
  const n = input.length;
  const w = keys.length;
  const pi = randomPerm(n);
  const R = randMatrix(n, w);
  const output = applyMix(input, keys, pi, R);

  const shadows = [];
  for (let r = 0; r < rounds; r++) {
    const sigma = randomPerm(n);
    const A = randMatrix(n, w);
    shadows.push({ sigma, A, list: applyMix(input, keys, sigma, A) });
  }
  const e = challenge(input, output, shadows.map((s) => s.list), tag);

  const openings = shadows.map((s, r) => {
    const b = Number((e >> BigInt(r)) & 1n);
    if (b === 0) return { b, perm: s.sigma, rand: s.A };
    // O[j] = S[tau[j]] re-randomised by R[j] - A[tau[j]], with tau = sigma^-1 o pi
    const inv = inversePerm(s.sigma);
    const tau = pi.map((src) => inv[src]);
    const B = tau.map((i, j) => R[j].map((rj, x) => c.mod(rj - s.A[i][x], c.L)));
    return { b, perm: tau, rand: B };
  });
  return { output, proof: { shadows: shadows.map((s) => s.list), openings } };
}

function sameList(a, b) {
  return a.length === b.length && a.every((t, i) => t.length === b[i].length && t.every((ct, x) => h.ctEq(ct, b[i][x])));
}

function shuffleVerify(input, output, keys, proof, rounds, tag = 0n) {
  const n = input.length;
  if (output.length !== n) throw new Error("shuffle changed the number of tuples");
  if (output.some((t) => t.length !== keys.length)) throw new Error("malformed output tuple");
  if (proof.shadows.length !== rounds || proof.openings.length !== rounds) throw new Error("wrong number of rounds");
  const e = challenge(input, output, proof.shadows, tag);
  proof.openings.forEach((op, r) => {
    const b = Number((e >> BigInt(r)) & 1n);
    if (op.b !== b) throw new Error(`round ${r}: opening does not match the challenge`);
    if (!isPerm(op.perm, n)) throw new Error(`round ${r}: not a permutation`);
    if (b === 0) {
      if (!sameList(applyMix(input, keys, op.perm, op.rand), proof.shadows[r])) throw new Error(`round ${r}: input -> shadow opening fails`);
    } else if (!sameList(applyMix(proof.shadows[r], keys, op.perm, op.rand), output)) {
      throw new Error(`round ${r}: shadow -> output opening fails`);
    }
  });
  return true;
}

module.exports = { shuffleProve, shuffleVerify, randomPerm };
