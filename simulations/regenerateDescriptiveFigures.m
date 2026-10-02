%REGENERATEDESCRIPTIVEFIGURES Compatibility entry point for the saved smoke runs.
simulationDirectory = fileparts(mfilename("fullpath"));
projectRoot = string(fileparts(simulationDirectory));
addpath(fullfile(projectRoot, "src"));
exportSavedStudyResults(fullfile(projectRoot, "results", "descriptive_detection", ...
    "smoke", "detection_study_results.mat"), "detection");
exportSavedStudyResults(fullfile(projectRoot, "results", "descriptive_design", ...
    "reporting_smoke", "design_study_results.mat"), "design");
