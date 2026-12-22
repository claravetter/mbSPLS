# 3_Results — copy of the results scripts

**Do not edit the `mb_spls_results_*.m` files or `Script2run_mb_spls_results.m` here.** They are
copied from the source repository `multiblock_spls`, folder `scripts/Results`, which is the only
place they are changed. To update this folder, run in MATLAB:

```matlab
cv_sync_results_to_mbspls('/path/to/mbSPLS')   % from the multiblock_spls repository
```

The compilation script (`cv_mbspls_compilation_script.m`) does this as well when it copies new
binaries into `2_Analysis/`.

The results scripts need the toolbox (`multiblock_spls/scripts/MBSPLS_Toolbox` and
`multiblock_spls/Vis_results`) on the MATLAB path in any case; add `Vis_results` first and
`genpath(multiblock_spls/scripts)` last (see `Script2run_mb_spls_results.m`), not the whole
repository, whose `Vis_results/` and `attic/` hold older copies of some toolbox functions. If this
folder is on the path as well, its identical copies do no harm.

`Archive/` and the `cw_*` / `Script2run_cw_spls_results.m` files belong to the older two-block
results pipeline and are not maintained.

How to run the scripts and read their output: [`docs/mbspls_3vis.md`](../docs/mbspls_3vis.md).
