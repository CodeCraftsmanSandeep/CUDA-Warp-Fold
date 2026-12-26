#!/usr/bin/env bash
# Old dot-product batch commands, kept for reproducing the original CSV run.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

mkdir -p results/dot_product

bash scripts/run_pair.sh build/dot_product/block_stride results/dot_product/block_stride.csv
bash scripts/run_pair.sh build/dot_product/cub          results/dot_product/cub.csv
bash scripts/run_pair.sh build/dot_product/grid_stride  results/dot_product/grid_stride.csv
bash scripts/run_pair.sh build/dot_product/thrust       results/dot_product/thrust.csv
bash scripts/run_pair.sh build/dot_product/warp_stride  results/dot_product/warp_stride.csv
