function resolvedPath = resolveProjectPath(projectRoot, configuredPath)
%RESOLVEPROJECTPATH Resolve an absolute or project-relative path.
%   Relative CONFIGUREDPATH values are resolved under PROJECTROOT. This
%   helper performs no filesystem writes.

arguments
    projectRoot (1, 1) string
    configuredPath (1, 1) string
end

configuredPath = char(configuredPath);
isAbsolute = ~isempty(regexp(configuredPath, ...
    '^[A-Za-z]:[\\/]|^[\\/]{2}|^/', 'once'));
if isAbsolute
    resolvedPath = configuredPath;
else
    resolvedPath = fullfile(projectRoot, configuredPath);
end
end
