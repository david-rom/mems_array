function display = arrayComparisonDisplayTable(rows, mode)
%ARRAYCOMPARISONDISPLAYTABLE Show nonfinite numbers as N/A without editing data.
arguments
    rows table
    mode (1,1) string {mustBeMember(mode,["Benchtop","Detection","All columns"])}
end
columns=arrayComparisonDisplayColumns(string(rows.Properties.VariableNames),mode);
display=rows(:,columns);
for name=columns
    values=display.(name);
    if isstring(values)
        display.(name)=cellstr(values);
    elseif isnumeric(values) && any(~isfinite(values),"all")
        cells=num2cell(values);cells(~isfinite(values))={'N/A'};
        display.(name)=cells;
    end
end
end
