<div align="center">

# Cuda-Warp-Fold

**Warp-stride CUDA reductions that stay close to CUB, and beat Thrust on large arrays.**

Grid-stride, block-stride, and warp-stride kernels for sum, min, GCD, XOR, dot product, and norms.

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![CUDA](https://img.shields.io/badge/CUDA-sm__75-76B900?logo=nvidia&logoColor=white)](https://developer.nvidia.com/cuda-toolkit)
[![Language](https://img.shields.io/badge/language-CUDA%20%2F%20C%2B%2B17-00599C)](src/)
[![Release](https://img.shields.io/badge/release-v1.1.0-blue)](https://github.com/CodeCraftsmanSandeep/Cuda-Warp-Fold/releases/tag/v1.1.0)
[![BID Workshop 2026](https://img.shields.io/badge/BID%20Workshop-2026-orange)](https://parallel.computer/)
[![Paper](https://img.shields.io/badge/paper-PDF-blue)](docs/bid_workshop_2026_paper.pdf)
[![Slides](https://img.shields.io/badge/slides-PDF-blue)](docs/bid_workshop_2026_slides.pdf)
[![YouTube](https://img.shields.io/badge/YouTube-watch%20from%20the%20start-red?logo=youtube&logoColor=white)](https://www.youtube.com/watch?v=yqO2rcHplB8&t=0s)

</div>

On compute capability 7.5, warp-stride addition of **2.11 billion integers** finishes in **14.46 ms**. That is **1.56x** grid-stride and **1.19x** Thrust. CUB lands at **14.39 ms** on the same input.

<div align="center">

| 2.11B ints | Warp vs grid | Warp vs Thrust | Pair kernels at 1.25B |
|:---:|:---:|:---:|:---:|
| **14.46 ms** | **1.56x** | **1.19x** | **~1.40x** vs grid |

</div>

<div align="center">

[![Watch the video on YouTube from the start](docs/youtube_video_thumb.jpg)](https://www.youtube.com/watch?v=yqO2rcHplB8&t=0s)

**Click the video to watch on YouTube from the start** · 1:21:51 · loop patterns at [58:46](https://www.youtube.com/watch?v=yqO2rcHplB8&t=3526s)

</div>

---

## Why the loop pattern matters

A reduction is mostly memory traffic. The arithmetic is cheap. The question is whether neighboring threads read neighboring addresses.

```text
Grid-stride     thread t  ->  A[t], A[t+grid], A[t+2*grid], ...
Block-stride    a block walks one contiguous chunk, stride = blockDim
Warp-stride     a warp walks one contiguous chunk, stride = 32
```

Warp-stride keeps a warp on 32 consecutive `int`s. That is the access pattern global memory is built for. After the load loop, each kernel finishes with warp shuffles and a small shared-memory tree.

```mermaid
flowchart LR
  A[Device array] --> G[Grid-stride loads]
  A --> B[Block-stride loads]
  A --> W[Warp-stride loads]
  G --> R[Warp shuffle + shared tree]
  B --> R
  W --> R
  R --> S[One scalar]
```

Start with these four files:

1. [`src/reduction/addition/grid_stride.cu`](src/reduction/addition/grid_stride.cu)
2. [`src/reduction/addition/block_stride.cu`](src/reduction/addition/block_stride.cu)
3. [`src/reduction/addition/warp_stride.cu`](src/reduction/addition/warp_stride.cu)
4. [`src/reduction/addition/src.cu`](src/reduction/addition/src.cu) for host setup, timing, and the CPU check

---

## Headline results

Times are mean milliseconds over 11 timed runs. Host-to-device copies sit outside the timer. Full CSVs are in [`results/`](results/).

### Addition, N = 2,110,000,000

```text
Grid-stride   ████████████████████  22.59 ms    1.00x
Block-stride  █████████████████     19.66 ms    1.15x
Thrust        ███████████████       17.20 ms    1.31x
Warp-stride   ████████████          14.46 ms    1.56x
CUB           ████████████          14.39 ms    1.57x
```

| Kernel | Mean (ms) | Median (ms) | Stddev (ms) | vs grid-stride | Effective read BW |
|---|---:|---:|---:|---:|---:|
| Grid-stride | 22.59 | 22.59 | 0.03 | 1.00x | 374 GB/s |
| Block-stride | 19.66 | 17.55 | 7.02 | 1.15x | 429 GB/s |
| Thrust | 17.20 | 17.20 | 0.11 | 1.31x | 491 GB/s |
| **Warp-stride** | **14.46** | **14.45** | **0.02** | **1.56x** | **584 GB/s** |
| CUB | 14.39 | 14.38 | 0.02 | 1.57x | 587 GB/s |

Effective bandwidth is `N * 4 bytes / mean time`. It is a way to compare kernels on this run, measured on one `sm_75` GPU.

Warp-stride pulls ahead once each thread has enough work. At N = 3.8 million, grid-stride is still faster. From N = 10 million upward, warp-stride wins every published addition size.

### Same story on the other memory-bound kernels

| Problem | N | Grid (ms) | Warp (ms) | Warp vs grid | Warp vs Thrust | Warp vs CUB |
|---|---:|---:|---:|---:|---:|---:|
| Min | 2.11B | 22.82 | 14.44 | 1.58x | 1.25x | 1.00x |
| Bitwise XOR | 2.11B | 22.42 | 14.45 | 1.55x | 1.20x | 1.00x |
| Dot product | 1.25B | 24.06 | 17.07 | 1.41x | 1.30x | 1.30x |
| L1 norm | 1.25B | 23.85 | 17.07 | 1.40x | 1.23x | 1.21x |
| L2 norm | 1.25B | 24.02 | 17.07 | 1.41x | 1.25x | 1.26x |
| L-inf norm | 1.25B | 23.75 | 17.08 | 1.39x | 1.19x | 1.16x |
| Frobenius | 2.00B cells | 21.34 | 13.71 | 1.56x | CPU 7801 ms | — |

GCD is the exception. Each step does integer division, so the kernel is compute-heavy. At N = 2.11B, warp-stride is **29.47 ms** and grid-stride is **27.59 ms**. The memory pattern helps most when the kernel is waiting on loads.

Frobenius warp-stride is about **569x** the CPU baseline on the largest matrix ([`results/frobenius_norm/`](results/frobenius_norm/)).

---

## What you can run

| Folder | Problem | Input |
|---|---|---|
| [`src/reduction/addition`](src/reduction/addition) | Sum of one array | one vector file |
| [`src/reduction/min`](src/reduction/min) | Minimum of one array | one vector file |
| [`src/reduction/gcd`](src/reduction/gcd) | GCD of one array | one vector file |
| [`src/reduction/bitwise_xor`](src/reduction/bitwise_xor) | XOR of one array | one vector file |
| [`src/dot_product`](src/dot_product) | Dot product of two vectors | two vector files |
| [`src/l1_norm`](src/l1_norm), [`src/l2_norm`](src/l2_norm), [`src/linf_norm`](src/linf_norm) | Vector norms | two vector files |
| [`src/frobenius_norm`](src/frobenius_norm) | Matrix Frobenius norm | one matrix file |

Every GPU program prints a CSV line with the result and the mean, median, and standard deviation. The first run is checked against a CPU result.

---

## Quick start

You need an NVIDIA GPU, the CUDA toolkit (`nvcc`), and a C++17 compiler.

Clone [Cuda-Warp-Fold](https://github.com/CodeCraftsmanSandeep/Cuda-Warp-Fold), then run the demo:

```bash
git clone --recurse-submodules https://github.com/CodeCraftsmanSandeep/Cuda-Warp-Fold.git
cd Cuda-Warp-Fold
./run.sh demo
```

[`./run.sh demo`](run.sh) builds the addition kernels, writes a 1,000,000-element input file, and runs grid-stride, block-stride, and warp-stride.

If your GPU is not `sm_75`:

```bash
make ARCH=sm_80 addition
```

Replace `sm_80` with your compute capability.

### Build and run by hand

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

```bash
make help
./run.sh --help
make check
make clean
```

---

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

A sample file is in [`samples/vector_8.txt`](samples/vector_8.txt). Generate larger files with [`./run.sh generate <n>`](run.sh).

A Frobenius-norm file starts with `2 rows cols`, then the matrix values. See [`samples/matrix_2x3.txt`](samples/matrix_2x3.txt).

---

## Repository layout

```text
Cuda-Warp-Fold/
├── src/                 Kernel sources, one folder per problem
│   ├── reduction/       addition, min, gcd, bitwise_xor
│   ├── dot_product/
│   ├── l1_norm/ l2_norm/ linf_norm/
│   └── frobenius_norm/
├── include/             Shared CUDA helpers and CCCL submodule
├── tools/               Input generator
├── results/             Published benchmark CSVs
├── docs/                BID Workshop 2026 paper, slides, and video thumbnail
├── samples/             Tiny inputs that show the file format
├── scripts/             Batch experiment scripts and repo checks
├── Makefile             Build every kernel into build/
├── run.sh               Demo, input generation, and one-shot runs
└── build/               Compiled binaries (created by make)
```

[`scripts/`](scripts/) still contains the original batch runners. New users should start with [`./run.sh`](run.sh). CSV layout is in [`results/README.md`](results/README.md).

---

## Watch the concepts

The [thesis presentation](https://www.youtube.com/watch?v=yqO2rcHplB8&t=0s) walks through GPU threads, warps, reductions, and the three loop patterns used in this repo. Jump to a chapter:

| Time | Topic |
|---|---|
| [58:46](https://www.youtube.com/watch?v=yqO2rcHplB8&t=3526s) | Efficient global memory access patterns |
| [1:01:17](https://www.youtube.com/watch?v=yqO2rcHplB8&t=3677s) | Reduction problem |
| [1:13:01](https://www.youtube.com/watch?v=yqO2rcHplB8&t=4381s) | Grid-stride access pattern |
| [1:14:18](https://www.youtube.com/watch?v=yqO2rcHplB8&t=4458s) | Block-stride access pattern |
| [1:15:19](https://www.youtube.com/watch?v=yqO2rcHplB8&t=4519s) | Warp-stride access pattern |
| [1:16:00](https://www.youtube.com/watch?v=yqO2rcHplB8&t=4560s) | Speedup for addition, Thrust, CUB, dot product, and norms |

Playlist: [Btech Thesis Project Presentation](https://www.youtube.com/playlist?list=PLmIfBtWe0jxu64aC2A2qccVPQVLUMyqXl)

## BID Workshop 2026

This work was presented at [BID Workshop 2026](https://parallel.computer/) (Benchmarking in the Data Center), co-located with ICPP 2026. The paper is **Enhancing GPU Performance through Optimized Loop Patterns**.

- Workshop website: [parallel.computer](https://parallel.computer/)
- Paper in this repo: [`docs/bid_workshop_2026_paper.pdf`](docs/bid_workshop_2026_paper.pdf)
- Slides in this repo: [`docs/bid_workshop_2026_slides.pdf`](docs/bid_workshop_2026_slides.pdf)
- Original slides URL: [Enhancing GPU Performance through Optimized Loop Patterns](https://parallel.computer/presentations/ICPP26/Sandeep.pdf)

The PDFs are stored in the repository so the paper and slides stay available if the workshop URL is taken down.

---

## Requirements

- NVIDIA GPU
- CUDA toolkit with `nvcc`
- C++17 host compiler
- Git submodules ([`include/cccl`](include/cccl))

The published numbers were measured on compute capability 7.5. Other GPUs compile with `ARCH=sm_XX`, and the ranking of kernels can change.

---

## License

MIT. See [LICENSE](LICENSE).
