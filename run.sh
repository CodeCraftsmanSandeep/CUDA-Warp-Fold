#!/usr/bin/env bash
# One entry point for building and running CudaWrapfold.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"

usage() {
  cat <<'EOF'
Usage:
  ./run.sh demo                         Build and run a small addition demo
  ./run.sh build [target]               Build all kernels, or one make target
  ./run.sh generate <n>                 Write input/int_<n>.txt
  ./run.sh generate-pair <n>            Write inputs/int1_<n>.txt and int2_<n>.txt
  ./run.sh addition <input-file>        Run grid, block, and warp addition kernels
  ./run.sh pair <module> <file1> <file2>
                                        Run DotProduct, L1Norm, L2Norm, or LInfNorm

Examples:
  ./run.sh demo
  ./run.sh generate 10000000
  ./run.sh addition input/int_10000000.txt
  ./run.sh generate-pair 10000000
  ./run.sh pair DotProduct inputs/int1_10000000.txt inputs/int2_10000000.txt
EOF
}

need_nvcc() {
  if ! command -v nvcc >/dev/null 2>&1; then
    echo "nvcc not found. Install the CUDA toolkit and put nvcc on PATH." >&2
    exit 1
  fi
}

need_cccl() {
  if [[ ! -f include/cccl/cub/cub/cub.cuh ]]; then
    echo "CCCL headers not found. Run: git submodule update --init --recursive" >&2
    exit 1
  fi
}

need_gpu() {
  need_nvcc
  need_cccl
  if ! command -v nvidia-smi >/dev/null 2>&1; then
    echo "nvidia-smi not found. These kernels need an NVIDIA GPU." >&2
    exit 1
  fi
}

cmd="${1:-}"
shift || true

case "$cmd" in
  ""|-h|--help|help)
    usage
    ;;

  build)
    need_nvcc
    git submodule update --init --recursive
    need_cccl
    if [[ $# -eq 0 ]]; then
      make all
    else
      make "$@"
    fi
    ;;

  generate)
    n="${1:-}"
    if [[ -z "$n" ]]; then
      echo "Usage: ./run.sh generate <n>" >&2
      exit 1
    fi
    make generator
    mkdir -p input
    ./input_generator "$n" input
    ;;

  generate-pair)
    n="${1:-}"
    if [[ -z "$n" ]]; then
      echo "Usage: ./run.sh generate-pair <n>" >&2
      exit 1
    fi
    make generator
    mkdir -p inputs
    ./input_generator "$n" inputs
    mv "inputs/int_${n}.txt" "inputs/int1_${n}.txt"
    ./input_generator "$n" inputs
    mv "inputs/int_${n}.txt" "inputs/int2_${n}.txt"
    echo "Wrote inputs/int1_${n}.txt and inputs/int2_${n}.txt"
    ;;

  addition)
    need_gpu
    input_file="${1:-}"
    if [[ -z "$input_file" || ! -f "$input_file" ]]; then
      echo "Usage: ./run.sh addition <input-file>" >&2
      exit 1
    fi
    make Addition
    echo
    echo "== grid-stride =="
    ./Reduction/Addition/gridStride.out "$input_file"
    echo "== block-stride =="
    ./Reduction/Addition/blockStride.out "$input_file"
    echo "== warp-stride =="
    ./Reduction/Addition/warpStride.out "$input_file"
    ;;

  pair)
    need_gpu
    module="${1:-}"
    file1="${2:-}"
    file2="${3:-}"
    case "$module" in
      DotProduct|L1Norm|L2Norm|LInfNorm) ;;
      *)
        echo "Usage: ./run.sh pair <DotProduct|L1Norm|L2Norm|LInfNorm> <file1> <file2>" >&2
        exit 1
        ;;
    esac
    if [[ ! -f "$file1" || ! -f "$file2" ]]; then
      echo "Both input files must exist." >&2
      exit 1
    fi
    make "$module"
    echo
    echo "== $module grid-stride =="
    "./$module/gridStride.out" "$file1" "$file2"
    echo "== $module block-stride =="
    "./$module/blockStride.out" "$file1" "$file2"
    echo "== $module warp-stride =="
    "./$module/warpStride.out" "$file1" "$file2"
    ;;

  demo)
    need_gpu
    git submodule update --init --recursive
    need_cccl
    make Addition generator
    mkdir -p input
    ./input_generator 1000000 input
    echo
    echo "Running addition kernels on 1,000,000 integers."
    echo "CSV columns: file, N, result, runs, mean ms, median ms, stddev ms"
    echo
    echo "== grid-stride =="
    ./Reduction/Addition/gridStride.out input/int_1000000.txt
    echo "== block-stride =="
    ./Reduction/Addition/blockStride.out input/int_1000000.txt
    echo "== warp-stride =="
    ./Reduction/Addition/warpStride.out input/int_1000000.txt
    echo
    echo "Demo finished. Published benchmark CSVs are in results/."
    ;;

  *)
    echo "Unknown command: $cmd" >&2
    usage
    exit 1
    ;;
esac
