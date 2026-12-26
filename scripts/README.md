# Experiment scripts

New runs should start with `../run.sh`. The scripts in this folder reproduce the original batch measurements.

Every script changes to the repository root before it runs.

| Script | Purpose |
|---|---|
| `check_repo.sh` | Static checks for files, scripts, CSVs, and the CCCL submodule |
| `runExperiments.sh` | Run grid, block, and warp binaries in one folder |
| `runStateOfTheArt.sh` | Run Thrust and CUB addition baselines |
| `runAll.sh` | Build selected modules and write comparison CSVs |
| `script.sh` | Run one reduction binary over `input/int_*.txt` |
| `script_for_two.sh` | Run one two-vector binary over `inputs/int1_*.txt` and `int2_*.txt` |
| `current.sh` | Old DotProduct batch commands |
