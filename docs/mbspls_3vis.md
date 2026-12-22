(mbspls_3vis)=
# Visualisation

After the analysis has finished, run the results script on the result file. It creates tables, figures and a PDF report next to the result file.

```matlab
mbspls_root = '/path/to/multiblock_spls';
addpath(fullfile(mbspls_root, 'Vis_results'))       % helpers
addpath(genpath(fullfile(mbspls_root, 'scripts')))  % toolbox and results scripts; added last so they take precedence

% result.mat from a 2024 build (cv_mbspls_main)
mb_spls_results_main('/path/to/result.mat')

% builds that use cv_mbspls_run_mean: the last preliminary_result_mean_LV<k>.mat
mb_spls_results_main('/path/to/preliminary_result_mean_LV<k>.mat')

% show only the 20 features with the largest weights in the bar plots
mb_spls_results_main('/path/to/result.mat', 'maxFeatures', 20)
```

| **Option**              | **Description** |
|-------------------------|-----------------|
| `maxFeatures`           | Number of features shown per block in the bar plots (default: all). |
| `report_flag`           | Create the PDF report (default: `true`). |
| `flip_flag`             | Flip the signs of all weights and scores (default: `false`). The overall sign of an LV is arbitrary. |
| `rho_includes_diagonal` | `'auto'` (default), `true` or `false`. Toolbox builds before September 2026 stored RHO including the diagonal of the correlation matrix; `'auto'` detects this from the value. Only needs setting for 4 or more blocks when the report says the value is ambiguous. |

Add the folders in this order rather than `addpath(genpath(mbspls_root))`: `Vis_results/` and `attic/` hold older copies of some toolbox functions, and adding the whole repository would put them first on the path.

To check an installation, run `tests/run_smoke_tests` from the `multiblock_spls` repository (about a minute; prints PASS/FAIL per check).

## Outputs

| **File** | **Content** |
|----------|-------------|
| `Reports/<date>_Report.pdf` | Setup, input, a "How to read this report" chapter, the results in tables and in words, and all figures. |
| `Tables/Summary.xlsx` | One row per LV: p value, significance, typical correlation between block scores in held-out participants, features selected and explained variance per block. Further sheets: correlations of each block pair, explained variance (incremental and cumulative), and `Read_me` explaining every column. |
| `Tables/LV_results.xlsx` | Feature weights, one sheet per block and one column per LV. |
| `Tables/Latent_Scores.xlsx` | Latent scores of every participant, one sheet per LV and one column per block. Use these to relate the LVs to clinical variables. |
| `Figures/Barplots` | Feature weights per LV and block. The title shows the p value and the typical correlation in held-out participants. |
| `Figures/Heatmaps` | Pearson correlation of the block scores per LV, in all participants. |

Files with the suffix `_BS` or `_CI` repeat the results after bootstrap pruning of the weights; they are only created when the result file contains bootstrap results (2024 builds).

## Reading the results

- **Latent variable (LV):** a pattern linking the blocks. In each block it is a weighted combination of the block's features. LVs are found one after another; later LVs describe what is left after removing the earlier ones, and they are not necessarily ordered by importance.
- **p value:** permutation test, corrected for multiple testing across the outer cross-validation folds.
- **Typical correlation (held-out):** root-mean-square correlation between the block scores in participants not used to fit the model. With `final_merge.type = 'best'` (2024 builds) it comes from the best outer fold and is somewhat optimistic; `cv_mbspls_run_mean` averages the outer folds.
- **Block-pair correlations:** correlation of the scores of two blocks in all participants; shows which blocks carry the association.
- **Explained variance:** share of each block's variance captured by its own score. It is variance within a block, not shared between blocks. Values of a block add up across LVs to at most 100%.

The per-block explained variance can also be computed on its own with `mb_spls_results_explained_variance('/path/to/result.mat')`.
