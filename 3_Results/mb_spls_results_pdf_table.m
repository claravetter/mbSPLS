function [] = mb_spls_results_pdf_table(chapter, T, colWidths)
% MB_SPLS_RESULTS_PDF_TABLE  Add a MATLAB table to a report chapter.
%
%   MB_SPLS_RESULTS_PDF_TABLE(CHAPTER, T) adds T with a bold header row.
%   MB_SPLS_RESULTS_PDF_TABLE(CHAPTER, T, COLWIDTHS) sets the column widths
%   (cell array of strings such as '0.6in'); by default 6.5in are shared
%   equally between the columns. Numbers are shown with up to 4 significant
%   digits; text and cells are shown as they are.

    import mlreportgen.report.*
    import mlreportgen.dom.*

    nCols = width(T);
    if nargin < 3 || isempty(colWidths)
        colWidths = repmat({sprintf('%.2fin', 6.5 / nCols)}, 1, nCols);
    end

    add(chapter, Paragraph(' '));  % spacing
    reportTable = Table();
    reportTable.Border = 'none';
    reportTable.ColSep = 'none';
    reportTable.RowSep = 'solid';

    headerRow = TableRow();
    for k = 1:nCols
        headerEntry = TableEntry(strrep(T.Properties.VariableNames{k}, '_', ' '));
        headerEntry.Style = {Bold(true), BackgroundColor('lightgray'), HAlign('center'), ...
            Width(colWidths{k}), OuterMargin('2pt', '5pt', '5pt', '2pt')};
        append(headerRow, headerEntry);
    end
    append(reportTable, headerRow);

    for i = 1:height(T)
        row = TableRow();
        for j = 1:nCols
            entry = TableEntry(cell_text(T{i, j}));
            if j == 1, position = 'center'; else, position = 'left'; end
            entry.Style = {HAlign(position), Width(colWidths{j}), OuterMargin('2pt', '5pt', '5pt', '2pt')};
            append(row, entry);
        end
        append(reportTable, row);
    end

    add(chapter, reportTable);
end

function s = cell_text(v)
if iscell(v), v = v{1}; end
if isstring(v), v = char(v); end
if ischar(v)
    s = v;
elseif islogical(v)
    s = mat2str(v);
elseif isnumeric(v) && isscalar(v)
    if isnan(v), s = ''; else, s = num2str(v, 4); end
else
    s = num2str(v);
end
end
