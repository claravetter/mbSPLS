function EV = mb_spls_results_explained_variance(filepath, varargin)
% MB_SPLS_RESULTS_EXPLAINED_VARIANCE Explained variance per block and LV.
%
%   EV = MB_SPLS_RESULTS_EXPLAINED_VARIANCE(FILEPATH) computes, for every LV
%   and block of an mbSPLS result, the share of the block's variance that the
%   block's own latent score explains. The definition is the one used by
%   mlr3mbspls (ev_block / ev_comp):
%
%       EV(k,b) = || X_b^(k-1)' t_b^(k) ||^2 / ( ||t_b^(k)||^2 * ||X_b||_F^2 )
%
%   i.e. the sum of squares of block b removed by regressing it on the score
%   of LV k, relative to the block's total sum of squares. Scores of later LVs
%   are first orthogonalised against the earlier scores of the same block, so
%   each LV is credited only with variance the earlier LVs did not already
%   explain. With loading-deflated scores (as in mlr3mbspls) this is exactly
%   mlr3mbspls' ev_block; with this toolbox's scores the per-LV values add up
%   to the R^2 of the block on all its scores, so the cumulative value is
%   always <= 1. LVs are not guaranteed to come out in decreasing order.
%
%   This is variance WITHIN each block. It is not a shared (cross-block)
%   quantity; report it together with the pairwise correlations of the block
%   scores (heatmaps) or RHO.
%
%   INPUT
%       FILEPATH   path to result.mat, or a struct with fields input and
%                  output (as loaded from it). With a path and no 'scores'
%                  option, mb_spls_results_main must have been run first:
%                  the scores are read from Tables/Latent_Scores.xlsx next
%                  to result.mat.
%
%   NAME-VALUE OPTIONS
%       'scores_file'  path to another latent-score workbook, e.g.
%                      Tables/Latent_Scores_CI.xlsx for bootstrap-pruned
%                      weights (default: Tables/Latent_Scores.xlsx).
%       'scores'       latent scores as returned by
%                      mb_spls_results_latent_scores (struct with one table
%                      per LV, fields LV1, LV2, ...); used instead of a file.
%       'display'      print the tables (default: true).
%
%   OUTPUT (struct)
%       ev_block       table, LV x block: incremental EV per block
%       ev_block_cum   table, LV x block: cumulative EV per block
%       ev_comp        incremental EV over all blocks, weighted by each
%                      block's sum of squares (as mlr3mbspls' ev_comp; with
%                      z-scored data this weights blocks by their number of
%                      features)
%       ev_comp_cum    cumulative ev_comp
%       ev_block_mean  incremental EV averaged over blocks with equal weight
%
%   NOTES
%     - Total variance is that of the data the model saw at LV1: the input
%       blocks after the toolbox's own covariate correction, scaling and
%       imputation (cv_master_correctscale), as in mb_spls_results_latent_scores.
%     - Values are in-sample (all subjects), i.e. descriptive.
%     - The multiblock_spls toolbox must be on the MATLAB path.
%
%   EXAMPLE
%       EV = mb_spls_results_explained_variance('/path/to/result.mat');
%       EV.ev_block

p = inputParser;
addRequired(p, 'filepath', @(x) ischar(x) || isstring(x) || isstruct(x));
addParameter(p, 'scores_file', '', @(x) ischar(x) || isstring(x));
addParameter(p, 'scores', [], @(x) isempty(x) || isstruct(x));
addParameter(p, 'display', true, @(x) islogical(x) || isnumeric(x));
parse(p, filepath, varargin{:});
scores_file = char(p.Results.scores_file);

if isstruct(filepath)
    S = filepath;
else
    filepath = char(filepath);
    S = load(filepath, 'input', 'output');
    if isempty(scores_file)
        scores_file = fullfile(fileparts(filepath), 'Tables', 'Latent_Scores.xlsx');
    end
end
in = S.input; out = S.output;
in.Xs = mb_spls_results_original_Xs(in);
nB  = numel(in.Xs);
n   = size(in.Xs{1}, 1);
nLV = height(out.final_parameters);
block_names = matlab.lang.makeValidName(cellstr(in.Xs_names));

% 1) Data as the model saw it at LV1, and each block's total sum of squares
Z = preprocess_lv1(in, nB, n);
ss_tot = cellfun(@(X) sum(X(:).^2), Z);

% 2) Latent scores per block: n x nLV
if ~isempty(p.Results.scores)
    T = scores_from_struct(p.Results.scores, nLV, nB, n);
elseif ~isempty(scores_file)
    T = read_scores(scores_file, nLV, nB, n, cellstr(in.Xs_names));
else
    error('mb_spls_results_explained_variance:noScores', ...
        'Pass the latent scores (''scores'') or a score file (''scores_file'').');
end

% 3) Incremental EV with scores orthogonalised within each block
ev = zeros(nLV, nB);
for b = 1:nB
    Q = zeros(n, 0);
    for k = 1:nLV
        t = T{b}(:, k);
        t = t - mean(t);
        q = t - Q * (Q' * t);
        if norm(q) <= 1e-10 * max(norm(t), eps)
            continue  % score already spanned by earlier LVs (or zero)
        end
        q = q / norm(q);
        Q = [Q, q]; %#ok<AGROW>
        ev(k, b) = sum((q' * Z{b}).^2) / ss_tot(b);
    end
end

lv_names = compose('LV%d', (1:nLV)');
EV.ev_block      = array2table(ev,          'VariableNames', block_names, 'RowNames', lv_names);
EV.ev_block_cum  = array2table(cumsum(ev),  'VariableNames', block_names, 'RowNames', lv_names);
EV.ev_comp       = (ev * ss_tot(:)) / sum(ss_tot);
EV.ev_comp_cum   = cumsum(EV.ev_comp);
EV.ev_block_mean = mean(ev, 2);

if p.Results.display
    disp('Explained variance per block (incremental):'); disp(EV.ev_block)
    disp('Explained variance per block (cumulative):');  disp(EV.ev_block_cum)
    disp(table(EV.ev_comp, EV.ev_comp_cum, EV.ev_block_mean, 'RowNames', lv_names, ...
        'VariableNames', {'ev_comp', 'ev_comp_cum', 'ev_block_mean'}))
end
end

% -------------------------------------------------------------------------
function T = scores_from_struct(LS, nLV, nB, n)
T = repmat({zeros(n, nLV)}, 1, nB);
for k = 1:nLV
    field = sprintf('LV%d', k);
    if ~isfield(LS, field)
        error('mb_spls_results_explained_variance:missingLV', 'Latent scores for %s are missing.', field);
    end
    tab = LS.(field);
    if istable(tab), M = tab{:, end-nB+1:end}; else, M = tab(:, end-nB+1:end); end
    if size(M, 1) ~= n
        error('mb_spls_results_explained_variance:rows', ...
            'Scores of %s have %d rows, the data have %d subjects.', field, size(M, 1), n);
    end
    for b = 1:nB
        T{b}(:, k) = M(:, b);
    end
end
end

% -------------------------------------------------------------------------
function Z = preprocess_lv1(in, nB, n)
% Same LV1 preprocessing as mb_spls_results_latent_scores.
correct = isfield(in, 'covariates') && ...
    any(strcmpi(cellstr(in.type_correction), {'correct', 'corrected'}));
if isfield(in, 'correction_target'), target = in.correction_target; else, target = ones(1, nB); end
for b = 1:nB
    IN.train{b} = in.Xs{b};
    IN.test{b}  = in.Xs{b};
    if correct
        COV{b}.train = in.covariates{b};
        COV{b}.test  = in.covariates{b};
    else
        COV{b}.train = nan(n, 1);
        COV{b}.test  = nan(n, 1);
    end
    if isfield(in, 'cs_method') && ~isempty(in.cs_method)
        cs{b} = in.cs_method{min(b, numel(in.cs_method))};
    else
        cs{b} = struct('method', 'mean-centering', 'correction_subgroup', '', ...
            'covars_correct_method', 'partial_correlations');
    end
    if isfield(cs{b}, 'correction_subgroup') && ~isempty(cs{b}.correction_subgroup)
        try
            labels = in.data_complete.foranalysis.basic{in.Y_final.Properties.RowNames, 'Labels'};
        catch
            labels = in.DiagNames;
        end
        cs{b}.subgroup_train = contains(labels, cs{b}.correction_subgroup);
        cs{b}.subgroup_test  = cs{b}.subgroup_train;
    else
        cs{b}.subgroup_train = [];
        cs{b}.subgroup_test  = [];
    end
end
OUT = cv_master_correctscale(IN, COV, cs, target);
Z = OUT.train;
end

% -------------------------------------------------------------------------
function T = read_scores(scores_file, nLV, nB, n, xs_names)
if ~isfile(scores_file)
    error('mb_spls_results_explained_variance:noScores', ...
        'Latent score file not found: %s. Run mb_spls_results_main first.', scores_file);
end
sheets = sheetnames(scores_file);
T = repmat({zeros(n, nLV)}, 1, nB);
for k = 1:nLV
    sheet = sprintf('LV%d', k);
    if ~any(strcmp(sheets, sheet))
        error('mb_spls_results_explained_variance:missingSheet', ...
            'Sheet %s is missing in %s.', sheet, scores_file);
    end
    tab = readtable(scores_file, 'Sheet', sheet, 'VariableNamingRule', 'preserve');
    cols = tab.Properties.VariableNames(end-nB+1:end);
    if ~isequal(cols(:), xs_names(:))
        warning('mb_spls_results_explained_variance:columnNames', ...
            'Columns of sheet %s (%s) do not match input.Xs_names; using them in file order.', ...
            sheet, strjoin(cols, ', '));
    end
    M = tab{:, end-nB+1:end};
    if size(M, 1) ~= n
        error('mb_spls_results_explained_variance:rows', ...
            'Sheet %s has %d rows, result.mat has %d subjects.', sheet, size(M, 1), n);
    end
    for b = 1:nB
        T{b}(:, k) = M(:, b);
    end
end
end
