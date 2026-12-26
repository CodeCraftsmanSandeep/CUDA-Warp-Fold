# CudaWrapfold

CUDA kernels for reduction, dot product, and vector norms. Each kernel reads global memory with a **grid-stride**, **block-stride**, or **warp-stride** loop, then finishes with a tree reduction.

On an NVIDIA GPU with compute capability 7.5, warp-stride addition over 2.11 billion integers is about **56% faster than grid-stride** and about **19% faster than Thrust**. CUB is in the same range as warp-stride on that input.

[MIT License](LICENSE) · Talk: [Enhancing GPU Performance through Optimized Loop Patterns](https://parallel.computer/presentations/ICPP26/Sandeep.pdf) · BID workshop, ICPP 2026

## What you can run

| Folder | Problem | Input |
|---|---|---|
| `src/reduction/addition` | Sum of one array | one vector file |
| `src/reduction/min` | Minimum of one array | one vector file |
| `src/reduction/gcd` | GCD of one array | one vector file |
| `src/reduction/bitwise_xor` | XOR of one array | one vector file |
| `src/dot_product` | Dot product of two vectors | two vector files |
| `src/l1_norm`, `src/l2_norm`, `src/linf_norm` | Vector norms | two vector files |
| `src/frobenius_norm` | Matrix Frobenius norm | one matrix file |

Every GPU program prints a CSV line with the result and the mean, median, and standard deviation over 11 timed runs. The first run is checked against a CPU result.

## Quick start

You need an NVIDIA GPU, the CUDA toolkit (`nvcc`), and a C++17 compiler.

```bash
git clone --recurse-submodules https://github.com/CodeCraftsmanSandeep/CudaWrapfold.git
cd CudaWrapfold
./run.sh demo
```

`./run.sh demo` builds the addition kernels, writes a 1,000,000-element input file, and runs grid-stride, block-stride, and warp-stride.

If your GPU is not `sm_75`:

```bash
make ARCH=sm_80 addition
```

Replace `sm_80` with your compute capability.

## Build and run by hand

```bash
git submodule update --init --recursive
make addition
make generator
./run.sh generate 10000000
./build/reduction/addition/warp_stride input/int_10000000.txt
```

Two-vector kernels take two files of the same length:

```bash
make dot_product
./run.sh generate-pair 10000000
./build/dot_product/warp_stride input/pairs/int1_10000000.txt input/pairs/int2_10000000.txt
```

Useful commands:

```bash
make help
./run.sh --help
make check
make clean
```

## Input format

A vector file starts with `N`, then `N` integers:

```text
8
1
2
3
4
5
6
7
8
```

A sample file is in [`samples/vector_8.txt`](samples/vector_8.txt). Generate larger files with `./run.sh generate <n>`.

A Frobenius-norm file starts with `2 rows cols`, then the matrix values. See [`samples/matrix_2x3.txt`](samples/matrix_2x3.txt).

## How the three loops read memory

For an array `A[0..N)`:

- **Grid-stride.** Thread `t` reads `A[t]`, `A[t + gridSize]`, `A[t + 2*gridSize]`, …
- **Block-stride.** Threads in a block walk a contiguous chunk with stride `blockDim`.
- **Warp-stride.** Threads in a warp walk a contiguous chunk with stride 32.

Warp-stride keeps neighboring threads on neighboring addresses, which is the access pattern global memory likes. The kernels then reduce with warp shuffles and a small shared-memory tree.

Start with these files:

1. [`src/reduction/addition/grid_stride.cu`](src/reduction/addition/grid_stride.cu)
2. [`src/reduction/addition/block_stride.cu`](src/reduction/addition/block_stride.cu)
3. [`src/reduction/addition/warp_stride.cu`](src/reduction/addition/warp_stride.cu)
4. [`src/reduction/addition/src.cu`](src/reduction/addition/src.cu) for host setup, timing, and the CPU check

## Published results

CSV files from the original GPU runs are in [`results/`](results/). Times are milliseconds.

Addition, `N = 2,110,000,000`:

| Kernel | Mean time (ms) | Speedup vs grid-stride |
|---|---:|---:|
| Grid-stride | 22.59 | 1.00x |
| Block-stride | 19.66 | 1.15x |
| Warp-stride | 14.46 | 1.56x |
| Thrust | 17.20 | 1.31x |
| CUB | 14.39 | 1.57x |

Dot product, `N = 1,250,000,000`: warp-stride is about **1.41x** grid-stride.  
L1 norm, `N = 1,000,000,000`: warp-stride is about **1.37x** grid-stride.  
See [`results/README.md`](results/README.md) for the CSV layout.

Small arrays can favor grid-stride. The warp-stride and block-stride gains show up once each thread has enough work.

## Repository layout

```text
CudaWrapfold/
├── src/                 Kernel sources, one folder per problem
│   ├── reduction/       addition, min, gcd, bitwise_xor
│   ├── dot_product/
│   ├── l1_norm/ l2_norm/ linf_norm/
│   └── frobenius_norm/
├── include/             Shared CUDA helpers and CCCL submodule
├── tools/               Input generator
├── results/             Published benchmark CSVs
├── samples/             Tiny inputs that show the file format
├── scripts/             Batch experiment scripts and repo checks
├── Makefile             Build every kernel into build/
├── run.sh               Demo, input generation, and one-shot runs
└── build/               Compiled binaries (created by make)
```

`scripts/` still contains the original batch runners. New users should start with `./run.sh`.

## Requirements

- NVIDIA GPU
- CUDA toolkit with `nvcc`
- C++17 host compiler
- Git submodules (`include/cccl`)

The published numbers were measured on compute capability 7.5. Other GPUs will compile with `ARCH=sm_XX`, and the ranking of kernels can change.

## License

MIT. See [LICENSE](LICENSE).
