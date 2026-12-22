%% SCRIPT TO RETRIEVE (MB-)SPLS RESULTS
% Creates tables (Tables/), figures (Figures/) and a PDF report (Reports/)
% next to the result file. See mbSPLS/docs/mbspls_3vis.md for the outputs.
clear

% ADD PATHS
% The results scripts live in multiblock_spls/scripts/Results, the toolbox in
% multiblock_spls/scripts/MBSPLS_Toolbox, and a few helpers in
% multiblock_spls/Vis_results. Add scripts LAST so it takes precedence:
% Vis_results and attic/ hold older copies of some toolbox functions (e.g.
% dp_standardize without the zero-variance fix), and addpath(genpath(...)) on
% the whole repository would put them first. Do not add attic/.
mbspls_root = '/volume/projects/CV_gs_PLS/ScrFun/multiblock_spls';
addpath(genpath('/opt/NM/NeuroMiner_1.3_Debugging'))
addpath(fullfile(mbspls_root, 'Vis_results'))
addpath(genpath(fullfile(mbspls_root, 'scripts')))

% DEFINE PATH TO RESULT FILE
% - 2024 builds (cv_mbspls_main): result.mat
% - builds using cv_mbspls_run_mean: the last preliminary_result_mean_LV<k>.mat
filepath = '/path/to/result.mat';

% RUN SCRIPT TO RETRIEVE RESULTS & CREATE REPORT
% (A) DISPLAY ALL FEATURES
mb_spls_results_main(filepath)

% (B) DISPLAY ONLY TOP X FEATURES, NO PDF
mb_spls_results_main(filepath, 'maxFeatures', 20, 'report_flag', false)
