%OPENARRAYCOMPARISONAPP Launch without running simulations automatically.
projectRoot=fileparts(fileparts(mfilename("fullpath")));
addpath(fullfile(projectRoot,"src"),fullfile(projectRoot,"config"));
app=ArrayComparisonApp();
