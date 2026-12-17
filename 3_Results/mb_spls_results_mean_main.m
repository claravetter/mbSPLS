function mb_spls_results_mean_main(filepath, varargin)
% MB_SPLS_RESULTS_MEAN_MAIN  Kept for existing scripts; use MB_SPLS_RESULTS_MAIN.
%
%   This used to be a separate copy of mb_spls_results_main for results of
%   cv_mbspls_run_mean. mb_spls_results_main now handles both result layouts
%   (and skips the bootstrap part when the file has no bootstrap results),
%   so this function only forwards its arguments.
%
%   See also: MB_SPLS_RESULTS_MAIN

mb_spls_results_main(filepath, varargin{:});
end
