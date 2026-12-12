# Results (core protocol, batch size 1)

Measured on a 2-core cloud VM (Node 22, snarkjs 0.7, Hardhat network, solc 0.8.24 with optimizer and via-IR). Local single-contributor trusted setup (testing only).

## Circuit size (constraints = non-linear + linear)

| Circuit | C=2 | C=5 | C=10 | C=20 |
|---|---|---|---|---|
| Ballot proof (voter) | 39,527 | 59,468 | 92,783 | 159,713 |
| Partial decryption (trustee) | 8,727 | 15,636 | 27,151 | 50,181 |
| Combine, 3-of-5 (anyone) | 15,270 | 37,032 | 73,302 | 145,842 |
| Registration append, 16 leaves (EA) | 26,480 | | | |
| Escrow proof (voter) | 14,285 | | | |

The ballot proof grows by about 6,400 constraints per candidate. C=5 fits a 2^16 powers of tau; C=10 and C=20 need 2^17 and 2^18.

## Gas

| Operation | C=2 | C=5 |
|---|---|---|
| deploy Election | 3,156,766 | 3,149,437 |
| approveKeys | 323,475 | 323,399 |
| registerBatch (16 leaves) | 536,875 | 536,814 |
| castVote | 379,342 | 472,384 |
| postAggregate | 278,328 | 553,643 |
| submitPartial | 416,622 | 649,966 |
| finalize | 492,639 | 796,311 |

Per registered voter: 33,550 gas (one 16-leaf batch, including escrows and their proofs as calldata).

## Proving and processing time (C=5, ms)

| Step | Mean (ms) | Runs |
|---|---|---|
| DKG x3 (5 trustees, JS) | 4,784 | 1 |
| escrow proof (voter) | 1,453 | 20 |
| register append proof (EA, 16 leaves) | 2,468 | 2 |
| vote proof (voter, C=5) | 4,955 | 9 |
| tagging + filter (10 ballots, JS) | 4,608 | 1 |
| partial decryption proof (trustee, C=5) | 1,654 | 3 |
| combine proof (anyone, C=5, T=3) | 4,483 | 1 |

## Compared with the Tornado-based code (paper, batch 1x)

| | Tornado-based code | This build (C=5) |
|---|---|---|
| Vote transaction | 294,071 gas, vote public | 472,384 gas, vote encrypted and proven valid |
| Registration per voter | 98,602 gas, roots unverified | 33,550 gas, append proven |
| Voter circuit | membership + nullifier only | membership, tag, encrypted nullifier, ballot encryption, ballot rules |
| Voter proving key | 4.7 MB (1x) | 29.6 MB |
| Tally | owner writes two numbers | partial decryptions and result proven on-chain |
