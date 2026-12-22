function Xs = mb_spls_results_original_Xs(input)
% MB_SPLS_RESULTS_ORIGINAL_XS  The input blocks before any deflation.
%
%   XS = MB_SPLS_RESULTS_ORIGINAL_XS(INPUT) returns the data blocks the
%   analysis started from, which the results scripts need to recompute the
%   latent scores LV by LV.
%
%   cv_mbspls_run_mean overwrites input.Xs with the deflated blocks after
%   every LV, so its result files hold data already deflated by all LVs.
%   Newer builds keep the original blocks in input.Xs_original. For older
%   run_mean results this function warns, because scores recomputed from
%   input.Xs are then wrong; result.mat files of the 2024 driver keep the
%   original data in input.Xs and are fine.
%
%   Entries given as paths to .mat files are loaded.

if isfield(input, 'Xs_original') && ~isempty(input.Xs_original)
    Xs = input.Xs_original;
else
    Xs = input.Xs;
    if isfield(input, 'datafile') && contains(char(input.datafile), 'preliminary_result_mean_LV')
        warning('mb_spls_results:deflatedXs', ['input.Xs in this file has already been deflated ', ...
            '(cv_mbspls_run_mean without input.Xs_original). Latent scores and explained variance ', ...
            'computed from it are wrong. Set input.Xs_original to the original blocks (from the ', ...
            'datafile the analysis was started with) and run the results script again.']);
    end
end

for b = 1:numel(Xs)
    if ischar(Xs{b}) || isstring(Xs{b})
        temp = load(Xs{b});
        field = fieldnames(temp);
        Xs{b} = temp.(field{1});
    end
end
end
