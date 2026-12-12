// Groth16 proving helpers (snarkjs) and Solidity encodings.
"use strict";
const path = require("path");
const snarkjs = require("snarkjs");

function stringify(x) {
  if (typeof x === "bigint" || typeof x === "number") return x.toString();
  if (Array.isArray(x)) return x.map(stringify);
  if (x && typeof x === "object") return Object.fromEntries(Object.entries(x).map(([k, v]) => [k, stringify(v)]));
  return x;
}

function artifacts(dir, name) {
  return {
    wasm: path.join(dir, `${name}_js`, `${name}.wasm`),
    zkey: path.join(dir, `${name}.zkey`),
    vkey: path.join(dir, `${name}.vkey.json`),
  };
}

async function prove(dir, name, input) {
  const a = artifacts(dir, name);
  const t0 = Date.now();
  const { proof, publicSignals } = await snarkjs.groth16.fullProve(stringify(input), a.wasm, a.zkey);
  return { proof, publicSignals, ms: Date.now() - t0 };
}

async function verify(dir, name, proof, publicSignals) {
  const vkey = require(artifacts(dir, name).vkey);
  return snarkjs.groth16.verify(vkey, publicSignals, proof);
}

function sol(proof) {
  return {
    a: [proof.pi_a[0], proof.pi_a[1]],
    b: [
      [proof.pi_b[0][1], proof.pi_b[0][0]],
      [proof.pi_b[1][1], proof.pi_b[1][0]],
    ],
    c: [proof.pi_c[0], proof.pi_c[1]],
  };
}

module.exports = { stringify, artifacts, prove, verify, sol };
