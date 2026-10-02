function metadata = createRunMetadata(projectRoot)
%CREATERUNMETADATA Capture reproducibility information for a simulation run.
%   METADATA = CREATERUNMETADATA(PROJECTROOT) records UTC creation time,
%   MATLAB/platform information, installed products, and Git state when the
%   project is a Git repository. No machine-specific project path is saved.

arguments
    projectRoot (1, 1) string
end

metadata.createdUtc = datetime("now", TimeZone="UTC");
metadata.processingVersion = "shared-processing-v1";
metadata.matlabVersion = string(version);
metadata.matlabRelease = string(version('-release'));
metadata.computerArchitecture = string(computer('arch'));
metadata.platform = string(computer);

productInfo = ver;
metadata.products = struct2table(productInfo);

metadata.gitCommit = "unavailable";
metadata.gitStatus = "not-a-repository";
if isfolder(fullfile(projectRoot, ".git"))
    escapedRoot = strrep(char(projectRoot), '"', '""');
    [commitStatus, commitText] = system(sprintf( ...
        'git -C "%s" rev-parse --verify HEAD', escapedRoot));
    if commitStatus == 0
        metadata.gitCommit = string(strtrim(commitText));
        [worktreeStatus, worktreeText] = system(sprintf( ...
            'git -C "%s" status --porcelain', escapedRoot));
        if worktreeStatus == 0 && strlength(strtrim(worktreeText)) == 0
            metadata.gitStatus = "clean";
        elseif worktreeStatus == 0
            metadata.gitStatus = "dirty";
        else
            metadata.gitStatus = "unknown";
        end
    else
        metadata.gitStatus = "unavailable";
    end
end
end
