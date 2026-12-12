// Coercion resistance of the two public per-ballot values.
//  * Phase 5 tag: the nullifier is encrypted as nf*H (H = pedersenH(), unknown
//    dlog to G), so the tag is z*nf*H, and nf*Z = z*nf*G differs from it.
//  * Ballot tag tau = H(enf): a hash of the encrypted nullifier, fresh for every
//    ballot, so it cannot be recomputed from sk.
// The Phase 5 part is off-chain; the tau part deploys an election and needs the
// vote circuit for the C in build/current.txt.
const { expect } = require("chai");
const { ethers, network } = require("hardhat");
const fs = require("fs");
const path = require("path");
const { poseidonContract } = require("circomlibjs");
const c = require("../lib/crypto");
const { prove, sol } = require("../lib/prover");
const pr = require("../lib/protocol");
const { MerkleTree } = require("../lib/merkle");
const { gjkr } = require("../lib/dkg");
const { runPhase5 } = require("../lib/mixfilter");

const C = 3;
const ROUNDS = 16;
const MIXERS = 2;
const Qz = [1, 3, 4];

describe("Phase 5 tag: z*nf*H, not nf*Z", function () {
  let keys, params, voters, ballots, cancel, out, z;

  before(async function () {
    await c.init();
    keys = { E: gjkr(5, 3), C: gjkr(5, 3), Z: gjkr(5, 3) };
    params = { eid: 4242n, Kep: 3n, weighted: 0n, YE: keys.E.Y, YC: keys.C.Y, vmin: 0n, vmax: 10n, uniq: 0n, sq: 0n, smin: 0n, smax: 10n };
    voters = Array.from({ length: 4 }, () => pr.newVoter());
    const tree = new MerkleTree(20);
    tree.append(voters.map((v) => v.leaf));
    // voter 0 votes twice, voter 2 three times, voter 3 is cancelled
    const script = [[0, [10n, 0n, 0n]], [1, [0n, 10n, 0n]], [2, [0n, 0n, 10n]], [0, [1n, 2n, 3n]], [2, [5n, 5n, 0n]], [3, [4n, 4n, 2n]], [2, [2n, 2n, 6n]]];
    ballots = script.map(([who, v], index) => {
      const b = pr.makeBallot(voters[who], params, tree, who, 0, v);
      return { index, enf: b.pub.enf, ballot: b.pub.ballot, who };
    });
    cancel = [c.rerand(c.ctFromFlat(pr.makeEscrow(voters[3], params).esc), params.YC)];
    out = runPhase5(ballots, cancel, keys, { C, YE: params.YE, YC: params.YC, mixers: MIXERS, rounds: ROUNDS, Qz, Qc: [2, 4, 5], Qg: [1, 2, 3] });

    // reconstruct z from the trustees' shares (test only)
    const lz = c.lagrangeAt0(Qz);
    z = Qz.reduce((acc, k, i) => c.mod(acc + lz[i] * keys.Z.shares[k], c.L), 0n);
    expect(c.eq(c.mul(c.gen(), z), keys.Z.Y)).to.equal(true); // z*G = Z
  });

  it("uses a nullifier base H that is in the subgroup and differs from G", function () {
    const H = c.pedersenH();
    expect(c.eq(H, c.ZERO)).to.equal(false);
    expect(c.eq(H, c.gen())).to.equal(false);
    expect(c.eq(c.mulRaw(H, c.L), c.ZERO)).to.equal(true);
  });

  it("each voter's ballot tags equal z*nf*H and never nf*Z", function () {
    const tags = out.transcript.tagEntries.map((e) => c.ptKey(e.T));
    voters.forEach((v, who) => {
      const nf = pr.nullifier(v.sk, params.eid);
      const expected = c.ptKey(c.mul(c.pedersenH(), c.mod(z * nf, c.L)));
      const coercerGuess = c.ptKey(c.mul(keys.Z.Y, nf)); // what anyone with nf and Z can compute
      const nBallots = ballots.filter((b) => b.who === who).length;
      expect(expected).to.not.equal(coercerGuess);
      expect(tags.filter((t) => t === expected).length).to.equal(nBallots);
      expect(tags.includes(coercerGuess)).to.equal(false);
    });
  });

  it("the cancellation tag also equals z*nf*H for the cancelled voter, not nf*Z", function () {
    const nf = pr.nullifier(voters[3].sk, params.eid);
    const T = out.transcript.cancelEntries[0].T;
    expect(c.eq(T, c.mul(c.pedersenH(), c.mod(z * nf, c.L)))).to.equal(true);
    expect(c.eq(T, c.mul(keys.Z.Y, nf))).to.equal(false);
    expect(out.stats.droppedByCancel).to.equal(1);
  });
});

describe("Ballot tag tau = H(enf), not derivable from sk", function () {
  const CB = Number(fs.readFileSync(path.join(__dirname, "../build/current.txt"), "utf8").match(/C=(\d+)/)[1]);
  const DIR = path.join(__dirname, `../build/C${CB}`);
  const COMMON = path.join(__dirname, "../build/common");
  const EPOCH = 3600;
  const time = async (sec) => { await network.provider.send("evm_increaseTime", [sec]); await network.provider.send("evm_mine"); };
  let params, voters, tree, election, signers;

  before(async function () {
    await c.init();
    signers = await ethers.getSigners();
    const keys = { E: gjkr(5, 3), C: gjkr(5, 3), Z: gjkr(5, 3) };
    params = { eid: 31337n, Kep: 3n, weighted: 0n, YE: keys.E.Y, YC: keys.C.Y, vmin: 0n, vmax: 10n, uniq: 0n, sq: 0n, smin: 0n, smax: 10n };
    voters = Array.from({ length: 16 }, () => pr.newVoter());

    const deployPoseidon = async (n) => {
      const ct = await new ethers.ContractFactory(poseidonContract.generateABI(n), poseidonContract.createCode(n), signers[0]).deploy();
      await ct.waitForDeployment();
      return ct.getAddress();
    };
    const V = {};
    for (const n of ["VoteVerifier", "VoteBatchVerifier", "RegisterVerifier", "PartialDecVerifier", "CombineVerifier", "CancelVerifier"]) {
      V[n] = await (await (await ethers.getContractFactory(n)).deploy()).getAddress();
    }
    const now = (await ethers.provider.getBlock("latest")).timestamp;
    election = await (await ethers.getContractFactory("Election")).deploy({
      ea: signers[0].address, trustees: signers.slice(1, 6).map((x) => x.address),
      voteVerifier: V.VoteVerifier, registerVerifier: V.RegisterVerifier, partialVerifier: V.PartialDecVerifier,
      combineVerifier: V.CombineVerifier, cancelVerifier: V.CancelVerifier, voteBatchVerifier: V.VoteBatchVerifier,
      p2: await deployPoseidon(2), p4: await deployPoseidon(4), p5: await deployPoseidon(5), p6: await deployPoseidon(6),
      regEnd: now + 10_000, voteStart: now + 10_100, voteEnd: now + 10_100 + 5 * EPOCH, epochLen: EPOCH,
      eid: params.eid, Kep: params.Kep, weighted: params.weighted,
      mode: [params.vmin, params.vmax, params.uniq, params.sq, params.smin, params.smax],
    });
    const hE = Array.from({ length: 5 }, (_, i) => keys.E.vk[i + 1].map(String));
    for (let i = 1; i <= 3; i++) await election.connect(signers[i]).approveKeys(keys.E.Y.map(String), keys.C.Y.map(String), keys.Z.Y.map(String), hE, ethers.ZeroHash);

    tree = new MerkleTree(20);
    const escTree = new MerkleTree(20);
    const leaves = voters.map((v, i) => { v.leafIndex = i; return v.leaf; });
    const escLeaves = voters.map((v) => pr.escLeaf(pr.makeEscrow(v, params).esc));
    const old = tree.root(), sib = tree.pathAt(4, 0);
    tree.append(leaves);
    const rp = await prove(COMMON, "register", { oldRoot: old, newRoot: tree.root(), subIndex: 0, leaves, siblings: sib.pathElements });
    const eOld = escTree.root(), eSib = escTree.pathAt(4, 0);
    escTree.append(escLeaves);
    const ep = await prove(COMMON, "register", { oldRoot: eOld, newRoot: escTree.root(), subIndex: 0, leaves: escLeaves, siblings: eSib.pathElements });
    await election.registerBatch(leaves, tree.root(), sol(rp.proof), escLeaves, escTree.root(), sol(ep.proof), "0x");
    await time(10_000);
    await election.freeze();
    await time(100);
  });

  const ballotFor = (voter, epoch, v = [10n, ...Array(CB - 1).fill(0n)]) => pr.makeBallot(voter, params, tree, voter.leafIndex, epoch, v);

  it("two ballots of the same voter, same epoch and same choice, have different tau; tau = H(enf)", function () {
    const a = ballotFor(voters[0], 0), b = ballotFor(voters[0], 0);
    expect(a.pub.tau).to.not.equal(b.pub.tau);
    expect(a.pub.tau).to.equal(c.H(...a.pub.enf));
    expect(b.pub.tau).to.equal(c.H(...b.pub.enf));
  });

  it("tau cannot be recomputed from sk alone", function () {
    const v = voters[1];
    const taus = Array.from({ length: 5 }, () => ballotFor(v, 0).pub.tau);
    expect(new Set(taus.map(String)).size).to.equal(taus.length); // sk, eid and epoch fixed, tau still fresh
    // none of the values a coercer with sk could compute under the old rule H(sk, eid, epoch, k)
    const guesses = new Set();
    for (let e = 0n; e < 5n; e++) for (let k = 0n; k < 8n; k++) guesses.add(String(c.H(v.sk, params.eid, e, k)));
    for (const t of taus) expect(guesses.has(String(t))).to.equal(false);
    // nor any simple function of sk and the public parameters
    for (const g of [c.H(v.sk), c.H(v.sk, params.eid), pr.nullifier(v.sk, params.eid), v.idc, v.leaf]) expect(taus.map(String)).to.not.include(String(g));
  });

  it("a valid ballot with a changed tau is rejected on-chain; the unchanged one is accepted once", async function () {
    const epoch = Number(await election.currentEpoch());
    const b = ballotFor(voters[2], epoch);
    const p = await prove(DIR, "vote", b.input);
    const args = [b.pub.tau, b.pub.epoch, b.pub.enf, b.pub.ballot.flat(), sol(p.proof)];
    await expect(election.castVote(args[0] + 1n, ...args.slice(1))).to.be.revertedWith("bad ballot proof");
    const other = ballotFor(voters[2], epoch).pub.tau; // a well-formed tau of another ballot by the same voter
    await expect(election.castVote(other, ...args.slice(1))).to.be.revertedWith("bad ballot proof");
    await election.castVote(...args);
    await expect(election.castVote(...args)).to.be.revertedWith("tag used");
  });

  it("epoch stays bound to the proof: re-posting a ballot under the next epoch is rejected", async function () {
    const epoch = Number(await election.currentEpoch());
    const b = ballotFor(voters[3], epoch);
    const p = await prove(DIR, "vote", b.input);
    await time(EPOCH);
    const next = BigInt(await election.currentEpoch());
    expect(next).to.equal(BigInt(epoch) + 1n);
    await expect(election.castVote(b.pub.tau, next, b.pub.enf, b.pub.ballot.flat(), sol(p.proof))).to.be.revertedWith("bad ballot proof");
  });
});
