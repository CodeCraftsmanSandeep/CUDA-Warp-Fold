#!/usr/bin/env bash
# Old DotProduct batch commands, kept for reproducing the original CSV run.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

mkdir -p results/DotProduct

bash scripts/script_for_two.sh DotProduct/blockStride.out      results/DotProduct/blockStride.csv
bash scripts/script_for_two.sh DotProduct/CUBDotProduct.out     results/DotProduct/CUBDotProduct.csv
bash scripts/script_for_two.sh DotProduct/gridStride.out        results/DotProduct/gridStride.csv
bash scripts/script_for_two.sh DotProduct/thrustDotProduct.out  results/DotProduct/thrustDotProduct.csv
bash scripts/script_for_two.sh DotProduct/warpStride.out        results/DotProduct/warpStride.csv
