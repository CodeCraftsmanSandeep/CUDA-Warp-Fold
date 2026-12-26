# Published benchmark results

These CSV files are from the original GPU runs. They are kept so the numbers in the main README can be checked without rerunning every experiment.

| Path | Contents |
|---|---|
| `Addition/` | Grid, block, and warp addition times, plus Thrust and CUB |
| `Min/`, `GCD/`, `BitwiseXOR/` | Other reductions, including Thrust and CUB |
| `DotProduct/` | Two-vector dot product |
| `L1Norm/`, `L2Norm/`, `LInfNorm/` | Library comparisons for the 10 standard sizes |
| `L1Norm/sweep/`, `L2Norm/sweep/`, `LInfNorm/sweep/` | Denser sweeps, including the CPU baseline |
| `Frobenius/` | Matrix Frobenius-norm timings |
| `legacy/` | Earlier addition sweeps, unrolled kernels, and the speedup notebook |

Times are milliseconds. In the sweep files, speedup is `grid_time / kernel_time`.

`legacy/speed-up-calculation.ipynb` computes speedups from the older tree-reduction CSVs in the same folder.
