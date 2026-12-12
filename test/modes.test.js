// The same ballot circuit and keys serve different voting rules: only the
// election parameters (bound by paramsHash) change.
const { expect } = require("chai");
const fs = require("fs");
const path = require("path");
const c = require("../lib/crypto");
const pr = require("../lib/protocol");
const { MerkleTree } = require("../lib/merkle");
const { prove, verify } = require("../lib/prover");

const C = Number(fs.readFileSync(path.join(__dirname, "../build/current.txt"), "utf8").match(/C=(\d+)/)[1]);
const DIR = path.join(__dirname, `../build/C${C}`);

describe(`Ballot rules with one circuit (C=${C})`, function () {
  let base, tree, voter;
  before(async function () {
    if (C !== 5) this.skip();
    await c.init();
    const sk = c.randScalar();
    const Y = c.mul(c.gen(), sk);
    base = { eid: 1n, Kep: 2n, weighted: 0n, YE: Y, YC: Y };
    voter = pr.newVoter(9n);
    tree = new MerkleTree(20);
    tree.append([voter.leaf]);
  });

  async function attempt(mode, v) {
    const p = { ...base, ...mode };
    const b = pr.makeBallot(voter, { ...p, vmin: 0n, vmax: 65535n, uniq: 0n, sq: 0n, smin: 0n, smax: 1n << 39n, weighted: 0n }, tree, 0, 0, 0, v);
    Object.assign(b.input, pr.paramInputs(p), { paramsHash: pr.paramsHash(p) });
    b.input.paramsHash = pr.paramsHash(p);
    const out = await prove(DIR, "vote", b.input);
    return verify(DIR, "vote", out.proof, out.publicSignals);
  }

  const ranking = { vmin: 1n, vmax: 5n, uniq: 1n, sq: 0n, smin: 15n, smax: 15n };
  const approval = { vmin: 0n, vmax: 1n, uniq: 0n, sq: 0n, smin: 0n, smax: 5n };
  const quadratic = { vmin: 0n, vmax: 10n, uniq: 0n, sq: 1n, smin: 0n, smax: 25n };
  const weighted = { vmin: 0n, vmax: 100n, uniq: 0n, sq: 0n, smin: 0n, smax: 0n, weighted: 1n };

  it("ranking: a permutation of 1..5 is accepted, a tie is not", async function () {
    expect(await attempt(ranking, [2n, 1n, 3n, 5n, 4n])).to.equal(true);
    await expect(attempt(ranking, [1n, 1n, 3n, 5n, 5n])).to.be.rejected;
  });
  it("approval: 0/1 per candidate", async function () {
    expect(await attempt(approval, [1n, 0n, 1n, 1n, 0n])).to.equal(true);
    await expect(attempt(approval, [2n, 0n, 0n, 0n, 0n])).to.be.rejected;
  });
  it("quadratic: cost is the sum of squares (budget 25)", async function () {
    expect(await attempt(quadratic, [3n, 4n, 0n, 0n, 0n])).to.equal(true); // 9 + 16
    await expect(attempt(quadratic, [5n, 1n, 0n, 0n, 0n])).to.be.rejected; // 26
  });
  it("weighted: the budget is the voter's registered weight (9)", async function () {
    expect(await attempt(weighted, [4n, 5n, 0n, 0n, 0n])).to.equal(true);
    await expect(attempt(weighted, [5n, 5n, 0n, 0n, 0n])).to.be.rejected;
  });
});
