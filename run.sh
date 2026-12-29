#!/usr/bin/env bash
# One entry point for building and running CUDA-Warp-Fold.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"

usage() {
  cat <<'EOF'
Usage:
  ./run.sh demo                         Build and run a small addition demo
  ./run.sh build [target]               Build all kernels, or one make target
  ./run.sh generate <n>                 Write input/int_<n>.txt
  ./run.sh generate-pair <n>            Write input/pairs/int1_<n>.txt and int2_<n>.txt
  ./run.sh addition <input-file>        Run grid, block, and warp addition kernels
  ./run.sh pair <module> <file1> <file2>
                                        Run dot_product, l1_norm, l2_norm, or linf_norm

Examples:
  ./run.sh demo
  ./run.sh generate 10000000
  ./run.sh addition input/int_10000000.txt
  ./run.sh generate-pair 10000000
  ./run.sh pair dot_product input/pairs/int1_10000000.txt input/pairs/int2_10000000.txt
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
    ./build/input_generator "$n" input
    ;;

  generate-pair)
    n="${1:-}"
    if [[ -z "$n" ]]; then
      echo "Usage: ./run.sh generate-pair <n>" >&2
      exit 1
    fi
    make generator
    mkdir -p input/pairs
    ./build/input_generator "$n" input/pairs
    mv "input/pairs/int_${n}.txt" "input/pairs/int1_${n}.txt"
    ./build/input_generator "$n" input/pairs
    mv "input/pairs/int_${n}.txt" "input/pairs/int2_${n}.txt"
    echo "Wrote input/pairs/int1_${n}.txt and input/pairs/int2_${n}.txt"
    ;;

  addition)
    need_gpu
    input_file="${1:-}"
    if [[ -z "$input_file" || ! -f "$input_file" ]]; then
      echo "Usage: ./run.sh addition <input-file>" >&2
      exit 1
    fi
    make addition
    echo
    echo "== grid-stride =="
    ./build/reduction/addition/grid_stride "$input_file"
    echo "== block-stride =="
    ./build/reduction/addition/block_stride "$input_file"
    echo "== warp-stride =="
    ./build/reduction/addition/warp_stride "$input_file"
    ;;

  pair)
    need_gpu
    module="${1:-}"
    file1="${2:-}"
    file2="${3:-}"
    case "$module" in
      dot_product|l1_norm|l2_norm|linf_norm) ;;
      *)
        echo "Usage: ./run.sh pair <dot_product|l1_norm|l2_norm|linf_norm> <file1> <file2>" >&2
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
    "./build/$module/grid_stride" "$file1" "$file2"
    echo "== $module block-stride =="
    "./build/$module/block_stride" "$file1" "$file2"
    echo "== $module warp-stride =="
    "./build/$module/warp_stride" "$file1" "$file2"
    ;;

  demo)
    need_gpu
    git submodule update --init --recursive
    need_cccl
    make addition generator
    mkdir -p input
    ./build/input_generator 1000000 input
    echo
    echo "Running addition kernels on 1,000,000 integers."
    echo "CSV columns: file, N, result, runs, mean ms, median ms, stddev ms"
    echo
    echo "== grid-stride =="
    ./build/reduction/addition/grid_stride input/int_1000000.txt
    echo "== block-stride =="
    ./build/reduction/addition/block_stride input/int_1000000.txt
    echo "== warp-stride =="
    ./build/reduction/addition/warp_stride input/int_1000000.txt
    echo
    echo "Demo finished. Published benchmark CSVs are in results/."
    ;;

  *)
    echo "Unknown command: $cmd" >&2
    usage
    exit 1
    ;;
esac
