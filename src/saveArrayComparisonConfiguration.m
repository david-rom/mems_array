function saveArrayComparisonConfiguration(cfg, path)
%SAVEARRAYCOMPARISONCONFIGURATION Validate and atomically save versioned JSON.
arguments
    cfg (1,1) struct
    path (1,1) string {mustBeNonzeroLengthText}
end
validateArrayComparisonConfig(cfg);
payload=struct(schemaVersion=1,configuration=cfg);
parent=string(fileparts(path));
if parent=="", parent=string(pwd); end
if ~isfolder(parent), error("memsArray:ConfigurationFolderMissing","Configuration folder does not exist."); end
temporary=string(tempname(parent))+".json";
fid=fopen(temporary,"w","n","UTF-8");
if fid<0, error("memsArray:ConfigurationWriteFailed","Cannot write configuration."); end
cleanup=onCleanup(@()fclose(fid));
fprintf(fid,"%s",jsonencode(payload,PrettyPrint=true));
clear cleanup
movefile(temporary,path,"f");
end
