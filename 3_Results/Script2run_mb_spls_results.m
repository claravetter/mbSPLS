%% SCRIPT TO RETRIEVE (MB-)SPLS RESULTS
% Creates tables (Tables/), figures (Figures/) and a PDF report (Reports/)
% next to the result file. See mbSPLS/docs/mbspls_3vis.md for the outputs.
clear

% ADD PATHS
% The results scripts live in multiblock_spls/scripts/Results; the toolbox
% (preprocessing, deflation) in multiblock_spls/scripts/MBSPLS_Toolbox and
% multiblock_spls/Vis_results. Adding multiblock_spls is enough.
addpath(genpath('/volume/projects/CV_gs_PLS/ScrFun/multiblock_spls/'))
addpath(genpath('/opt/NM/NeuroMiner_1.3_Debugging'))

% DEFINE PATH TO RESULT FILE
% - 2024 builds (cv_mbspls_main): result.mat
% - builds using cv_mbspls_run_mean: the last preliminary_result_mean_LV<k>.mat
filepath = '/path/to/result.mat';

% RUN SCRIPT TO RETRIEVE RESULTS & CREATE REPORT
% (A) DISPLAY ALL FEATURES
mb_spls_results_main(filepath)

% (B) DISPLAY ONLY TOP X FEATURES, NO PDF
mb_spls_results_main(filepath, 'maxFeatures', 20, 'report_flag', false)
