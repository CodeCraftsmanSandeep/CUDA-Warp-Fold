#!/usr/bin/env bash
# Run one two-vector binary over input/pairs/int1_*.txt and input/pairs/int2_*.txt.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

if [[ $# -lt 2 ]]; then
  echo "Usage: $0 <executable> <result-file>"
  exit 1
fi

EXECUTABLE="$1"
OUTPUT_FILE="$2"
INPUT_DIR="input/pairs"
TEMP_RESULTS=$(mktemp)

for f1 in "$INPUT_DIR"/int1_*.txt; do
  base="${f1##*/int1_}"
  f2="$INPUT_DIR/int2_${base}"

  if [[ ! -f "$f2" ]]; then
    echo "Warning: missing $f2 for $f1, skipping"
    continue
  fi

  echo "Processing pair: $(basename "$f1") & $(basename "$f2")"
  result_line=$("$EXECUTABLE" "$f1" "$f2" | sed -n '2p')
  echo "$result_line" >> "$TEMP_RESULTS"
done

sorted_results=$(sort -t, -k1,1n "$TEMP_RESULTS")

printf "N,Result,Mean-time(ms),Median-time(ms),Standard-deviation(ms)\n" > "$OUTPUT_FILE"
echo "$sorted_results" >> "$OUTPUT_FILE"

rm "$TEMP_RESULTS"

echo "Sorted results saved to $OUTPUT_FILE"
