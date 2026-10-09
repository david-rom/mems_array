function selected = filterArrayComparisonTable(data, filters)
%FILTERARRAYCOMPARISONTABLE Exact conditions, no averaging/rounding/regrouping.
%   Empty filter values mean all. Columns and their full precision are retained.
arguments
    data table
    filters (1,1) struct = struct()
end
mask=true(height(data),1);
for field=string(fieldnames(filters)).'
    if ~ismember(field,string(data.Properties.VariableNames))
        error("memsArray:UnknownComparisonFilter","Unknown table filter: %s",field);
    end
    value=filters.(field);
    if isempty(value), continue; end
    mask=mask & ismember(data.(field),value);
end
selected=data(mask,:);
end
