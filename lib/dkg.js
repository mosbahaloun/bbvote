// Distributed key generation of Gennaro, Jarecki, Krawczyk and Rabin (GJKR).
// Phase 1 uses Pedersen VSS to fix the qualified set QUAL, so a cheating
// dealer is disqualified and cannot bias the key; phase 2 extracts the
// public key with Feldman commitments. This file simulates all trustees in
// one process; in a deployment each share is posted on-chain encrypted to its
// recipient (PVSS) so complaints can be settled from public data.
"use strict";
const c = require("./crypto");

function gjkr(n, t, opts = {}) {
  const cheaters = new Set(opts.cheaters || []);
  const G = c.gen();
  const Hh = c.pedersenH();
  const ids = Array.from({ length: n }, (_, i) => i + 1);

  // --- phase 1: Pedersen VSS
  const dealers = {};
  for (const i of ids) {
    const a = Array.from({ length: t }, () => c.randScalar());
    const b = Array.from({ length: t }, () => c.randScalar());
    const C = a.map((ak, k) => c.add(c.mul(G, ak), c.mul(Hh, b[k])));
    const s = {};
    const sp = {};
    for (const j of ids) {
      s[j] = c.evalPoly(a, j);
      sp[j] = c.evalPoly(b, j);
    }
    if (cheaters.has(i)) {
      const victim = (i % n) + 1;
      s[victim] = c.mod(s[victim] + 1n, c.L); // inconsistent share
    }
    dealers[i] = { a, b, C, s, sp };
  }

  const commitEval = (Cs, j) =>
    Cs.reduce((acc, Ck, k) => c.add(acc, c.mul(Ck, c.modPowSmall(BigInt(j), k))), c.ZERO);

  const complaints = [];
  for (const i of ids) {
    for (const j of ids) {
      const lhs = c.add(c.mul(G, dealers[i].s[j]), c.mul(Hh, dealers[i].sp[j]));
      if (!c.eq(lhs, commitEval(dealers[i].C, j))) complaints.push({ dealer: i, by: j });
    }
  }
  // A dealer answers a complaint by publishing the disputed share; an
  // inconsistent dealer cannot, so it is disqualified.
  const disqualified = new Set(complaints.map((x) => x.dealer));
  const QUAL = ids.filter((i) => !disqualified.has(i));
  if (QUAL.length < t) throw new Error("too few qualified dealers");

  const shares = {};
  for (const j of ids) shares[j] = QUAL.reduce((acc, i) => c.mod(acc + dealers[i].s[j], c.L), 0n);

  // --- phase 2: Feldman extraction
  const A = {};
  for (const i of QUAL) A[i] = dealers[i].a.map((ak) => c.mul(G, ak));
  for (const i of QUAL) {
    for (const j of ids) {
      if (!c.eq(c.mul(G, dealers[i].s[j]), commitEval(A[i], j))) throw new Error("extraction check failed");
    }
  }
  const Y = QUAL.reduce((acc, i) => c.add(acc, A[i][0]), c.ZERO);
  const vk = {};
  for (const j of ids) {
    vk[j] = QUAL.reduce((acc, i) => c.add(acc, commitEval(A[i], j)), c.ZERO);
    if (!c.eq(vk[j], c.mul(G, shares[j]))) throw new Error("verification key mismatch");
  }

  return {
    Y,
    shares,
    vk,
    transcript: {
      pedersenCommitments: Object.fromEntries(ids.map((i) => [i, dealers[i].C])),
      complaints,
      QUAL,
      feldmanCommitments: A,
    },
  };
}

module.exports = { gjkr };
