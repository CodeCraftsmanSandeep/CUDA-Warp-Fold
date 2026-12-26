# Published benchmark results

These CSV files are from the original GPU runs. They are kept so the numbers in the main README can be checked without rerunning every experiment.

| Path | Contents |
|---|---|
| `reduction/addition/` | Grid, block, and warp addition times, plus Thrust and CUB |
| `reduction/min/`, `reduction/gcd/`, `reduction/bitwise_xor/` | Other reductions, including Thrust and CUB |
| `dot_product/` | Two-vector dot product |
| `l1_norm/`, `l2_norm/`, `linf_norm/` | Library comparisons for the 10 standard sizes |
| `l1_norm/sweep/`, `l2_norm/sweep/`, `linf_norm/sweep/` | Denser sweeps, including the CPU baseline |
| `frobenius_norm/` | Matrix Frobenius-norm timings |
| `legacy/` | Earlier addition sweeps, unrolled kernels, and the speedup notebook |

Times are milliseconds. In the sweep files, speedup is `grid_time / kernel_time`.

`legacy/speedup.ipynb` computes speedups from the older tree-reduction CSVs in the same folder.
