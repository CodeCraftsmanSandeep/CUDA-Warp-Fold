# Experiment scripts

New runs should start with `../run.sh`. The scripts in this folder reproduce the original batch measurements.

Every script changes to the repository root before it runs.

| Script | Purpose |
|---|---|
| `check_repo.sh` | Static checks for files, scripts, CSVs, and the CCCL submodule |
| `run_experiments.sh` | Run grid, block, and warp binaries in one folder |
| `run_state_of_the_art.sh` | Run Thrust and CUB addition baselines |
| `run_all.sh` | Build selected modules and write comparison CSVs |
| `run_reduction.sh` | Run one reduction binary over `input/int_*.txt` |
| `run_pair.sh` | Run one two-vector binary over `input/pairs/int1_*.txt` and `int2_*.txt` |
| `run_dot_product.sh` | Old dot-product batch commands |
