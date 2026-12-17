function mb_spls_results_pdf_summary(rpt, S, input)
% MB_SPLS_RESULTS_PDF_SUMMARY  Add "How to read" and "Results" chapters.
%
%   MB_SPLS_RESULTS_PDF_SUMMARY(RPT, S, INPUT) adds two chapters to the
%   mlreportgen report RPT, written for readers without a background in
%   multivariate statistics:
%     - "How to read this report": what LVs, weights, latent scores, p values,
%       correlations and explained variance mean,
%     - "Results": one table per statistic and one short paragraph per LV.
%   S comes from mb_spls_results_summary.

import mlreportgen.report.*
import mlreportgen.dom.*

block_labels = reshape(strrep(cellstr(input.Xs_names), '_', ' '), 1, []);

% ---- How to read this report ------------------------------------------------
ch = Chapter('Title', 'How to read this report');
add(ch, Paragraph(sprintf(['This analysis looks for patterns that link %d data blocks (%s) in the same ', ...
    'participants. It uses multi-block sparse partial least squares (MB-sPLS).'], ...
    numel(block_labels), strjoin(block_labels, ', '))));
items = {
    'Latent variable (LV)', ['A pattern linking the blocks. In each block, it is a weighted combination of that ', ...
        'block''s features, chosen so that these combinations go together across participants. LVs are found ', ...
        'one after another; each later LV describes what is left after removing the earlier ones. LVs are not ', ...
        'necessarily ordered by importance.']
    'Feature weights (bar plots)', ['How much each feature contributes to the LV in its block. The method is ', ...
        'sparse: most weights are zero, and only the features shown were selected.']
    'Latent scores', ['Each participant''s value of the weighted combination in each block. They are in ', ...
        'Tables/Latent_Scores.xlsx and can be related to clinical variables.']
    'p value', ['From a permutation test, corrected for multiple testing across the outer cross-validation folds. ', ...
        'A small p value means an association this strong is unlikely if the blocks were unrelated.']
    'Typical correlation (held-out)', ['How strongly the latent scores of the blocks correlate in participants ', ...
        'that were not used to fit the model, ', S.heldout_desc, '. This guards against overfitting.']
    'Block-pair correlations', ['The correlation between the latent scores of each pair of blocks, in all ', ...
        'participants. Shows which pairs of blocks carry the association. Usually higher than the held-out value.']
    'Explained variance', ['The share of each block''s variance captured by its own latent score. This is variance ', ...
        'within a block, not variance shared between blocks. Small values are common for sparse models, which ', ...
        'describe a few features rather than the whole block.']
    'Signs', ['The overall sign of an LV is arbitrary. Read the signs of the weights together with the sign of the ', ...
        'block-pair correlation: features with the same sign in two positively correlated blocks go up together.']
    };
for i = 1:size(items, 1)
    para = Paragraph();
    term = Text([items{i,1}, ': ']);
    term.Bold = true;
    append(para, term);
    append(para, Text(items{i,2}));
    add(ch, para);
end
add(rpt, ch);

% ---- Results -----------------------------------------------------------------
ch = Chapter('Title', 'Results');

add(ch, Heading2('Overview'));
T = S.summary;
keep = [{'LV', 'p_value', 'Significant', 'Typical_r_heldout'}, ...
    T.Properties.VariableNames(startsWith(T.Properties.VariableNames, 'Features_'))];
T_pdf = T(:, keep);
T_pdf.Properties.VariableNames = [{'LV', 'p', 'Significant', 'Typical r (held-out)'}, ...
    strcat({'Features: '}, block_labels)];
mb_spls_results_pdf_table(ch, T_pdf);
notes = ['Features: number selected out of all features in the block. ', strjoin(S.rho_note, ' ')];
add(ch, Paragraph(notes));

add(ch, Heading2(sprintf('Correlation between block scores (%s, all participants)', S.correlation_method)));
mb_spls_results_pdf_table(ch, S.block_pair_correlations);

add(ch, Heading2('Explained variance per block (%)'));
ev = S.explained_variance;
ev = ev(:, ~endsWith(ev.Properties.VariableNames, '(cumulative)'));
mb_spls_results_pdf_table(ch, ev);
add(ch, Paragraph(['Later LVs only get credit for variance the earlier LVs did not already explain, so the ', ...
    'values of a block add up across LVs to at most 100%. Cumulative values are in Tables/Summary.xlsx.']));

add(ch, Heading2('In words'));
for k = 1:numel(S.paragraphs)
    add(ch, Paragraph(S.paragraphs{k}));
end
add(ch, Paragraph('All tables are also in Tables/Summary.xlsx, with explanations on the Read_me sheet.'));
add(rpt, ch);
end
