// Off-chain cryptography for the voting protocol.
// Baby Jubjub ElGamal, Poseidon, Shamir/Lagrange mod the subgroup order,
// Chaum-Pedersen (DLEQ) proofs with Poseidon Fiat-Shamir.
"use strict";
const { buildBabyjub, buildPoseidon } = require("circomlibjs");
const nodeCrypto = require("crypto");

const P = 21888242871839275222246405745257275088548364400416034343698204186575808495617n; // BN254 scalar field
const L = 2736030358979909402780800718157159386076813972158567259200215660948447373041n; // Baby Jubjub subgroup order

let bj, F, pos;
async function init() {
  if (bj) return;
  bj = await buildBabyjub();
  F = bj.F;
  pos = await buildPoseidon();
}

const mod = (a, m) => ((a % m) + m) % m;
function modPow(b, e, m) {
  let r = 1n;
  b = mod(b, m);
  while (e > 0n) {
    if (e & 1n) r = (r * b) % m;
    b = (b * b) % m;
    e >>= 1n;
  }
  return r;
}
const modInv = (a, m) => modPow(mod(a, m), m - 2n, m);
const modPowSmall = (b, k) => modPow(BigInt(b), BigInt(k), L);

function randScalar() {
  for (;;) {
    const x = BigInt("0x" + nodeCrypto.randomBytes(32).toString("hex")) % L;
    if (x !== 0n) return x;
  }
}
function randField() {
  return BigInt("0x" + nodeCrypto.randomBytes(32).toString("hex")) % P;
}

// ---- Poseidon
function H(...xs) {
  if (xs.length < 1 || xs.length > 16) throw new Error("poseidon arity");
  return pos.F.toObject(pos(xs.map((x) => BigInt(x))));
}
// Fiat-Shamir hash of an arbitrary list (chunks of 15 chained).
function Hlist(list) {
  let acc = 0n;
  for (let i = 0; i < list.length; i += 15) acc = H(acc, ...list.slice(i, i + 15));
  return acc;
}

// ---- points (as [BigInt, BigInt])
const toF = (p) => [F.e(p[0]), F.e(p[1])];
const fromF = (p) => [F.toObject(p[0]), F.toObject(p[1])];
const ZERO = [0n, 1n];
let G;
function gen() {
  if (!G) G = fromF(bj.Base8);
  return G;
}
const add = (a, b) => fromF(bj.addPoint(toF(a), toF(b)));
const mul = (a, e) => {
  e = mod(BigInt(e), L);
  if (e === 0n) return ZERO;
  return fromF(bj.mulPointEscalar(toF(a), e));
};
// Fixed-base scalar multiplication with a cached 4-bit window table (64 x 16
// points per base). Much faster than double-and-add for bases used many times
// (the generator and the public keys during mixing).
const fixedTables = new Map();
function mulFixed(B, e) {
  e = mod(BigInt(e), L);
  if (e === 0n) return ZERO;
  const key = ptKey(B);
  let T = fixedTables.get(key);
  if (!T) {
    T = [];
    const id = toF(ZERO);
    let base = toF(B);
    for (let i = 0; i < 64; i++) {
      const row = [id, base];
      for (let j = 2; j < 16; j++) row.push(bj.addPoint(row[j - 1], base));
      T.push(row);
      base = bj.addPoint(row[15], base); // 16^(i+1) * B
    }
    fixedTables.set(key, T);
  }
  let acc = toF(ZERO);
  for (let i = 0; i < 64; i++) {
    const d = Number((e >> BigInt(4 * i)) & 15n);
    if (d) acc = bj.addPoint(acc, T[i][d]);
  }
  return fromF(acc);
}
// Scalar multiplication without reducing mod L (identical result for subgroup points).
const mulRaw = (a, e) => fromF(bj.mulPointEscalar(toF(a), BigInt(e)));
const neg = (a) => [mod(-a[0], P), a[1]];
const sub = (a, b) => add(a, neg(b));
const eq = (a, b) => a[0] === b[0] && a[1] === b[1];
const ptKey = (a) => a[0].toString() + ":" + a[1].toString();
const inSubgroup = (a) => bj.inSubgroup(toF(a));

// ---- ElGamal (exponential when M = v*G)
function enc(M, Y, r = randScalar()) {
  return { c1: mul(gen(), r), c2: add(M, mul(Y, r)), r };
}
const encValue = (v, Y, r) => enc(mul(gen(), BigInt(v)), Y, r);
const dec = (ct, x) => sub(ct.c2, mul(ct.c1, x));
function rerand(ct, Y, r = randScalar()) {
  return { c1: add(ct.c1, mul(gen(), r)), c2: add(ct.c2, mul(Y, r)) };
}
const ctAdd = (a, b) => ({ c1: add(a.c1, b.c1), c2: add(a.c2, b.c2) });
const ctFlat = (ct) => [ct.c1[0], ct.c1[1], ct.c2[0], ct.c2[1]];
const ctFromFlat = (f) => ({ c1: [BigInt(f[0]), BigInt(f[1])], c2: [BigInt(f[2]), BigInt(f[3])] });

// Baby-step giant-step: find m in [0, max] with m*G = M.
function dlogSmall(M, max) {
  max = BigInt(max);
  const m = BigInt(Math.ceil(Math.sqrt(Number(max) + 1)));
  const table = new Map();
  let cur = ZERO;
  for (let j = 0n; j < m; j++) {
    table.set(ptKey(cur), j);
    cur = add(cur, gen());
  }
  const step = neg(mul(gen(), m));
  let gamma = M;
  for (let i = 0n; i <= m; i++) {
    const j = table.get(ptKey(gamma));
    if (j !== undefined) {
      const res = i * m + j;
      if (res <= max) return res;
    }
    gamma = add(gamma, step);
  }
  throw new Error("dlog not found");
}

// ---- Shamir / Lagrange (mod L), trustee indices are 1..n
function lagrangeAt0(Q) {
  return Q.map((i) =>
    Q.reduce((acc, j) => (j === i ? acc : (acc * mod(BigInt(j), L) % L) * modInv(BigInt(j) - BigInt(i), L) % L), 1n)
  );
}
function evalPoly(coeffs, x) {
  let r = 0n;
  for (let k = coeffs.length - 1; k >= 0; k--) r = mod(r * BigInt(x) + coeffs[k], L);
  return r;
}

// ---- DLEQ: one secret x, several bases B_i, values V_i = x*B_i
function proveDLEQ(x, bases, tag = 0n) {
  const vals = bases.map((B) => mul(B, x));
  const w = randScalar();
  const coms = bases.map((B) => mul(B, w));
  const c = mod(Hlist([tag, ...bases.flat(), ...vals.flat(), ...coms.flat()]), L);
  const s = mod(w + c * x, L);
  return { vals, proof: { c, s } };
}
function verifyDLEQ(bases, vals, proof, tag = 0n) {
  const { c, s } = proof;
  const coms = bases.map((B, i) => sub(mul(B, s), mul(vals[i], c)));
  const c2 = mod(Hlist([tag, ...bases.flat(), ...vals.flat(), ...coms.flat()]), L);
  return c2 === mod(BigInt(c), L);
}

// Second Pedersen generator with unknown discrete log (hash to curve, cofactor cleared).
let Hgen;
function pedersenH() {
  if (Hgen) return Hgen;
  for (let ctr = 0n; ; ctr++) {
    const y = H(0x50454452n /* "PEDR" */, ctr);
    const buf = Buffer.alloc(32);
    let t = y;
    for (let i = 0; i < 32; i++) {
      buf[i] = Number(t & 0xffn);
      t >>= 8n;
    }
    const p = bj.unpackPoint(buf);
    if (p) {
      const q = fromF(bj.mulPointEscalar(p, 8n));
      if (!eq(q, ZERO) && inSubgroup(q)) {
        Hgen = q;
        return q;
      }
    }
  }
}

module.exports = {
  init, P, L, mod, modInv, modPowSmall, randScalar, randField, H, Hlist,
  gen, ZERO, add, sub, mul, mulFixed, mulRaw, neg, eq, ptKey, inSubgroup,
  enc, encValue, dec, rerand, ctAdd, ctFlat, ctFromFlat, dlogSmall,
  lagrangeAt0, evalPoly, proveDLEQ, verifyDLEQ, pedersenH,
};
