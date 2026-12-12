// Batch submission: gas per ballot for batch sizes 1..64 (batched pairing check).
// Sizes can be changed with BATCH_SIZES="1,4,8,16,32,64".
const { expect } = require("chai");
const { ethers, network } = require("hardhat");
const fs = require("fs");
const path = require("path");
const { poseidonContract } = require("circomlibjs");

const c = require("../lib/crypto");
const pr = require("../lib/protocol");
const { MerkleTree } = require("../lib/merkle");
const { gjkr } = require("../lib/dkg");
const { prove, sol } = require("../lib/prover");

const C = Number(fs.readFileSync(path.join(__dirname, "../build/current.txt"), "utf8").match(/C=(\d+)/)[1]);
const DIR = path.join(__dirname, `../build/C${C}`);
const COMMON = path.join(__dirname, "../build/common");
const SIZES = (process.env.BATCH_SIZES || "1,4,8,16,32,64").split(",").map(Number);
const EPOCH = 3600;
const NVOTERS = 32;
const time = async (s) => { await network.provider.send("evm_increaseTime", [s]); await network.provider.send("evm_mine"); };

describe(`Batch submission (C=${C}, sizes ${SIZES.join("/")})`, function () {
  let election, params, tree, voters, signers;
  const results = [];
  let single;
  let pool = [];

  async function deployPoseidon(n) {
    const f = new ethers.ContractFactory(poseidonContract.generateABI(n), poseidonContract.createCode(n), signers[0]);
    const ct = await f.deploy();
    await ct.waitForDeployment();
    return ct.getAddress();
  }

  before(async function () {
    await c.init();
    signers = await ethers.getSigners();
    const keys = { E: gjkr(5, 3), C: gjkr(5, 3), Z: gjkr(5, 3) };
    params = { eid: 7n, Kep: 3n, weighted: 0n, YE: keys.E.Y, YC: keys.C.Y, vmin: 0n, vmax: 10n, uniq: 0n, sq: 0n, smin: 0n, smax: 10n };

    const V = {};
    for (const n of ["VoteVerifier", "VoteBatchVerifier", "RegisterVerifier", "PartialDecVerifier", "CombineVerifier", "CancelVerifier"]) {
      V[n] = await (await (await ethers.getContractFactory(n)).deploy()).getAddress();
    }
    const now = (await ethers.provider.getBlock("latest")).timestamp;
    election = await (await ethers.getContractFactory("Election")).deploy({
      ea: signers[0].address,
      trustees: signers.slice(1, 6).map((s) => s.address),
      voteVerifier: V.VoteVerifier, registerVerifier: V.RegisterVerifier, partialVerifier: V.PartialDecVerifier,
      combineVerifier: V.CombineVerifier, cancelVerifier: V.CancelVerifier, voteBatchVerifier: V.VoteBatchVerifier,
      p2: await deployPoseidon(2), p4: await deployPoseidon(4), p5: await deployPoseidon(5), p6: await deployPoseidon(6),
      regEnd: now + 10_000, voteStart: now + 10_100, voteEnd: now + 10_100 + 20 * EPOCH, epochLen: EPOCH,
      eid: params.eid, Kep: params.Kep, weighted: params.weighted,
      mode: [params.vmin, params.vmax, params.uniq, params.sq, params.smin, params.smax],
    });
    const hE = Array.from({ length: 5 }, (_, i) => keys.E.vk[i + 1].map(String));
    for (let i = 1; i <= 3; i++) {
      await election.connect(signers[i]).approveKeys(keys.E.Y.map(String), keys.C.Y.map(String), keys.Z.Y.map(String), hE, ethers.ZeroHash);
    }

    // register NVOTERS voters (escrow proofs are not needed on-chain, so they are skipped here)
    tree = new MerkleTree(20);
    const escTree = new MerkleTree(20);
    voters = Array.from({ length: NVOTERS }, () => pr.newVoter());
    for (let b = 0; b * 16 < NVOTERS; b++) {
      const group = voters.slice(b * 16, b * 16 + 16);
      const leaves = Array(16).fill(0n);
      const escLeaves = Array(16).fill(0n);
      group.forEach((v, i) => {
        v.leafIndex = b * 16 + i;
        leaves[i] = v.leaf;
        escLeaves[i] = pr.escLeaf(pr.makeEscrow(v, params).esc);
      });
      const old = tree.root(), sib = tree.pathAt(4, b);
      tree.append(leaves);
      const rp = await prove(COMMON, "register", { oldRoot: old, newRoot: tree.root(), subIndex: b, leaves, siblings: sib.pathElements });
      const eOld = escTree.root(), eSib = escTree.pathAt(4, b);
      escTree.append(escLeaves);
      const ep = await prove(COMMON, "register", { oldRoot: eOld, newRoot: escTree.root(), subIndex: b, leaves: escLeaves, siblings: eSib.pathElements });
      await election.registerBatch(leaves, tree.root(), sol(rp.proof), escLeaves, escTree.root(), sol(ep.proof), "0x");
    }
    await time(10_000);
    await election.freeze();
    await time(100);
  });

  // fresh (voter, k) pairs for the current epoch; move to the next epoch when used up
  async function nextSlots(n) {
    if (pool.length < n) {
      if (pool.epochUsed) await time(EPOCH);
      const epoch = Number(await election.currentEpoch());
      pool = [];
      for (let k = 0; k < Number(params.Kep); k++) for (const v of voters) pool.push({ v, k, epoch });
      pool.epochUsed = true;
      if (pool.length < n) throw new Error(`batch of ${n} needs more voters or a larger Kep`);
    }
    return pool.splice(0, n);
  }

  async function ballotIn(slot) {
    const v = Array(C).fill(0n);
    v[Number(slot.v.leafIndex) % C] = 10n;
    const b = pr.makeBallot(slot.v, params, tree, slot.v.leafIndex, slot.epoch, slot.k, v);
    const p = await prove(DIR, "vote", b.input);
    return { tau: b.pub.tau, epoch: b.pub.epoch, enf: b.pub.enf, ballot: b.pub.ballot.flat(), pf: sol(p.proof) };
  }

  it("single castVote (baseline)", async function () {
    const [slot] = await nextSlots(1);
    const b = await ballotIn(slot);
    const rc = await (await election.castVote(b.tau, b.epoch, b.enf, b.ballot, b.pf)).wait();
    single = Number(rc.gasUsed);
    console.log(`      castVote: ${single.toLocaleString()} gas`);
  });

  it("rejects a batch with one invalid proof, and a batch that repeats a tag", async function () {
    const bs = [];
    for (const s of await nextSlots(4)) bs.push(await ballotIn(s));
    const bad = bs.map((x) => ({ ...x, ballot: x.ballot.slice() }));
    bad[2].ballot[2] = bad[2].ballot[2] + 1n;
    await expect(election.castVoteBatch(bad)).to.be.revertedWith("bad batch proof");
    await expect(election.castVoteBatch([bs[0], bs[1], bs[0]])).to.be.revertedWith("tag used");
    await election.castVoteBatch(bs); // the honest batch is accepted
  });

  for (const n of SIZES) {
    it(`batch of ${n}`, async function () {
      const bs = [];
      const t0 = Date.now();
      for (const s of await nextSlots(n)) bs.push(await ballotIn(s));
      const proveMs = Date.now() - t0;
      const rc = await (await election.castVoteBatch(bs)).wait();
      const gas = Number(rc.gasUsed);
      results.push({ batch: n, gasTotal: gas, gasPerBallot: Math.round(gas / n), saving: single ? `${(100 * (1 - gas / n / single)).toFixed(1)}%` : null, proveMsPerBallot: Math.round(proveMs / n) });
      console.log(`      ${n} ballots: ${gas.toLocaleString()} gas total, ${Math.round(gas / n).toLocaleString()} per ballot`);
    });
  }

  after(function () {
    fs.mkdirSync(path.join(__dirname, "../results"), { recursive: true });
    const out = { C, singleCastVote: single, batches: results };
    fs.writeFileSync(path.join(__dirname, `../results/batch_C${C}.json`), JSON.stringify(out, null, 2));
    console.table(results);
  });
});
