%RUNDETECTIONPERFORMANCESTUDY Run the statistical H0/H1 detector study.

simulationDirectory = fileparts(mfilename("fullpath"));
projectRoot = string(fileparts(simulationDirectory));
addpath(fullfile(projectRoot, "config"), fullfile(projectRoot, "src"));

% Use "smoke" for workflow verification or "full" for the bounded matrix.
cfg = detectionStudyConfig("smoke");
results = runDetectionStudy(cfg);
writeDetectionStudyOutputs(results, projectRoot);
