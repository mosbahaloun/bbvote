# bbvote: repeated timing measurements (5 runs per configuration)

**Date:** 2026-12-12.
**Machine:** MacBook Pro, Apple M1 (8 cores), 8 GB RAM, macOS 27.2.1 (build 26B131).
**Software:** Node v24.3.0, Hardhat 2.29.2, circom 2.1.6, snarkjs 0.7.6.

**Code:** the current working tree, with both coercion-resistance changes from `report.md` (nf·H, and tau = Poseidon(E_nf)). No protocol code, circuits or contracts were changed for these runs.

**Setup:** Groth16 keys from `build/ptau/pot17_final.ptau`, with T = 3 of 5 trustees and a single-contributor test setup. Proofs are made with snarkjs (WASM witness generation) in Node. The mixing steps use JS, with 2 mixers and 16 shuffle-proof rounds.

## Method

- **Election runs.** For each C in {2, 5, 10}, I ran `scripts/setup.sh C 3 5 build/ptau/pot17_final.ptau` to switch the active build. Then I ran `MIX=1 npx hardhat test test/election.test.js` 5 times, and copied `results/e2e_C<C>.json` to `results/runs/e2e_C<C>_run<k>.json` after each run.
- **Mix runs.** I ran `npx hardhat test test/mix.test.js` 5 times on the C = 5 build. Its `stats:` line was parsed into `results/runs/mix_run<k>.json`. This test always uses its own C = 3, with 9 ballots, 2 mixers and 16 rounds.
- **Statistics.** `node scripts/summarise-runs.js` computes them and writes `results/repeat_summary.json`.
  - Each value below is the mean ± sample standard deviation (n − 1) over the 5 runs, in seconds.
  - An e2e file stores only the mean of each field within one run. For example, the ballot proof is the mean of 9 proofs. So the sd is the spread between runs of those per-run means, not the spread of single proofs.
  - The "Samples per run" column gives how many measurements each per-run mean covers.
- **Pass rate.** Every run passed: 8 passing in each of the 15 election runs and 6 passing in each of the 5 mix runs, with 0 failing.
- **Logs.** The raw logs are in `results/runs/logs/`.

## Timings from the election test (`MIX=1`)

**Blinded tags.** The `MIX=1` path records the shuffle, the blinded tags and the comparisons as one value, "Mix total". So the election test has no separate value for blinded tags. The separate tag time comes from `mix.test.js` in the next section (9 ballots plus 1 cancellation entry, C = 3).

**Mix total** covers the 10 ballots posted in the test. The audit re-verifies the whole mix transcript.

**Outliers.** At C = 5, the audit total has one slow run (run 5: 38.45 s; the other four are 31.54–32.66 s). The partial decryption and result proofs in the same run were also slow (1.27 s and 3.64 s). This looks like interference from the machine itself, not from the protocol. These runs were kept in the statistics.

### C = 2

| Step | Mean ± sd (s) | Min–max (s) | Samples per run |
|---|---|---|---|
| Escrow proof (voter) | 0.57 ± 0.02 | 0.56–0.62 | 20 |
| Ballot proof (voter) | 1.57 ± 0.10 | 1.47–1.71 | 9 |
| Registration proof (EA, 16 voters) | 1.08 ± 0.03 | 1.05–1.12 | 2 |
| Cancellation proof π_L (EA) | 0.96 ± 0.10 | 0.90–1.14 | 1 |
| Blinded tags | not measured separately | — | — |
| Partial decryption proof (trustee) | 0.49 ± 0.02 | 0.47–0.52 | 3 |
| Result proof (combine) | 1.08 ± 0.01 | 1.07–1.09 | 1 |
| Mix total (shuffle + tags + comparisons, 10 ballots) | 26.01 ± 0.77 | 25.46–27.37 | 1 |
| Audit total | 27.20 ± 0.48 | 26.80–28.04 | 1 |
| DKG ×3 (5 trustees) | 5.57 ± 0.31 | 5.38–6.10 | 1 |

### C = 5

| Step | Mean ± sd (s) | Min–max (s) | Samples per run |
|---|---|---|---|
| Escrow proof (voter) | 0.58 ± 0.02 | 0.55–0.61 | 20 |
| Ballot proof (voter) | 1.84 ± 0.07 | 1.75–1.91 | 9 |
| Registration proof (EA, 16 voters) | 1.06 ± 0.02 | 1.02–1.08 | 2 |
| Cancellation proof π_L (EA) | 0.91 ± 0.03 | 0.87–0.94 | 1 |
| Blinded tags | not measured separately | — | — |
| Partial decryption proof (trustee) | 0.99 ± 0.16 | 0.86–1.27 | 3 |
| Result proof (combine) | 3.08 ± 0.33 | 2.76–3.64 | 1 |
| Mix total (shuffle + tags + comparisons, 10 ballots) | 30.47 ± 0.07 | 30.39–30.59 | 1 |
| Audit total | 33.23 ± 2.95 | 31.54–38.45 | 1 |
| DKG ×3 (5 trustees) | 5.48 ± 0.06 | 5.44–5.59 | 1 |

### C = 10

| Step | Mean ± sd (s) | Min–max (s) | Samples per run |
|---|---|---|---|
| Escrow proof (voter) | 0.61 ± 0.07 | 0.55–0.72 | 20 |
| Ballot proof (voter) | 3.13 ± 0.25 | 2.99–3.57 | 9 |
| Registration proof (EA, 16 voters) | 1.15 ± 0.10 | 1.05–1.32 | 2 |
| Cancellation proof π_L (EA) | 0.91 ± 0.03 | 0.88–0.95 | 1 |
| Blinded tags | not measured separately | — | — |
| Partial decryption proof (trustee) | 1.67 ± 0.05 | 1.60–1.71 | 3 |
| Result proof (combine) | 4.98 ± 0.22 | 4.76–5.25 | 1 |
| Mix total (shuffle + tags + comparisons, 10 ballots) | 38.48 ± 0.11 | 38.40–38.66 | 1 |
| Audit total | 39.17 ± 0.18 | 39.03–39.48 | 1 |
| DKG ×3 (5 trustees) | 5.54 ± 0.17 | 5.45–5.84 | 1 |

## `mix.test.js`: Phase 5 broken into steps (C = 3, 9 ballots, 1 cancellation, 2 mixers, 16 rounds, C = 5 build)

| Step | Mean ± sd (s) | Min–max (s) |
|---|---|---|
| shuffle | 12.31 ± 1.31 | 11.64–14.64 |
| tags | 5.16 ± 0.07 | 5.08–5.25 |
| comparisons | 13.20 ± 0.83 | 12.75–14.68 |

In every run, the other fields of the stats line were the same: 9 ballots, 1 cancellation entry, 1 dropped by cancellation, 3 comparisons and 5 counted. Shuffle and comparisons each have one slow run (run 4: 14.64 s and 14.68 s). The other four runs are within 11.64–11.87 s and 12.75–13.01 s.

## Gas at C = 2 (new build)

| Operation | Mean gas | Range over 5 runs |
|---|---|---|
| castVote (single ballot) | 379,381 | 379,369–379,388 |
| Registration, per voter (registerBatch of 16 ÷ 16) | 54,283 | 54,280–54,286 |
| Registration batch (16 voters) | 868,527 | 868,474–868,570 |
| submitCancellation | 291,604 | 291,582–291,618 |
| postAggregate | 278,436 | 278,414–278,450 |
| submitPartial (per trustee) | 416,998 | 416,996–417,008 |
| finalize | 492,519 | 492,514–492,526 |

- castVote is the mean over the 9 ballots of each run, each posted on its own (not in a batch).
- `registerBatch` registers 16 voters in one call, with one proof for the eligibility tree and one for the escrow tree. Registration per voter is that cost divided by 16.
- Deployment gas was identical in all 5 runs, for example VoteVerifier 826,077 and Election 3,821,329.

### Gas consistency check (all C)

`summarise-runs.js` lists the gas fields that are not identical in all 5 runs. For every C, these are: `approveKeys`, `registerBatch (16 leaves)`, `castVote`, `submitCancellation`, `postAggregate`, `submitPartial` and `finalize`.

- **Size of the differences.** They are tiny: at most 144 gas, which is under 0.02%. All the transaction values differ by multiples of 12 gas.
- **Cause.** These calls carry fresh random data in each run (keys, ciphertexts and proofs). Calldata costs 4 gas per zero byte and 16 per non-zero byte, so the cost moves slightly with the data. The test summary's rounding of the per-run mean can add a few more gas.
- **Deployments.** Every deployment, which has no random input, is identical in all runs.

Gas means across the 5 runs (range in brackets):

| | C = 2 | C = 5 | C = 10 |
|---|---|---|---|
| castVote | 379,381 (379,369–379,388) | 472,922 (472,908–472,931) | 626,211 (626,201–626,217) |
| registerBatch (16 leaves) | 868,527 (868,474–868,570) | 868,584 (868,550–868,604) | 868,533 (868,522–868,552) |
| submitCancellation | 291,604 (291,582–291,618) | 291,325 (291,311–291,335) | 291,385 (291,380–291,392) |
| postAggregate | 278,436 (278,414–278,450) | 553,719 (553,702–553,738) | 1,012,175 (1,012,151–1,012,211) |
| submitPartial | 416,998 (416,996–417,008) | 649,969 (649,947–649,983) | 1,039,265 (1,039,246–1,039,274) |
| finalize | 492,519 (492,514–492,526) | 776,456 (776,446–776,470) | 1,224,467 (1,224,453–1,224,477) |
| approveKeys | 323,492 (323,461–323,509) | 323,474 (323,452–323,488) | 323,444 (323,420–323,468) |

## C = 2 rebuild

`build/C2` predated both changes. I backed up the old C = 2 keys to `build/old-keys/C2/`, deleted `build/C2/vote.*` and `build/C2/vote_js`, and ran `scripts/setup.sh 2 3 5 build/ptau/pot17_final.ptau`.

| C = 2 vote circuit | Old build (nf·G, tau = H(sk, eid, epoch, k)) | New build |
|---|---|---|
| Non-linear constraints | 17,717 | **17,693** |
| Linear constraints | 0 | 0 |
| Public inputs | 16 | 16 |
| Private inputs | 61 | 60 |
| Wires | | 17,680 |

The drop of 24 constraints matches the drop at C = 5 and C = 10. The C = 2 partialdec (5,378) and combine (15,101) circuits do not depend on either change, so their keys were reused.

## Final check

I ran `scripts/setup.sh 5 3 5 build/ptau/pot17_final.ptau` and then `npx hardhat test`: **33 passing, 0 failing** (9 min), and `build/current.txt` reads `C=5 T=3 N=5`. The 33 tests are batch 8, election 8, mix 6, modes 4 and tag 7. Election `result: 39, 5, 0, 13, 13 | expected: 39, 5, 0, 13, 13`; mix `result: 7, 20, 23 | expected: 7, 20, 23`.

This full run is without `MIX=1`, and it rewrote `results/e2e_C5.json` (the run without mixing) and `results/batch_C5.json`. The `MIX=1` figures for C = 5 are in `results/runs/e2e_C5_run5.json`.

## Files

- **New:**
  - `scripts/summarise-runs.js`
  - `results/repeat_summary.json`
  - `results/runs/`, which holds `e2e_C{2,5,10}_run{1..5}.json` and `mix_run{1..5}.json`, plus:
    - `logs/`: every test and setup log;
    - `before_repeat/`: copies of `results/e2e_C2/C5/C10.json` as they were before these runs.
- **Overwritten by the test runs:** `results/e2e_C2.json`, `e2e_C5.json` and `e2e_C10.json` now hold the last run of each C. The exceptions are `e2e_C5.json` and `batch_C5.json`, which the final full run rewrote (see Final check). The old `results/e2e_C2.json` came from the pre-fix C = 2 build and ran without `MIX=1`.
- **Regenerated by `setup.sh`:**
  - the `contracts/generated/*Verifier.sol` files;
  - `contracts/ElectionConfig.sol`;
  - the C = 2 vote keys.
  - The build is now back at C = 5, so the generated contracts again match the C = 5 keys.
- Nothing was committed or pushed.
