#!/usr/bin/env bash
# Run one reduction binary over input/int_*.txt and write a CSV.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

if [[ $# -lt 2 ]]; then
    echo "Usage: $0 <executable> <result-file>"
    exit 1
fi

EXECUTABLE="$1"
OUTPUT_FILE="$2"
INPUT_DIR="input"

echo "File-name,N,Sum,Num-of-runs,Mean-time(ms),Median-time(ms),Standard-deviation(ms)" > "$OUTPUT_FILE"

INPUT_FILES=$(ls "$INPUT_DIR"/int_*.txt 2>/dev/null | sed -E 's/.*int_([0-9]+)\.txt/\1 \0/' | sort -n | cut -d' ' -f2)

for INPUT_FILE in $INPUT_FILES; do
    echo "Processing: $INPUT_FILE"
    OUTPUT=$("$EXECUTABLE" "$INPUT_FILE")
    RESULT=$(echo "$OUTPUT" | sed -n '2p')
    echo "$RESULT" >> "$OUTPUT_FILE"
done

echo "Results have been saved to $OUTPUT_FILE"
