// Phase 5 version 2 (mixing) — off-chain test, no circuits needed.
// Re-votes, one in-person override, verifiable shuffle, blinded tags,
// encrypted comparisons, public audit and tampering attempts.
const { expect } = require("chai");
const c = require("../lib/crypto");
const h = require("../lib/hom");
const pr = require("../lib/protocol");
const { MerkleTree } = require("../lib/merkle");
const { gjkr } = require("../lib/dkg");
const { runPhase5, auditPhase5, aggregateFinal } = require("../lib/mixfilter");

const C = 3;
const ROUNDS = 16; // shuffle-proof rounds: 2^-16 soundness, test only (use >= 80 in practice)
const MIXERS = 2;

describe("Phase 5 v2: mix, tag, cancel, keep latest (off-chain)", function () {
  let keys, params, voters, tree, ballots, cancel, out, pub, expected;

  before(async function () {
    await c.init();
    keys = { E: gjkr(5, 3), C: gjkr(5, 3), Z: gjkr(5, 3) };
    params = { eid: 99n, Kep: 3n, weighted: 0n, YE: keys.E.Y, YC: keys.C.Y, vmin: 0n, vmax: 10n, uniq: 0n, sq: 0n, smin: 0n, smax: 10n };
    pub = { C, YE: keys.E.Y, YC: keys.C.Y, vkZ: keys.Z.vk, vkC: keys.C.vk };

    voters = Array.from({ length: 6 }, () => pr.newVoter());
    tree = new MerkleTree(20);
    tree.append(voters.map((v) => v.leaf));

    // posting order (index) -> who votes what
    const script = [
      [0, [10n, 0n, 0n]], // voter 0, later re-votes
      [1, [0n, 10n, 0n]],
      [2, [0n, 0n, 10n]], // voter 2 votes three times
      [3, [10n, 0n, 0n]], // voter 3 later votes in person -> cancelled
      [2, [5n, 5n, 0n]],
      [0, [0n, 3n, 7n]], // voter 0's final ballot
      [4, [2n, 2n, 6n]],
      [2, [1n, 1n, 8n]], // voter 2's final ballot
      [5, [4n, 4n, 2n]],
    ];
    ballots = script.map(([who, v], index) => {
      const b = pr.makeBallot(voters[who], params, tree, who, 0, index % 3, v);
      return { index, enf: b.pub.enf, ballot: b.pub.ballot, who, v };
    });
    // expected: latest ballot per voter, voter 3 cancelled
    const latest = new Map();
    ballots.forEach((b) => latest.set(b.who, b.v));
    latest.delete(3);
    expected = Array(C).fill(0n);
    for (const v of latest.values()) v.forEach((x, j) => (expected[j] += x));

    // EA: re-randomised escrow of the in-person voter
    const esc = pr.makeEscrow(voters[3], params).esc;
    cancel = [c.rerand(c.ctFromFlat(esc), params.YC)];
  });

  it("runs the mix-and-filter and counts the latest ballot of every non-cancelled voter", function () {
    out = runPhase5(ballots, cancel, keys, { C, YE: params.YE, YC: params.YC, mixers: MIXERS, rounds: ROUNDS, Qz: [1, 3, 4], Qc: [2, 4, 5], Qg: [1, 2, 3] });
    console.log("      stats:", JSON.stringify(out.stats));
    expect(out.stats.counted).to.equal(5); // voters 0, 1, 2, 4, 5
    expect(out.stats.droppedByCancel).to.equal(1);
    expect(out.stats.comparisons).to.equal(3); // voter 0: 1, voter 2: 2

    // shuffled tuples share no ciphertext with the posted ballots
    const posted = new Set(ballots.flatMap((b) => b.ballot.map((f) => f.map(String).join(":"))));
    const finalCts = out.final.flatMap((b) => b.map((ct) => c.ctFlat(ct).map(String).join(":")));
    expect(finalCts.some((x) => posted.has(x))).to.equal(false);

    // decrypt the aggregate with 3 of 5 election-key shares
    const A = aggregateFinal(out.final, C);
    const result = A.map((ct) => {
      const M = h.combine(ct, [1, 2, 4].map((k) => h.partial(ct, keys.E.shares[k], k, 7n)));
      return c.dlogSmall(M, params.vmax * 10n);
    });
    console.log("      result:", result.map(String).join(", "), "| expected:", expected.map(String).join(", "));
    expect(result).to.deep.equal(expected);
  });

  it("passes the public audit", function () {
    const t0 = Date.now();
    const final = auditPhase5(ballots, cancel, out.transcript, pub);
    console.log(`      audit: ${Date.now() - t0} ms`);
    expect(final.length).to.equal(out.final.length);
  });

  it("detects a mixer that alters a ciphertext", function () {
    const st = out.transcript.mixStages[0];
    const bad = st.main.output.slice();
    bad[0] = bad[0].map((ct, x) => (x === bad[0].length - 1 ? h.rerandWith(ct, params.YE, 5n) : ct));
    const t = { ...out.transcript, mixStages: [{ ...st, main: { ...st.main, output: bad } }, ...out.transcript.mixStages.slice(1)] };
    expect(() => auditPhase5(ballots, cancel, t, pub)).to.throw();
  });

  it("detects a mixer that drops a ballot", function () {
    const st = out.transcript.mixStages[1];
    const t = { ...out.transcript, mixStages: [out.transcript.mixStages[0], { ...st, main: { ...st.main, output: st.main.output.slice(1) } }] };
    expect(() => auditPhase5(ballots, cancel, t, pub)).to.throw();
  });

  it("detects a flipped comparison and a wrong kept set", function () {
    const cmp = out.transcript.comparisons[0];
    const flipped = { ...cmp, record: { ...cmp.record, result: !cmp.record.result } };
    const t1 = { ...out.transcript, comparisons: [flipped, ...out.transcript.comparisons.slice(1)] };
    expect(() => auditPhase5(ballots, cancel, t1, pub)).to.throw();
    const t2 = { ...out.transcript, kept: out.transcript.kept.slice(1) };
    expect(() => auditPhase5(ballots, cancel, t2, pub)).to.throw("kept ballots differ");
  });

  it("detects a forged tag", function () {
    const e = out.transcript.tagEntries[0];
    const forged = { ...e, T: c.add(e.T, c.gen()) };
    const t = { ...out.transcript, tagEntries: [forged, ...out.transcript.tagEntries.slice(1)] };
    expect(() => auditPhase5(ballots, cancel, t, pub)).to.throw();
  });
});
