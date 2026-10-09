function writeArrayComparisonDashboard(results, path)
%WRITEARRAYCOMPARISONDASHBOARD Self-contained offline viewer with exact data.
%   Display formatting does not alter numeric JSON or downloaded CSV values.
arguments
    results (1,1) struct
    path (1,1) string {mustBeNonzeroLengthText}
end
[master,pooled]=buildArrayComparisonTables(results);
payload=struct(schemaVersion=1,master=table2struct(master),pooled=table2struct(pooled),...
    columns={master.Properties.VariableNames},labels={cellstr(arrayComparisonColumnLabels(string(master.Properties.VariableNames)))},...
    algorithmVersion=results.algorithmVersion);
text=jsonencode(payload);
text=strrep(text,"<","\u003c"); % Prevent embedded script termination in labels.
template=fileread(fullfile(fileparts(mfilename("fullpath")),"arrayComparisonDashboard.html"));
html=strrep(template,"__STUDY_PAYLOAD__",text);
fid=fopen(path,"w","n","UTF-8");
if fid<0, error("memsArray:DashboardWriteFailed","Cannot write dashboard."); end
cleanup=onCleanup(@()fclose(fid));
fprintf(fid,"%s",html);
end
