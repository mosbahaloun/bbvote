// Append-only Poseidon Merkle tree (empty leaf = 0), matching circuits/lib.circom.
"use strict";
const { H } = require("./crypto");

class MerkleTree {
  constructor(depth) {
    this.depth = depth;
    this.zeros = [0n];
    for (let i = 0; i < depth; i++) this.zeros.push(H(this.zeros[i], this.zeros[i]));
    this.leaves = [];
  }
  append(leaves) {
    for (const l of leaves) this.leaves.push(BigInt(l));
  }
  layers() {
    const out = [this.leaves.slice()];
    for (let lvl = 0; lvl < this.depth; lvl++) {
      const cur = out[lvl];
      const next = [];
      for (let i = 0; i < Math.ceil(cur.length / 2); i++) {
        const l = cur[2 * i];
        const r = 2 * i + 1 < cur.length ? cur[2 * i + 1] : this.zeros[lvl];
        next.push(H(l, r));
      }
      out.push(next);
    }
    return out;
  }
  root() {
    const top = this.layers()[this.depth];
    return top.length ? top[0] : this.zeros[this.depth];
  }
  // Path for one leaf.
  proof(index) {
    return this.pathAt(0, index);
  }
  // Path for the node at height `level` and position `index`.
  pathAt(level, index) {
    const ls = this.layers();
    const pathElements = [];
    const pathIndices = [];
    let idx = index;
    for (let lvl = level; lvl < this.depth; lvl++) {
      const sib = idx ^ 1;
      pathElements.push(sib < ls[lvl].length ? ls[lvl][sib] : this.zeros[lvl]);
      pathIndices.push(idx & 1);
      idx >>= 1;
    }
    return { pathElements, pathIndices };
  }
}

module.exports = { MerkleTree };
