#!/usr/bin/env bash
# Run Thrust and CUB addition baselines over every input/*.txt file.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

INPUT_DIR="${1:-input}"
RESULTS_DIR="${2:-results/Addition}"

mkdir -p "$RESULTS_DIR"

THRUST_RES="$RESULTS_DIR/thrustAddition.csv"
CUB_RES="$RESULTS_DIR/CUBAddition.csv"

echo "File-name,N,Result,Num-of-runs,Mean-time(ms),Median-time(ms),Standard-deviation(ms)" > "$THRUST_RES"
echo "File-name,N,Result,Num-of-runs,Mean-time(ms),Median-time(ms),Standard-deviation(ms)" > "$CUB_RES"

for input_file in "$INPUT_DIR"/*.txt; do
    echo "Processing $input_file"
    ./Reduction/Addition/thrustAddition.out "$input_file" | tail -n 1 >> "$THRUST_RES"
    ./Reduction/Addition/CUBAddition.out "$input_file" | tail -n 1 >> "$CUB_RES"
done

for file in "$THRUST_RES" "$CUB_RES"; do
    header=$(head -n1 "$file")
    (echo "$header" && tail -n +2 "$file" | sort -t',' -k2,2n) > "$file.tmp" && mv "$file.tmp" "$file"
done

echo "Thrust and CUB results written to $RESULTS_DIR/"
