#!/usr/bin/env bash
# Static checks that do not need a GPU.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

fail=0
need() {
  if [[ ! -e "$1" ]]; then
    echo "MISSING  $1"
    fail=1
  fi
}

echo "Checking required files..."
need README.md
need LICENSE
need Makefile
need run.sh
need tools/input_generator.cpp
need include/project_defs.cuh
need samples/vector_8.txt
need samples/matrix_2x3.txt
need src/reduction/addition/warp_stride.cu
need src/reduction/addition/src.cu
need src/dot_product/warp_stride.cu
need results/reduction/addition/warp_stride.csv
need results/reduction/addition/thrust.csv
need results/reduction/addition/cub.csv
need docs/bid_workshop_2026_paper.pdf
need docs/bid_workshop_2026_slides.pdf
need docs/youtube_video_thumb.jpg

echo "Checking CCCL submodule..."
if [[ ! -f include/cccl/cub/cub/cub.cuh ]]; then
  echo "MISSING  include/cccl (run: git submodule update --init --recursive)"
  fail=1
fi
if grep -q 'path = cccl$' .gitmodules; then
  echo "STALE    .gitmodules still declares a root cccl submodule"
  fail=1
fi

echo "Checking scripts..."
bash -n run.sh
for script in scripts/*.sh; do
  bash -n "$script"
done
if [[ ! -x run.sh ]]; then
  echo "NOT EXECUTABLE  run.sh"
  fail=1
fi

echo "Checking Makefile sources..."
missing_src=$(make -n all 2>/dev/null | python3 -c '
import sys, pathlib, re
text = sys.stdin.read()
missing = []
for tok in re.findall(r"[\w./-]+\.(?:cuh|cpp|cu)\b", text):
    if not pathlib.Path(tok).exists():
        missing.append(tok)
print("\n".join(missing))
')
if [[ -n "$missing_src" ]]; then
  echo "$missing_src" | sed 's/^/MISSING  /'
  fail=1
fi

echo "Checking CSV headers..."
python3 - <<'PY'
import csv, pathlib, sys
bad = 0
for path in pathlib.Path("results").rglob("*.csv"):
    rows = list(csv.reader(path.open()))
    if not rows:
        print(f"EMPTY    {path}")
        bad = 1
        continue
    header, data = rows[0], rows[1:]
    for i, row in enumerate(data, start=2):
        if len(row) != len(header):
            print(f"BAD CSV  {path}:{i} has {len(row)} columns, header has {len(header)}")
            bad = 1
            break
sys.exit(bad)
PY
csv_status=$?
if [[ $csv_status -ne 0 ]]; then
  fail=1
fi

echo "Checking README links..."
python3 - <<'PY'
import pathlib, re, sys
text = pathlib.Path("README.md").read_text()
bad = 0
for link in re.findall(r"\]\(([^)]+)\)", text):
    if link.startswith(("http://", "https://", "#")):
        continue
    if not pathlib.Path(link).exists():
        print(f"BROKEN   README link {link}")
        bad = 1
sys.exit(bad)
PY
link_status=$?
if [[ $link_status -ne 0 ]]; then
  fail=1
fi

if [[ $fail -ne 0 ]]; then
  echo "Check failed."
  exit 1
fi

echo "Check passed."
