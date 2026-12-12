# bbvote

Prototype implementation and benchmarks for the paper
**"Scalable Blockchain Voting with Batched ZKPs and Decentralised Tallying"**
(M. Alown, M. S. Kiraz, M. A. Bingol, De Montfort University).

The prototype implements the protocol's seven phases on Ethereum (local Hardhat
network): anonymous credentials in a proven eligibility tree, encrypted
ballots on Baby Jubjub with Groth16 validity proofs, re-voting with fresh
unlinkable tags, batched proof verification, a private cancellation list for
in-person override, a verifiable mix-and-filter that keeps each credential's
latest ballot, and a threshold tally whose partial decryptions and result are
proven on-chain. It is written from scratch; it reuses no Tornado Cash or
Semaphore code.

> **Research prototype.** The trusted setup is single-contributor and the
> shuffle proof is a simple cut-and-choose argument. Do not use this code to
> run a real election.

## What is implemented

| Phase | What happens | Code |
|---|---|---|
| 0 Setup | GJKR distributed key generation for the election key `YE`, the credential key `YC` and the blinding secret `z` (a cheating dealer is disqualified); keys approved on-chain by `t` of `ℓ` trustees | `lib/dkg.js`, `Election.approveKeys` |
| 1 Registration | Voter makes `idc = H(sk)`, leaf `H(idc, w)` and an escrow `Enc_YC(nf·G)` with a proof; the EA appends 16 voter leaves and 16 escrow leaves per batch, each with an append proof checked on-chain; root frozen at registration close | `circuits/escrow.circom`, `circuits/register.circom`, `Election.registerBatch`, `Election.freeze` |
| 2 Cast / re-vote | Ballot proof: membership, tag `τ = H(sk, eid, epoch, k)`, encrypted nullifier, correct encryption of every field, and the ballot rules (score, approval, ranking, quadratic, weighted) | `circuits/vote.circom`, `Election.castVote` |
| 3 Batching | `castVoteBatch` checks up to 128 Groth16 proofs with one randomised batch verification (`n + 3` pairings instead of `4n`) | `scripts/gen-batch-verifier.js`, `Election.castVoteBatch` |
| 4 Cancellations | The EA posts a re-randomised escrow with a proof that it comes from *some* registered escrow, without revealing which | `circuits/cancel.circom`, `Election.submitCancellation` |
| 5 Mix and filter | `m` mixers shuffle all ballots with proofs; trustees blind the encrypted nullifiers to tags `z·nf·G`; cancelled credentials are dropped; threshold comparisons (conditional gates) keep the latest ballot per credential; a public auditor re-checks the transcript | `lib/shuffle.js`, `lib/cgate.js`, `lib/mixfilter.js`, `lib/audit.js` |
| 6 Tally | Aggregate posted with the transcript hash; each trustee's partial decryption and the final result are proven on-chain | `circuits/partialdec.circom`, `circuits/combine.circom`, `Election.submitPartial`, `Election.finalize` |

### Differences from the full design in the paper

- Relayers do not re-randomise ballots at posting (this needs a zkVM or recursive batch proof).
- Ballots are posted as calldata and events, not EIP-4844 blobs.
- There is no forced-inclusion queue; any account can submit ballots directly.
- Escrow proofs are checked by the EA and the public auditor, not on-chain (`EscrowVerifier.sol` is generated but not called by `Election.sol`).
- The filtered aggregate is posted by the EA and re-checked by the auditor, not proven by a zkVM tally proof.
- The DKG runs all trustees in one process; only the approval of its output is on-chain.
- A replacement credential after recovery is not implemented (cancellation is).
- The shuffle proof is cut-and-choose with soundness `2^-rounds` (16 rounds in the tests; use at least 80, or a Bayer–Groth mix-net, in practice).
- The Groth16 trusted setup has a single contributor (testing only).

## Requirements

Versions used for the paper's measurements:

| Tool | Version |
|---|---|
| Node.js | 24.3.0 |
| circom | 2.1.6 |
| snarkjs | 0.7.6 |
| circomlib / circomlibjs | 2.0.5 / 0.1.7 |
| Hardhat | 2.29.2 |
| solc | 0.8.24 (npm build, optimiser 200 runs, via-IR) |

Measurements were taken on an Apple MacBook Pro (M1, 8 GB RAM, macOS 27.2.1).

```bash
npm install
# install circom 2.1.6 from https://github.com/iden3/circom and put it on PATH
```

`hardhat.config.js` uses the npm build of solc 0.8.24, so no compiler download is needed.

## Build

### Powers of tau (local, testing only)

```bash
mkdir -p build/ptau
npx snarkjs powersoftau new bn128 17 build/ptau/q0.ptau
npx snarkjs powersoftau contribute build/ptau/q0.ptau build/ptau/q1.ptau -e="random text"
npx snarkjs powersoftau prepare phase2 build/ptau/q1.ptau build/ptau/pot17_final.ptau
```

A 2^16 file is enough for `C ≤ 5`; `C = 10` needs 2^17 (the combine circuit has 72,469 constraints).

### Circuits, keys and verifiers

```bash
scripts/setup.sh C T NTRUSTEES PTAU
# examples
scripts/setup.sh 5  3 5 build/ptau/pot17_final.ptau   # 5 candidates, 3-of-5 trustees
scripts/setup.sh 10 3 5 build/ptau/pot17_final.ptau   # 10 candidates
```

`setup.sh` compiles the circuits into `build/C<C>/` (and the C-independent ones
into `build/common/`), runs a local Groth16 setup only if a key does not exist
yet, exports the Solidity verifiers to `contracts/generated/`, generates
`VoteBatchVerifier.sol`, and writes `contracts/ElectionConfig.sol` and
`build/current.txt`. Every test reads `C` from `build/current.txt`, so the last
`setup.sh` call decides which configuration the tests use. Builds for different
`C` live side by side in `build/C<C>/`; switching back re-exports the same keys.

Fixed parameters: tree depth 20 (about one million voters), registration
batches of 16, ballot values up to 16 bits, `Kep < 2^8`.

## Tests

```bash
npx hardhat test test/election.test.js          # full election, Phase 5 version 1 (tags without mixing)
MIX=1 npx hardhat test test/election.test.js    # full election with the mix-and-filter (2 mixers, 16 rounds)
MIX=1 MIX_ROUNDS=80 npx hardhat test test/election.test.js
npx hardhat test test/batch.test.js             # batch sizes 1,4,8,16,32,64
BATCH_SIZES=1,16,64 npx hardhat test test/batch.test.js
npx hardhat test test/mix.test.js               # off-chain Phase 5 with tampering tests
npx hardhat test test/modes.test.js             # ballot rules with one circuit (C = 5 only)
```

`election.test.js` runs 20 voters and 3-of-5 trustees, and checks that these
are rejected: a non-EA registration, a ghost leaf, a wrong escrow leaf, an
altered ciphertext, a wrong epoch, a replayed tag, a ballot carried into a later
epoch, a ballot from a private forged tree, a forged cancellation entry, a wrong
partial decryption and a wrong result. It also checks that over-budget ballots
and `k ≥ Kep` cannot be proven. The two `ERROR: 4 Error in template Vote` lines
in the log are those refused ballots.

## Reproducing the paper's results

| Paper | Command | Output |
|---|---|---|
| Table 5, batched ballots | `scripts/setup.sh 5 …` then `npx hardhat test test/batch.test.js`; repeat with `10` | `results/batch_C5.json`, `results/batch_C10.json` |
| Table 5 and Table 9, per-operation gas and tally | `MIX=1 npx hardhat test test/election.test.js` at `C = 5` and `C = 10` | `results/e2e_C5.json`, `results/e2e_C10.json` |
| Table 6 and Table 7, per-candidate costs | `npx hardhat test test/election.test.js` at `C = 2, 5, 10` | `results/e2e_C<C>.json` |
| Constraint counts | `scripts/setup.sh …` | printed, and in `build/C<C>/*.compile.log` |
| Table 8, Phase 5 cost | `npx hardhat test test/mix.test.js` and the `MIX=1` election runs | console and `results/e2e_C<C>.json` |

Each election run overwrites `results/e2e_C<C>.json`; copy it aside to keep
both the version-1 and the `MIX=1` results.

## Layout

```
circuits/    lib.circom (shared), vote, escrow, register, cancel, partialdec, combine
contracts/   Election.sol, ElectionConfig.sol (generated), generated/ (verifiers)
lib/         crypto.js, merkle.js, dkg.js, protocol.js, prover.js, audit.js,
             hom.js, shuffle.js, cgate.js, mixfilter.js
scripts/     setup.sh, compile.sh, gen-batch-verifier.js, witness-check.js
test/        election.test.js, batch.test.js, mix.test.js, modes.test.js
results/     JSON results used in the paper (results/old/ holds superseded runs)
```

## Citation

If you use this code, please cite the paper (details to be added on publication).
