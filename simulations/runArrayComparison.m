%RUNARRAYCOMPARISON Run the small validation matrix before larger studies.
projectRoot = fileparts(fileparts(mfilename("fullpath")));
addpath(fullfile(projectRoot,"config"),fullfile(projectRoot,"src"));
cfg = arrayComparisonConfig("smoke");
results = runArrayComparisonStudy(cfg);
