function S = mb_spls_results_summary(input, output, LS, Path2Tables, varargin)
% MB_SPLS_RESULTS_SUMMARY  Plain-language summary of an mbSPLS result.
%
%   S = MB_SPLS_RESULTS_SUMMARY(INPUT, OUTPUT, LS, PATH2TABLES) collects, for
%   every latent variable (LV):
%     - the permutation p value and whether it is significant,
%     - the typical correlation between the block scores in held-out
%       subjects (from the stored RHO, see mb_spls_results_rho_offdiag),
%     - the correlation of every pair of block scores in all subjects,
%     - the share of each block's variance explained by its own score
%       (mb_spls_results_explained_variance),
%     - the number of features with a non-zero weight in each block,
%   writes them to PATH2TABLES/Summary.xlsx (with a Read_me sheet) and
%   returns them, together with one short paragraph per LV, for the PDF
%   report (mb_spls_results_pdf_summary).
%
%   LS are the latent scores returned by mb_spls_results_latent_scores.
%
%   NAME-VALUE OPTIONS
%     'rho_includes_diagonal'  'auto' (default), true or false; see
%                              mb_spls_results_rho_offdiag.
%     'suffix'                 appended to the file name, e.g. '_CI' for
%                              bootstrap-pruned results (default '').

p = inputParser;
addParameter(p, 'rho_includes_diagonal', 'auto');
addParameter(p, 'suffix', '', @(x) ischar(x) || isstring(x));
parse(p, varargin{:});
suffix = char(p.Results.suffix);

nLV = height(output.final_parameters);
nB  = numel(input.Xs);
block_names = reshape(cellstr(input.Xs_names), 1, []);
block_labels = strrep(block_names, '_', ' ');
if isfield(input, 'correlation_method') && ~isempty(input.correlation_method)
    corr_type = char(input.correlation_method);
else
    corr_type = 'Spearman';
end
if isfield(input, 'matrix_norm'), matrix_norm = input.matrix_norm; else, matrix_norm = 'fro'; end

names = output.parameters_names;
% Where does the held-out value come from? cv_mbspls_run_mean averages the
% outer folds (and stores no p in final_parameters); the 2024 driver keeps
% the best fold when final_merge.type is 'best' (the default).
ip = find(matches(names, 'p'), 1);
run_mean_layout = isempty(ip) || size(output.final_parameters, 2) < ip;
if ~run_mean_layout && isfield(input, 'final_merge') && isfield(input.final_merge, 'type') ...
        && strcmp(input.final_merge.type, 'best')
    heldout_desc = 'from the best outer fold, so it is somewhat optimistic';
else
    heldout_desc = 'averaged over the outer folds';
end
iRHO = find(matches(names, 'RHO'), 1);
iW   = find(matches(names, 'weights'), 1);
pairs = nchoosek(1:nB, 2);
pair_labels = arrayfun(@(i) sprintf('%s - %s', block_labels{pairs(i,1)}, block_labels{pairs(i,2)}), ...
    (1:size(pairs,1))', 'UniformOutput', false);

EV = mb_spls_results_explained_variance(struct('input', input, 'output', output), ...
    'scores', LS, 'display', false);
ev = EV.ev_block{:, :};      % nLV x nB, fraction

pval = nan(nLV, 1); thr = nan(nLV, 1); rho = nan(nLV, 1); cv_r = nan(nLV, 1);
pair_r = nan(nLV, size(pairs, 1));
n_sel = zeros(nLV, nB); n_tot = zeros(1, nB);
rho_notes = cell(nLV, 1);
for k = 1:nLV
    [pval(k), thr(k)] = mb_spls_results_lv_pvalue(output, input, k);
    v = output.final_parameters{k, iRHO};
    if isnumeric(v) && isscalar(v), rho(k) = v; end
    info = mb_spls_results_rho_offdiag(rho(k), nB, matrix_norm, p.Results.rho_includes_diagonal);
    cv_r(k) = info.rms_r;
    rho_notes{k} = info.note;

    scores = LS.(sprintf('LV%d', k));
    if istable(scores), scores = scores{:, end-nB+1:end}; end
    C = corr(scores, 'Type', corr_type, 'Rows', 'pairwise');
    pair_r(k, :) = C(sub2ind(size(C), pairs(:,1), pairs(:,2)))';

    w = output.final_parameters{k, iW};
    for b = 1:nB
        n_sel(k, b) = nnz(w{b});
        n_tot(b) = numel(w{b});
    end
end
significant = pval <= thr;

% ---- tables --------------------------------------------------------------
lv_col = (1:nLV)';
T_sum = table(lv_col, round(pval, 4), yesno(significant), round(cv_r, 2), rho, ...
    'VariableNames', {'LV', 'p_value', 'Significant', 'Typical_r_heldout', 'RHO_as_stored'});
for b = 1:nB
    T_sum.(['Features_' block_names{b}]) = arrayfun(@(k) sprintf('%d of %d', n_sel(k,b), n_tot(b)), lv_col, 'UniformOutput', false);
end
for b = 1:nB
    T_sum.(['ExplVar_pct_' block_names{b}]) = round(100 * ev(:, b), 1);
end

T_pairs = array2table(round(pair_r, 2), 'VariableNames', pair_labels');
T_pairs = [table(lv_col, 'VariableNames', {'LV'}), T_pairs];

T_ev = array2table(round(100 * ev, 1), 'VariableNames', block_labels);
T_ev_cum = array2table(round(100 * cumsum(ev, 1), 1), 'VariableNames', strcat(block_labels, ' (cumulative)'));
T_ev = [table(lv_col, 'VariableNames', {'LV'}), T_ev, T_ev_cum];

read_me = {
    'LV', 'Latent variable: a pattern linking the data blocks. In each block it is a weighted combination of that block''s features, chosen so that these combinations go together across participants. LVs are found one after another; each later LV describes what is left after removing the earlier ones.'
    'p_value', sprintf('Permutation test, corrected for multiple testing across the outer cross-validation folds. Small values mean an association this strong is unlikely if the blocks were unrelated. Compared with %s.', threshold_text(thr))
    'Significant', 'yes if p_value is at or below the threshold.'
    'Typical_r_heldout', sprintf('Typical (root-mean-square) %s correlation between the latent scores of the blocks, measured in participants that were NOT used to fit the model (held-out folds), %s. This guards against overfitting. Empty if it cannot be derived from RHO.', corr_type, heldout_desc)
    'RHO_as_stored', 'The association statistic exactly as stored by the toolbox (norm of the correlations between block scores). Use Typical_r_heldout for interpretation.'
    'Features_<block>', 'Number of features with a non-zero weight (selected into the LV) out of all features in the block.'
    'ExplVar_pct_<block>', 'Percent of the block''s variance (after scaling and covariate correction) captured by the block''s own latent score, in all participants. This is variance within the block, not variance shared between blocks. Later LVs only get credit for variance the earlier LVs did not already explain; values add up across LVs to at most 100%.'
    'Block_pair_correlations', sprintf('%s correlation between the latent scores of two blocks, in all participants (including those used to fit the model, so usually higher than the held-out value). Shows which block pairs carry the association and in which direction.', corr_type)
    'Signs', 'The overall sign of an LV is arbitrary. Within an LV, read the signs of the feature weights together with the sign of the block-pair correlation: features with the same sign in two positively correlated blocks go up together.'
    };
T_readme = cell2table(read_me, 'VariableNames', {'Item', 'Meaning'});

if ~exist(Path2Tables, 'dir'), mkdir(Path2Tables); end
xlsx = fullfile(Path2Tables, ['Summary', suffix, '.xlsx']);
if isfile(xlsx), delete(xlsx); end   % no stale sheets from earlier runs
writetable(T_sum,    xlsx, 'Sheet', 'Summary');
writetable(T_pairs,  xlsx, 'Sheet', 'Block_pair_correlations');
writetable(T_ev,     xlsx, 'Sheet', 'Explained_variance');
writetable(T_readme, xlsx, 'Sheet', 'Read_me');

% ---- text for the report ---------------------------------------------------
paragraphs = cell(nLV, 1);
for k = 1:nLV
    txt = sprintf('LV%d: p = %s (%s).', k, format_p(pval(k)), ternary(significant(k), 'significant', 'not significant'));
    if isfinite(cv_r(k))
        txt = [txt, sprintf([' In held-out participants, the latent scores of the blocks correlate ', ...
            'at about r = %.2f on average (%s, %s).'], cv_r(k), corr_type, heldout_desc)]; %#ok<AGROW>
    end
    pair_txt = strjoin(arrayfun(@(i) sprintf('%s r = %.2f', pair_labels{i}, pair_r(k,i)), ...
        1:size(pairs,1), 'UniformOutput', false), '; ');
    txt = [txt, ' In all participants: ', pair_txt, '.']; %#ok<AGROW>
    ev_txt = strjoin(arrayfun(@(b) sprintf('%.1f%% of %s', 100*ev(k,b), block_labels{b}), ...
        1:nB, 'UniformOutput', false), ', ');
    txt = [txt, ' Its latent scores explain ', ev_txt, '.']; %#ok<AGROW>
    sel_txt = strjoin(arrayfun(@(b) sprintf('%d of %d %s', n_sel(k,b), n_tot(b), block_labels{b}), ...
        1:nB, 'UniformOutput', false), ', ');
    txt = [txt, ' Features selected: ', sel_txt, ' features.']; %#ok<AGROW>
    paragraphs{k} = txt;
end

S = struct();
S.summary = T_sum;
S.block_pair_correlations = T_pairs;
S.explained_variance = T_ev;
S.read_me = T_readme;
S.paragraphs = paragraphs;
S.rho_note = unique(rho_notes(~cellfun(@isempty, rho_notes)));
S.correlation_method = corr_type;
S.heldout_desc = heldout_desc;
S.file = xlsx;
end

% -------------------------------------------------------------------------
function c = yesno(tf)
c = repmat({'no'}, numel(tf), 1);
c(tf) = {'yes'};
end

function s = format_p(p)
if ~isfinite(p)
    s = 'n/a';
elseif p < 0.001
    s = '< .001';
else
    s = sprintf('%.3f', p);
end
end

function out = ternary(cond, a, b)
if cond, out = a; else, out = b; end
end

function s = threshold_text(thr)
u = unique(thr(isfinite(thr)));
if isempty(u)
    s = 'the significance threshold';
elseif isscalar(u)
    s = sprintf('a threshold of %g', u);
else
    s = 'the threshold of each LV';
end
end
