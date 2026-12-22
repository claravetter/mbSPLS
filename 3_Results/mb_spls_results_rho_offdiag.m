function info = mb_spls_results_rho_offdiag(RHO, n_blocks, matrix_norm, includes_diagonal)
% MB_SPLS_RESULTS_RHO_OFFDIAG  Turn the stored RHO into a typical correlation.
%
%   INFO = MB_SPLS_RESULTS_RHO_OFFDIAG(RHO, N_BLOCKS, MATRIX_NORM) converts
%   the association statistic RHO stored in the results into
%
%     INFO.rho_pairs  sqrt(sum over block pairs i<j of r_ij^2)
%     INFO.mean_r2    mean squared correlation over the block pairs
%     INFO.rms_r      root-mean-square correlation over the block pairs,
%                     i.e. the "typical" correlation between block scores
%     INFO.includes_diagonal  true if RHO had to be converted (see below),
%                     false if not, NaN if it could not be decided
%     INFO.note       short explanation for the report
%
%   Only RHO from the Frobenius norm ('fro', or 0 with more than two blocks)
%   and the plain two-block correlation (matrix_norm 0) can be converted;
%   for other norms the fields are NaN.
%
%   Toolbox builds before the 2026-09 fix computed the Frobenius norm of the
%   full correlation matrix, sqrt(B + 2*sum r^2), which includes its unit
%   diagonal. Its range is [sqrt(B), B]; the corrected statistic lies in
%   [0, sqrt(B*(B-1)/2)]. With 'auto' (default), a value only possible under
%   one formula decides which one was used. For B = 2 and B = 3 the ranges do
%   not overlap; for B >= 4 values in the overlap are left undecided unless
%   INCLUDES_DIAGONAL is given as true or false.

if nargin < 4 || isempty(includes_diagonal)
    includes_diagonal = 'auto';
end
info = struct('rho_pairs', NaN, 'mean_r2', NaN, 'rms_r', NaN, ...
    'includes_diagonal', NaN, 'note', '');
if ~isnumeric(RHO) || ~isscalar(RHO) || ~isfinite(RHO)
    info.note = 'No RHO value stored.';
    return
end
n_pairs = n_blocks * (n_blocks - 1) / 2;

% Two blocks with matrix_norm 0: RHO is the correlation itself
if n_blocks == 2 && isnumeric(matrix_norm) && isequal(matrix_norm, 0)
    info.rho_pairs = abs(RHO);
    info.mean_r2 = RHO^2;
    info.rms_r = abs(RHO);
    info.includes_diagonal = false;
    info.note = 'RHO is the correlation between the two block scores.';
    return
end

is_fro = (ischar(matrix_norm) || isstring(matrix_norm)) && strcmpi(matrix_norm, 'fro');
is_fro = is_fro || (isnumeric(matrix_norm) && isequal(matrix_norm, 0)); % 0 means 'fro' for > 2 blocks
if ~is_fro
    info.note = sprintf(['RHO uses matrix norm %s, which cannot be turned into a typical ', ...
        'correlation; see the block-pair correlations instead.'], num2str(matrix_norm));
    return
end

tol = 1e-6;
if ischar(includes_diagonal) || isstring(includes_diagonal)
    if RHO > sqrt(n_pairs) + tol
        diag_in = true;     % impossible without the diagonal
    elseif RHO < sqrt(n_blocks) - tol
        diag_in = false;    % impossible with the diagonal
    else
        diag_in = NaN;
    end
else
    diag_in = logical(includes_diagonal);
end

if isnan(diag_in)
    info.note = sprintf(['RHO = %.3f could come from either version of the formula ', ...
        '(with or without the diagonal); set rho_includes_diagonal to convert it.'], RHO);
    return
end

if diag_in
    s2 = max((RHO^2 - n_blocks) / 2, 0);
    info.note = ['RHO as stored includes the diagonal of the correlation matrix ', ...
        '(toolbox build before 2026-09) and was converted.'];
else
    s2 = RHO^2;
    info.note = 'RHO = sqrt(sum of squared correlations over block pairs).';
end
info.rho_pairs = sqrt(s2);
info.mean_r2 = s2 / n_pairs;
info.rms_r = sqrt(s2 / n_pairs);
info.includes_diagonal = diag_in;
end
