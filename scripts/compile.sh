#!/usr/bin/env bash
# Usage: scripts/compile.sh C T   (C = ballot fields, T = trustee threshold)
set -euo pipefail
C=${1:-5}; T=${2:-3}
ROOT=$(cd "$(dirname "$0")/.." && pwd)
OUT=$ROOT/build/C$C
mkdir -p "$OUT/main"
cat > "$OUT/main/vote.circom" <<C1
pragma circom 2.1.6;
include "$ROOT/circuits/vote.circom";
component main {public [paramsHash, root, tau, epoch, enf, ballot]} = Vote(20, $C, 16, 40, 8);
C1
cat > "$OUT/main/partialdec.circom" <<C2
pragma circom 2.1.6;
include "$ROOT/circuits/partialdec.circom";
component main {public [hk, alpha, D]} = PartialDec($C);
C2
cat > "$OUT/main/combine.circom" <<C3
pragma circom 2.1.6;
include "$ROOT/circuits/combine.circom";
component main {public [beta, D, lambda, M]} = Combine($C, $T, 32);
C3
for c in vote partialdec combine; do
  circom "$OUT/main/$c.circom" --r1cs --wasm -o "$OUT" -l "$ROOT" > "$OUT/$c.compile.log" 2>&1 || { cat "$OUT/$c.compile.log"; exit 1; }
  grep -E "non-linear constraints|linear constraints|public inputs" "$OUT/$c.compile.log" | sed "s/^/$c: /"
done
