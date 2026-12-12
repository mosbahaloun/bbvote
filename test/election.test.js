// End-to-end test of the core protocol (batch size 1) with attack tests.
const { expect } = require("chai");
const { ethers, network } = require("hardhat");
const fs = require("fs");
const path = require("path");
const { poseidonContract } = require("circomlibjs");

const c = require("../lib/crypto");
const pr = require("../lib/protocol");
const { MerkleTree } = require("../lib/merkle");
const { gjkr } = require("../lib/dkg");
const { prove, verify, sol } = require("../lib/prover");
const audit = require("../lib/audit");
const mix = require("../lib/mixfilter");

const [, CFG_C, CFG_T, CFG_N] = fs.readFileSync(path.join(__dirname, "../build/current.txt"), "utf8").match(/C=(\d+) T=(\d+) N=(\d+)/);
const C = Number(CFG_C), T = Number(CFG_T), NT = Number(CFG_N);
const DIR = path.join(__dirname, `../build/C${C}`);
const COMMON = path.join(__dirname, "../build/common");
const EPOCH = 3600;
const gas = {};
const timing = {};
const note = (k, v) => { (gas[k] = gas[k] || []).push(Number(v)); };
const noteT = (k, v) => { (timing[k] = timing[k] || []).push(v); };
const ptStr = (p) => p.map(String);
const time = async (s) => { await network.provider.send("evm_increaseTime", [s]); await network.provider.send("evm_mine"); };

async function deployPoseidon(n) {
  const [s] = await ethers.getSigners();
  const f = new ethers.ContractFactory(poseidonContract.generateABI(n), poseidonContract.createCode(n), s);
  const ct = await f.deploy();
  await ct.waitForDeployment();
  note(`deploy Poseidon${n}`, (await ct.deploymentTransaction().wait()).gasUsed);
  return ct;
}

describe(`Election core protocol (C=${C}, ${T}-of-${NT} trustees, batch size 1)`, function () {
  let signers, ea, trustees, relayer, outsider;
  let keys, params, election, tree, escTree, voters;
  const cancelledVoters = new Set();
  const regBatches = [];
  const expected = Array(C).fill(0n);
  const cast = []; // { voter, v, epoch, k, index }

  before(async function () {
    await c.init();
    signers = await ethers.getSigners();
    ea = signers[0];
    trustees = signers.slice(1, 1 + NT);
    relayer = signers[1 + NT];
    outsider = signers[2 + NT];

    // ---- Phase 0: GJKR DKG for the election key, credential key and blinding secret
    const t0 = Date.now();
    keys = { E: gjkr(NT, T), C: gjkr(NT, T), Z: gjkr(NT, T, { cheaters: [2] }) };
    noteT("DKG x3 (5 trustees, JS)", Date.now() - t0);
    expect(keys.Z.transcript.QUAL).to.deep.equal([1, 3, 4, 5]); // cheating dealer 2 disqualified

    params = {
      eid: 20261122n, Kep: 3n, weighted: 0n, YE: keys.E.Y, YC: keys.C.Y,
      vmin: 0n, vmax: 10n, uniq: 0n, sq: 0n, smin: 0n, smax: 10n, // score voting: 10 points
    };
  });

  it("deploys and approves keys with T trustee signatures", async function () {
    const p2 = await deployPoseidon(2), p4 = await deployPoseidon(4), p5 = await deployPoseidon(5), p6 = await deployPoseidon(6);
    const V = {};
    for (const n of ["VoteVerifier", "VoteBatchVerifier", "RegisterVerifier", "PartialDecVerifier", "CombineVerifier", "CancelVerifier"]) {
      V[n] = await (await ethers.getContractFactory(n)).deploy();
      note(`deploy ${n}`, (await V[n].deploymentTransaction().wait()).gasUsed);
    }
    const now = (await ethers.provider.getBlock("latest")).timestamp;
    const setup = {
      ea: ea.address,
      trustees: trustees.map((t) => t.address),
      voteVerifier: await V.VoteVerifier.getAddress(),
      registerVerifier: await V.RegisterVerifier.getAddress(),
      partialVerifier: await V.PartialDecVerifier.getAddress(),
      combineVerifier: await V.CombineVerifier.getAddress(),
      cancelVerifier: await V.CancelVerifier.getAddress(),
      voteBatchVerifier: await V.VoteBatchVerifier.getAddress(),
      p2: await p2.getAddress(), p4: await p4.getAddress(), p5: await p5.getAddress(), p6: await p6.getAddress(),
      regEnd: now + 10_000, voteStart: now + 10_100, voteEnd: now + 10_100 + 3 * EPOCH, epochLen: EPOCH,
      eid: params.eid, Kep: params.Kep, weighted: params.weighted,
      mode: [params.vmin, params.vmax, params.uniq, params.sq, params.smin, params.smax],
    };
    const F = await ethers.getContractFactory("Election");
    election = await F.deploy(setup);
    const rc = await election.deploymentTransaction().wait();
    note("deploy Election", rc.gasUsed);

    const hE = Array.from({ length: NT }, (_, i) => ptStr(keys.E.vk[i + 1]));
    const bundle = ethers.keccak256(ethers.toUtf8Bytes(audit.serialise({ C: keys.C.vk, Z: keys.Z.vk, ZY: keys.Z.Y })));
    const args = [ptStr(keys.E.Y), ptStr(keys.C.Y), ptStr(keys.Z.Y), hE, bundle];
    await expect(election.connect(outsider).approveKeys(...args)).to.be.revertedWith("only trustee");
    for (let i = 0; i < T; i++) {
      const tx = await election.connect(trustees[i]).approveKeys(...args);
      note("approveKeys", (await tx.wait()).gasUsed);
    }
    expect(await election.keysSet()).to.equal(true);
    expect(await election.paramsHash()).to.equal(pr.paramsHash(params));
  });

  it("registers voters in proven batches (escrow proofs checked by the EA)", async function () {
    tree = new MerkleTree(20);
    escTree = new MerkleTree(20);
    voters = Array.from({ length: 20 }, () => pr.newVoter());
    const ph = pr.paramsHash(params);
    for (let bIdx = 0; bIdx * 16 < voters.length; bIdx++) {
      const group = voters.slice(bIdx * 16, bIdx * 16 + 16);
      const leaves = Array(16).fill(0n), idc = Array(16).fill(0n), w = Array(16).fill(0n);
      const esc = Array.from({ length: 16 }, () => [0n, 0n, 0n, 0n]);
      const proofs = Array.from({ length: 16 }, () => Array(8).fill(0n));
      const jsonProofs = [];
      for (let i = 0; i < group.length; i++) {
        const e = pr.makeEscrow(group[i], params);
        const p = await prove(COMMON, "escrow", e.input);
        noteT("escrow proof (voter)", p.ms);
        expect(await verify(COMMON, "escrow", p.proof, p.publicSignals)).to.equal(true); // EA check
        const s = sol(p.proof);
        leaves[i] = group[i].leaf; idc[i] = group[i].idc; w[i] = group[i].w; esc[i] = e.esc;
        group[i].esc = e.esc;
        proofs[i] = [...s.a, ...s.b.flat(), ...s.c];
        jsonProofs.push(p.proof);
        group[i].leafIndex = bIdx * 16 + i;
      }
      const old = tree.root();
      const sib = tree.pathAt(4, bIdx);
      tree.append(leaves);
      const rp = await prove(COMMON, "register", { oldRoot: old, newRoot: tree.root(), subIndex: bIdx, leaves, siblings: sib.pathElements });
      noteT("register append proof (EA, 16 leaves)", rp.ms);
      // escrow tree: H(escrow) at the same positions
      const escLeaves = leaves.map((l, i) => (l === 0n ? 0n : pr.escLeaf(esc[i])));
      const escOld = escTree.root();
      const escSib = escTree.pathAt(4, bIdx);
      escTree.append(escLeaves);
      const ep = await prove(COMMON, "register", { oldRoot: escOld, newRoot: escTree.root(), subIndex: bIdx, leaves: escLeaves, siblings: escSib.pathElements });
      const escArgs = [escLeaves, escTree.root(), sol(ep.proof)];
      const escrowData = ethers.AbiCoder.defaultAbiCoder().encode(
        ["uint256[16]", "uint256[16]", "uint256[4][16]", "uint256[8][16]"], [idc, w, esc, proofs]);
      if (bIdx === 0) {
        // attack: a non-EA account cannot register
        await expect(election.connect(outsider).registerBatch(leaves, tree.root(), sol(rp.proof), ...escArgs, escrowData)).to.be.revertedWith("only EA");
        // attack: the EA cannot post leaves other than the proven ones (ghost credential)
        const forged = leaves.slice(); forged[15] = c.H(123n, 1n);
        await expect(election.registerBatch(forged, tree.root(), sol(rp.proof), ...escArgs, escrowData)).to.be.revertedWith("bad append proof");
        // attack: escrow leaves must be the proven ones too
        const badEsc = escLeaves.slice(); badEsc[0] = badEsc[0] + 1n;
        await expect(election.registerBatch(leaves, tree.root(), sol(rp.proof), badEsc, escTree.root(), sol(ep.proof), escrowData)).to.be.revertedWith("bad escrow append proof");
      }
      const tx = await election.registerBatch(leaves, tree.root(), sol(rp.proof), ...escArgs, escrowData);
      note("registerBatch (16 leaves)", (await tx.wait()).gasUsed);
      regBatches.push({ leaves, escLeaves, idc, w, esc, proofs: jsonProofs });
    }
    expect(await election.root()).to.equal(tree.root());
    expect(await election.escRoot()).to.equal(escTree.root());
    expect(await election.registeredLeaves()).to.equal(20n);
  });

  it("freezes the root at registration close", async function () {
    await expect(election.freeze()).to.be.revertedWith("cannot freeze yet");
    await time(10_000);
    const fake = new MerkleTree(20); fake.append([1n]);
    const zp = { a: [0, 0], b: [[0, 0], [0, 0]], c: [0, 0] };
    await expect(election.registerBatch(Array(16).fill(0n), fake.root(), zp, Array(16).fill(0n), fake.root(), zp, "0x"))
      .to.be.revertedWith("registration closed");
    await election.freeze();
    expect(await election.frozenRoot()).to.equal(tree.root());
    await time(100);
  });

  async function vote(voter, v, k, opts = {}) {
    const epoch = Number(await election.currentEpoch());
    const b = pr.makeBallot(voter, params, tree, voter.leafIndex, epoch, k, v);
    const p = await prove(DIR, "vote", b.input);
    noteT(`vote proof (voter, C=${C})`, p.ms);
    const args = [b.pub.tau, b.pub.epoch, b.pub.enf, b.pub.ballot.flat(), sol(p.proof)];
    const tx = await election.connect(opts.from || relayer).castVote(...args);
    note("castVote", (await tx.wait()).gasUsed);
    return { b, p, args, epoch };
  }

  it("accepts valid ballots from any relayer and supports re-voting across epochs", async function () {
    // epoch 0
    for (let i = 0; i < 6; i++) {
      const v = Array(C).fill(0n);
      v[i % C] = 10n;
      const r = await vote(voters[i], v, 0, { from: i % 2 ? relayer : outsider });
      cast.push({ voter: i, v, epoch: r.epoch, k: 0 });
    }
    // voter 2 changes their mind in the same epoch (k = 1)
    const v2 = Array(C).fill(0n); v2[0] = 5n; v2[1] = 5n;
    await vote(voters[2], v2, 1);
    cast.push({ voter: 2, v: v2, epoch: 0, k: 1 });

    await time(EPOCH);
    // epoch 1: voter 1 (coerced earlier) re-votes
    const v1 = Array(C).fill(0n); v1[C - 2] = 3n; v1[C - 1] = 7n;
    await vote(voters[1], v1, 0);
    cast.push({ voter: 1, v: v1, epoch: 1, k: 0 });
    // voter 7 votes for the first time
    const v7 = Array(C).fill(0n); v7[0] = 4n; v7[C - 1] = 6n;
    await vote(voters[7], v7, 0);
    cast.push({ voter: 7, v: v7, epoch: 1, k: 0 });
    expect(await election.ballotCount()).to.equal(9n);

    // expected tally = latest ballot per voter
    const latest = new Map();
    cast.forEach((x) => latest.set(x.voter, x.v));
    for (const v of latest.values()) v.forEach((x, j) => (expected[j] += x));
  });

  it("rejects replayed tags, stale epochs, altered ciphertexts and forged roots", async function () {
    const epoch = Number(await election.currentEpoch());
    const v = Array(C).fill(0n); v[0] = 10n;
    const b = pr.makeBallot(voters[9], params, tree, voters[9].leafIndex, epoch, 0, v);
    const p = await prove(DIR, "vote", b.input);
    const good = [b.pub.tau, b.pub.epoch, b.pub.enf, b.pub.ballot.flat(), sol(p.proof)];

    // a relayer changes one ciphertext coordinate
    const altered = b.pub.ballot.flat().slice(); altered[2] = altered[2] + 1n;
    await expect(election.castVote(good[0], good[1], good[2], altered, good[4])).to.be.revertedWith("bad ballot proof");
    // wrong epoch claimed
    await expect(election.castVote(good[0], BigInt(epoch) + 1n, good[2], good[3], good[4])).to.be.revertedWith("stale epoch");
    // valid once ...
    await election.castVote(...good);
    cast.push({ voter: 9, v, epoch, k: 0 });
    expected[0] += 10n;
    // ... but never twice
    await expect(election.castVote(...good)).to.be.revertedWith("tag used");

    // a ballot proven in an earlier epoch cannot be posted later (blocks old-ballot replay)
    const b2 = pr.makeBallot(voters[10], params, tree, voters[10].leafIndex, epoch, 0, v);
    const p2 = await prove(DIR, "vote", b2.input);
    await time(EPOCH);
    await expect(election.castVote(b2.pub.tau, b2.pub.epoch, b2.pub.enf, b2.pub.ballot.flat(), sol(p2.proof))).to.be.revertedWith("stale epoch");

    // an outsider builds a private tree containing their own credential
    const ghost = pr.newVoter();
    const fakeTree = new MerkleTree(20); fakeTree.append([ghost.leaf]);
    const e2 = Number(await election.currentEpoch());
    const fb = pr.makeBallot(ghost, params, fakeTree, 0, e2, 0, v);
    const fp = await prove(DIR, "vote", fb.input);
    await expect(election.castVote(fb.pub.tau, fb.pub.epoch, fb.pub.enf, fb.pub.ballot.flat(), sol(fp.proof))).to.be.revertedWith("bad ballot proof");
  });

  it("cannot prove ballots outside the choice space or beyond the epoch limit", async function () {
    const epoch = Number(await election.currentEpoch());
    const over = pr.makeBallot(voters[11], { ...params, smax: 100n }, tree, voters[11].leafIndex, epoch, 0, [10n, 10n, ...Array(C - 2).fill(0n)]);
    over.input.smax = params.smax; over.input.paramsHash = pr.paramsHash(params); // claim the real election
    await expect(prove(DIR, "vote", over.input)).to.be.rejected; // 20 points > budget of 10
    const neg = pr.makeBallot(voters[11], params, tree, voters[11].leafIndex, epoch, 0, [10n, ...Array(C - 1).fill(0n)]);
    neg.input.k = 3n; // k must be < Kep = 3
    await expect(prove(DIR, "vote", neg.input)).to.be.rejected;
  });

  it("in-person override: the EA posts an anonymous, proven cancellation entry", async function () {
    // voter 4 voted remotely in epoch 0 and now votes at a polling station
    const who = 4;
    const ce = pr.makeCancelEntry(voters[who].esc, params, escTree, voters[who].leafIndex);
    const p = await prove(COMMON, "cancel", ce.input);
    noteT("cancellation proof (EA)", p.ms);
    await expect(election.connect(outsider).submitCancellation(ce.entry, sol(p.proof))).to.be.revertedWith("only EA");
    // attack: an entry that is not a re-randomised registered escrow
    const shifted = c.add([ce.entry[2], ce.entry[3]], c.gen()); // c2 + G: no longer an encryption of a registered nullifier
    const fake = [ce.entry[0], ce.entry[1], shifted[0], shifted[1]];
    await expect(election.submitCancellation(fake, sol(p.proof))).to.be.revertedWith("bad cancellation proof");
    note("submitCancellation", (await (await election.submitCancellation(ce.entry, sol(p.proof))).wait()).gasUsed);
    expect(await election.cancelCount()).to.equal(1n);
    // the entry does not reveal the escrow it came from
    expect(regBatches.some((b) => b.esc.some((e) => e.map(String).join() === ce.entry.map(String).join()))).to.equal(false);

    cancelledVoters.add(who);
    let last;
    cast.forEach((x) => { if (x.voter === who) last = x.v; });
    last.forEach((x, j) => (expected[j] -= x));
  });

  it("tallies: blinded tags, latest-ballot filter, audit, proven partial decryptions and result", async function () {
    await time(3 * EPOCH);
    await expect(election.castVote(0, 0, [0, 0, 0, 0], Array(4 * C).fill(0), { a: [0, 0], b: [[0, 0], [0, 0]], c: [0, 0] }))
      .to.be.revertedWith("voting closed");

    // ballots from chain events only
    const evs = await election.queryFilter(election.filters.BallotCast());
    const ballots = evs.map((e) => ({
      index: Number(e.args.index),
      enf: e.args.enf.map(BigInt),
      ballot: Array.from({ length: C }, (_, j) => e.args.ballot.slice(4 * j, 4 * j + 4).map(BigInt)),
    }));
    expect(ballots.length).to.equal(cast.length);

    const Qz = [1, 3, 4], Qc = [2, 4, 5];
    const voterCount = new Set(cast.map((x) => x.voter)).size - cancelledVoters.size;
    const cancelEvs = await election.queryFilter(election.filters.Cancellation());
    const cancelFlat = cancelEvs.map((e) => e.args.entry.map(BigInt));
    let A, counted, tHash;
    const t0 = Date.now();
    if (process.env.MIX === "1") {
      // version 2: verifiable shuffle, blinded tags, encrypted comparisons
      const rounds = Number(process.env.MIX_ROUNDS || 16);
      const run = mix.runPhase5(ballots, cancelFlat.map(c.ctFromFlat), keys, { C, YE: keys.E.Y, YC: keys.C.Y, mixers: 2, rounds, Qz, Qc, Qg: [1, 2, 3] });
      noteT(`mix + tags + comparisons (${ballots.length} ballots, 2 mixers, ${rounds} rounds, JS)`, Date.now() - t0);
      A = mix.aggregateFinal(run.final, C);
      counted = run.transcript.kept.length;
      tHash = ethers.keccak256(ethers.toUtf8Bytes(audit.serialise(run.transcript)));
      const t1 = Date.now();
      const final = mix.auditPhase5(ballots, cancelFlat.map(c.ctFromFlat), run.transcript, { C, YE: keys.E.Y, YC: keys.C.Y, vkZ: keys.Z.vk, vkC: keys.C.vk });
      noteT("audit of mix transcript (JS)", Date.now() - t1);
      expect(final.length).to.equal(counted);
    } else {
      // version 1: blinded tags without mixing, keep latest per credential
      const entries = ballots.map((bl) => {
        const r = pr.blindAndTag(bl.enf, keys, Qz, Qc, BigInt(bl.index));
        return { index: bl.index, blind: r.blind, decs: r.decs, T: r.T };
      });
      const cancelEntries = cancelFlat.map((f, i) => {
        const r = pr.blindAndTag(f, keys, Qz, Qc, pr.CANCEL_TAG + BigInt(i));
        return { blind: r.blind, decs: r.decs, T: r.T };
      });
      const kept = pr.filterLatest(ballots, entries.map((e) => e.T), new Set(cancelEntries.map((e) => c.ptKey(e.T))));
      noteT(`tagging + filter (${ballots.length} ballots, JS)`, Date.now() - t0);
      A = pr.aggregate(kept.map((i) => ballots[i].ballot), C);
      counted = kept.length;
      const transcript = { Qz, Qc, entries, cancelEntries, kept };
      tHash = ethers.keccak256(ethers.toUtf8Bytes(audit.serialise(transcript)));
      const res = audit.auditFilter({
        ballots, cancel: cancelFlat, transcript: JSON.parse(audit.serialise(transcript)),
        vkZ: Object.fromEntries(Object.entries(keys.Z.vk).map(([k, v]) => [k, v.map(String)])),
        vkC: Object.fromEntries(Object.entries(keys.C.vk).map(([k, v]) => [k, v.map(String)])),
        postedAggregate: A.flatMap(c.ctFlat), C,
      });
      expect(res.counted).to.equal(counted);
    }
    expect(counted).to.equal(voterCount);

    const Aflat = A.flatMap(c.ctFlat);
    await expect(election.connect(outsider).postAggregate(Aflat, counted, tHash)).to.be.revertedWith("only EA");
    note("postAggregate", (await (await election.postAggregate(Aflat, counted, tHash)).wait()).gasUsed);
    const posted = (await Promise.all(Array.from({ length: 4 * C }, (_, i) => election.aggregate(i)))).map(BigInt);
    expect(posted).to.deep.equal(Aflat);

    // registration audit (escrow proofs) from published data
    const reg = await audit.auditRegistration(regBatches, String(pr.paramsHash(params)), COMMON);
    expect(reg).to.equal(20);

    // partial decryptions (proven on-chain); a wrong share is rejected
    const quorum = [1, 3, 4];
    for (const k of quorum) {
      const D = A.map((a) => c.mul(a.c1, keys.E.shares[k]));
      const p = await prove(DIR, "partialdec", { hk: keys.E.vk[k], alpha: A.map((a) => a.c1), D, xk: keys.E.shares[k] });
      noteT(`partial decryption proof (trustee, C=${C})`, p.ms);
      if (k === 1) {
        const bad = D.flat().map(String); bad[0] = String(BigInt(bad[0]) + 1n);
        await expect(election.connect(trustees[0]).submitPartial(bad, sol(p.proof))).to.be.revertedWith("bad partial proof");
      }
      note("submitPartial", (await (await election.connect(trustees[k - 1]).submitPartial(D.flat(), sol(p.proof))).wait()).gasUsed);
    }

    // anyone combines: find M by baby-step giant-step, then prove
    const lam = c.lagrangeAt0(quorum);
    const D = await Promise.all(quorum.map(async (k) => {
      const f = (await election.getPartial(k)).map(BigInt);
      return Array.from({ length: C }, (_, j) => [f[2 * j], f[2 * j + 1]]);
    }));
    const M = A.map((a, j) => {
      let S = c.ZERO;
      quorum.forEach((_, i) => (S = c.add(S, c.mul(D[i][j], lam[i]))));
      return c.dlogSmall(c.sub(a.c2, S), params.vmax * BigInt(counted));
    });
    const cp = await prove(DIR, "combine", { beta: A.map((a) => a.c2), D, lambda: lam, M });
    noteT(`combine proof (anyone, C=${C}, T=${T})`, cp.ms);
    const wrong = M.slice(); wrong[0] += 1n;
    await expect(election.finalize(quorum, wrong, sol(cp.proof))).to.be.revertedWith("bad combine proof");
    note("finalize", (await (await election.connect(outsider).finalize(quorum, M, sol(cp.proof))).wait()).gasUsed);

    const result = (await election.getResult()).map(BigInt);
    expect(result).to.deep.equal(expected);
    console.log("      result:", result.map(String).join(", "), "| expected:", expected.map(String).join(", "));
  });

  after(function () {
    const summary = { C, T, trustees: NT, gas: {}, ms: {} };
    for (const [k, v] of Object.entries(gas)) summary.gas[k] = { mean: Math.round(v.reduce((a, b) => a + b, 0) / v.length), n: v.length };
    for (const [k, v] of Object.entries(timing)) summary.ms[k] = { mean: Math.round(v.reduce((a, b) => a + b, 0) / v.length), n: v.length };
    fs.mkdirSync(path.join(__dirname, "../results"), { recursive: true });
    fs.writeFileSync(path.join(__dirname, `../results/e2e_C${C}.json`), JSON.stringify(summary, null, 2));
    console.log(JSON.stringify(summary, null, 2));
  });
});
