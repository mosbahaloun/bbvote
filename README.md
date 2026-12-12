# bbvote — core protocol, batch size 1

A from-scratch implementation of the redesigned blockchain voting protocol
(core phases, one ballot per transaction). It does not reuse Tornado Cash or
Semaphore code: the credential, nullifier, ballot and tally logic are written
for this protocol.

| Phase | What happens | Enforced by |
|---|---|---|
| 0 Setup | GJKR distributed key generation for the election key `YE`, the credential key `YC` and the blinding secret `Z`; keys approved on-chain by `t` of `ℓ` trustees | `lib/dkg.js`, `Election.approveKeys` |
| 1 Registration | EA checks identity off-chain; voter makes `idc = H(sk)`, leaf `H(idc, w)` and an escrow `Enc_YC(nf·G)` with a proof; EA appends batches of 16 leaves with an append proof | `escrow.circom`, `register.circom`, `Election.registerBatch` |
| Freeze | Eligibility root frozen at registration close | `Election.freeze` |
| 2 Cast / re-vote | Voter proves membership, a fresh tag `τ = H(sk, eid, epoch, k)`, an encrypted nullifier, correct ballot encryption and the ballot rules; anyone may relay | `vote.circom`, `Election.castVote` |
| 5 Filter (v1) | Trustees blind and decrypt each encrypted nullifier to a tag `z·nf·G` with DLEQ proofs; the latest ballot per tag is kept | `lib/protocol.js`, `lib/audit.js` |
| 6 Tally | Aggregate posted; each trustee's partial decryption proven on-chain; anyone proves the final result | `partialdec.circom`, `combine.circom`, `Election.submitPartial`, `Election.finalize` |

## Issues from the original implementation, and how they are handled

| Issue in the Tornado-based code | Here |
|---|---|
| Votes were public (`recipient` = candidate address, `voteCount++`) | Ballots are ElGamal ciphertexts on Baby Jubjub; only the final sum is decrypted |
| No ballot encryption, range or sum proof in any circuit | `vote.circom` proves encryption of every field and the choice-space rules |
| Ballot not bound to the proof | All ciphertexts are public inputs of the ballot proof; altering one is rejected (tested) |
| `voteCommitment` accepted any root without a proof | Only the EA appends, and every append carries a proof against the stored root (tested: forged leaf rejected) |
| "On-chain aggregation" was an owner storage write | Aggregation is derived from the published ballots and re-checked by the auditor; decryption is proven on-chain |
| Voters paid a deposit; ETH sent to candidates | No payments; any relayer can submit a ballot |
| Public nullifier blocked re-voting | Nullifier is only sent encrypted; fresh tags per ballot; latest ballot per credential counts |
| Recovery token escrowed the voter's secrets | Only `nf·G` is escrowed, under a separate key, with a proof |
| Feldman DKG, all trustees must sign | GJKR DKG (cheating dealer disqualified, tested); `t`-of-`ℓ` approval on-chain |
| SGX as a security assumption | Not used |
| Tree depth 10 (1,024 voters) | Depth 20 (about one million voters) |

## Tests

`npx hardhat test` runs a full election (20 voters, 3-of-5 trustees) and checks
that every attack below is rejected. All 11 tests pass for C=5 (and the
election test for C=2).

| Test | What it shows |
|---|---|
| Key approval | Keys become final only after `t` trustees approve the same DKG output; on-chain `paramsHash` equals the voters' |
| DKG | A trustee dealing an inconsistent share is disqualified (GJKR) |
| Registration | A non-EA account cannot register; the EA cannot post a leaf it did not prove (ghost credential) |
| Freeze | Registration closes at the deadline; voting uses the frozen root only |
| Voting | Any account can relay; a voter re-votes in the same epoch (`k = 1`) and in a later epoch |
| Attacks on ballots | Altered ciphertext, wrong epoch, replayed tag, a ballot carried over to a later epoch, and a ballot from a private forged tree are all rejected |
| Ballot rules | A ballot over the budget, and `k >= Kep`, cannot be proven |
| Ballot types | The same circuit and keys accept a valid ranking, approval, quadratic and weighted ballot and reject invalid ones |
| Tally | Blinded tags and the latest-ballot filter; the public auditor re-checks registration escrows, every DLEQ proof, the filter and the aggregate; a wrong partial decryption and a wrong result are rejected; the final result equals the expected one |

The test log prints two `ERROR: 4 Error in template Vote` lines: these are the
intentionally invalid ballots being refused by the circuit.

## Headline numbers (C = 5, 2-core VM)

* Ballot proof: 59,468 constraints, about 5.0 s to prove in Node; 29.6 MB proving key.
* `castVote`: 472,384 gas (379,342 with C = 2).
* Registration: 33,550 gas per voter (16-leaf proven batches).
* Partial decryption and result are proven on-chain (650K and 796K gas, once per election).

Full tables: `results/RESULTS.md`.

## Phase 5 version 2: mixing (deniable re-voting)

`lib/mixfilter.js` replaces the version-1 filter. After voting closes:

1. Each posted ballot becomes a tuple `(Enc(nf·G), Enc(index bits), ballot)`.
2. `m` mixers each re-randomise and permute all tuples, and separately the
   cancellation list, with a proof (`lib/shuffle.js`, cut-and-choose with
   `rounds` rounds, soundness `2^-rounds`).
3. Trustees blind every encrypted nullifier with `z` and decrypt the tag `z·nf·G`
   (DLEQ proofs).
4. Tuples whose tag is in the cancellation list (re-randomised escrows of
   in-person or recovered voters) are dropped.
5. In each group of equal tags, threshold comparisons on the encrypted indices
   keep the latest ballot (`lib/cgate.js`, conditional gates); only "newer or
   not" is revealed inside a group.
6. `auditPhase5` re-checks every shuffle, tag, cancellation and comparison.

If one mixer is honest, nobody can link a counted ballot to a posted one, so a
coercer cannot tell whether the voter re-voted or voted in person.

Run it:

```bash
npx hardhat test test/mix.test.js     # off-chain test with re-votes, an in-person override and tampering
MIX=1 npx hardhat test                # full on-chain election using the mixing filter
MIX=1 MIX_ROUNDS=40 npx hardhat test  # more shuffle-proof rounds (slower)
```

The cut-and-choose shuffle proof is simple but its cost grows with `rounds`;
use at least 80 rounds for real security, or replace it with a Bayer-Groth
mix-net (e.g. Verificatum) for large elections.

## Cancellation list (in-person override and recovery)

* Registration now also builds an **escrow tree**: the EA appends `H(escrow)`
  at the same positions as the voter leaves, with the same append proof
  (`registerBatch` checks both).
* For each voter who votes in person (or recovers a credential) the EA calls
  `submitCancellation` with a re-randomised escrow and a proof
  (`circuits/cancel.circom`) that it comes from *some* leaf of the frozen
  escrow tree, without revealing which. A forged entry is rejected (tested).
* Phase 5 (both filter versions) reads the entries from chain events and drops
  every ballot of those credentials.

## Batch submission

`castVoteBatch` accepts up to 128 ballots in one transaction. The generated
`VoteBatchVerifier.sol` checks all Groth16 proofs together with random weights
(small-exponent batch verification): the public-input multi-scalar
multiplication is done once per batch and the pairing check has `n + 3` pairs
instead of `4n`. One invalid proof rejects the whole batch (tested).

```bash
npx hardhat test test/batch.test.js                      # sizes 1,4,8,16,32,64
BATCH_SIZES=1,16,64 npx hardhat test test/batch.test.js
```

Results go to `results/batch_C<C>.json`.

## What is not in this version

* **Re-randomisation at posting.** With batch verification the voter's
  ciphertexts are still posted as cast, so a voter can show how a posted ballot
  was formed (not whether it counted: the mix hides that). Re-randomising before
  posting needs a proof that verifies the voter proofs inside it (zkVM or
  recursion).
* **New credentials after recovery.** Cancelling a lost or stolen credential
  works; issuing a replacement (a recovery tree) is not implemented yet.
* **Trusted setup.** `scripts/setup.sh` makes single-contributor Groth16 keys;
  a real election needs a multi-party ceremony.

## Running

```bash
npm install
# build circom 2.2.x from https://github.com/iden3/circom and put it on PATH
scripts/setup.sh 5 3 5 build/ptau/pot16_final.ptau   # C=5 candidates, 3-of-5 trustees
npx hardhat test                                      # end-to-end + attack tests
node scripts/witness-check.js                         # witness sanity check for all circuits
```

To make a local powers-of-tau file (testing only):

```bash
npx snarkjs powersoftau new bn128 16 pot_0.ptau
npx snarkjs powersoftau contribute pot_0.ptau pot_1.ptau -e="random text"
npx snarkjs powersoftau prepare phase2 pot_1.ptau build/ptau/pot16_final.ptau
```

`hardhat.config.js` uses the npm build of solc 0.8.24, so no compiler download is needed.

## Layout

```
circuits/    lib.circom (shared), vote, escrow, register, cancel, partialdec, combine
contracts/   Election.sol, ElectionConfig.sol (generated), generated/ verifiers
lib/         crypto.js, merkle.js, dkg.js, protocol.js, prover.js, audit.js,
             hom.js, shuffle.js, cgate.js, mixfilter.js (Phase 5 v2)
scripts/     compile.sh, setup.sh, gen-batch-verifier.js, witness-check.js
test/        election.test.js, modes.test.js, mix.test.js, batch.test.js
results/     gas, timing and constraint results
```
