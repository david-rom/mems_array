function writeDetectionStudyOutputs(results, projectRoot)
%WRITEDETECTIONSTUDYOUTPUTS Save detection tables, MAT data, and figures.

arguments
    results (1, 1) struct
    projectRoot (1, 1) string
end

cfg = results.configuration;
outputDirectory = resolveProjectPath(projectRoot, cfg.output.directory);
if ~isfolder(outputDirectory)
    mkdir(outputDirectory);
end

writetable(results.calibrationTrials, fullfile(outputDirectory, ...
    "detection_study_calibration_trials.csv"));
writetable(results.trials, fullfile(outputDirectory, ...
    "detection_study_trials.csv"));
writetable(results.summary, fullfile(outputDirectory, ...
    "detection_study_summary.csv"));
writetable(results.roc, fullfile(outputDirectory, ...
    "detection_study_roc.csv"));
writetable(results.pdVsSnr, fullfile(outputDirectory, ...
    "detection_study_pd_vs_snr.csv"));
writetable(results.localization, fullfile(outputDirectory, ...
    "detection_study_localization.csv"));
writetable(results.snrResponse, fullfile(outputDirectory, ...
    "detection_study_snr_response.csv"));
writetable(results.falseAlarmResolution, fullfile(outputDirectory, ...
    "false_alarm_resolution.csv"));
save(fullfile(outputDirectory, "detection_study_results.mat"), ...
    "results", "cfg", "-v7.3");

if isfield(results,"geometry")
    writeGeometryOutputs(results.geometry,outputDirectory);
end
plotDetectionStudyResults(results, outputDirectory);
writeDescriptivePerformanceOutputs(results, outputDirectory);
if isfield(results, "powerAccounting")
    writePowerAccountingOutputs(results, outputDirectory);
end
printSummary(results, outputDirectory);
end

function printSummary(results, outputDirectory)
cfg = results.configuration;
fprintf("\nStatistical detection study (%s)\n", cfg.studySize);
fprintf("H0: independent Gaussian noise only.\n");
fprintf("H1: ideal narrowband free-field source plus independent Gaussian noise.\n");
fprintf("Nominal threshold operating point P_FA %.3g; observed Pd/Pfa and confidence intervals are reported.\n", ...
    cfg.analysis.falseAlarmProbability);
disp(results.falseAlarmResolution);
if any(~results.falseAlarmResolution.isAdequate)
    fprintf("WARNING: at least one H0 dataset has fewer than %.0f expected " + ...
        "false alarms at the operating point; interpret P_FA coarsely.\n", ...
        cfg.analysis.minimumExpectedFalseAlarms);
end
fprintf("Transition region captured in at least one design/detector: %d\n", ...
    results.metadata.transitionRegionCaptured);
fprintf("Outputs written to: %s\n", outputDirectory);
fprintf("These simulated outputs do not validate microphones, electronics, " + ...
    "packaging, a tank, or a cased well.\n");
end

