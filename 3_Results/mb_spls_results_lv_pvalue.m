function [p, threshold] = mb_spls_results_lv_pvalue(output, input, lv)
% MB_SPLS_RESULTS_LV_PVALUE  P value and significance threshold of one LV.
%
%   [P, THR] = MB_SPLS_RESULTS_LV_PVALUE(OUTPUT, INPUT, LV) returns the
%   permutation p value of LV (corrected for multiple testing across the
%   outer folds) and the threshold it is compared with.
%
%   Works for both result layouts:
%     - result.mat of the 2024 driver: p is stored in final_parameters.
%     - cv_mbspls_run_mean: final_parameters holds only weights and RHO; the
%       corrected p values are per outer fold in opt_parameters.LV_<k>, and
%       the LV's p value is their minimum (as in the 2024 driver).

p = NaN;
names = output.parameters_names;
ip = find(matches(names, 'p'), 1);
if ~isempty(ip) && size(output.final_parameters, 2) >= ip
    v = output.final_parameters{lv, ip};
    if isnumeric(v) && isscalar(v) && isfinite(v)
        p = v;
    end
end

if isnan(p)
    field = sprintf('LV_%d', lv);
    if isfield(output, 'opt_parameters') && isfield(output.opt_parameters, field)
        if isfield(output, 'opt_parameters_names')
            opt_names = output.opt_parameters_names;
        else
            opt_names = names;
        end
        temp = output.opt_parameters.(field);
        icol = find(matches(opt_names, 'p'), 1);
        if ~isempty(icol) && size(temp, 2) >= icol
            vals = [temp{:, icol}];
            vals = vals(isfinite(vals));
            if ~isempty(vals)
                p = min(vals);
            end
        end
    end
end

threshold = 0.05;
if isfield(output, 'pvalue_FDR') && size(output.pvalue_FDR, 1) >= lv && isfinite(output.pvalue_FDR(lv, 1))
    threshold = output.pvalue_FDR(lv, 1);
elseif nargin > 1 && isstruct(input) && isfield(input, 'alpha_value') && ~isempty(input.alpha_value)
    threshold = input.alpha_value;
end
end
