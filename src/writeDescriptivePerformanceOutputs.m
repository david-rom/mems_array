function writeDescriptivePerformanceOutputs(results, outputDirectory)
%WRITEDESCRIPTIVEPERFORMANCEOUTPUTS Export all descriptive conditions.
%   Tables, figures and the report are saved beside run-specific outputs.
arguments
    results (1, 1) struct
    outputDirectory (1, 1) string
end
report = results.performance;
for name = ["conditions", "byDirection", "baselineComparisons", ...
        "marginalComparisons", "extrema", "snrResponse"]
    writetable(report.(name), fullfile(outputDirectory, "performance_" + name + ".csv"));
end
plotDescriptivePerformance(report, outputDirectory);
writeReport(results, outputDirectory);
end

function writeReport(results, outputDirectory)
report = results.performance;
fileId = fopen(fullfile(outputDirectory, "performance_report.md"), "w");
if fileId < 0
    error("memsArray:ReportWriteError", "Cannot open descriptive report.");
end
cleanup = onCleanup(@() fclose(fileId));
fprintf(fileId, "# Descriptive acoustic-array performance\n\n");
fprintf(fileId, "Synthetic free-field source and independent Gaussian noise. These values are simulated, not measured hardware or leak performance. Every configured condition is retained.\n\n");
if isfield(results.metadata,"processingModel")
    fprintf(fileId,"Processing restriction: %s. Adding vertical coordinates does not demonstrate elevation localization.\n\n",results.metadata.processingModel);
end
fprintf(fileId, "Created %s; MATLAB %s; Git %s (%s). Reporting version: descriptive-v1.\n\n", ...
    string(results.metadata.createdUtc), results.metadata.matlabRelease, ...
    results.metadata.gitCommit, results.metadata.gitStatus);
fprintf(fileId, "Baseline: %s. Comparisons: %s.\n\n", ...
    report.baselineDefinition, report.comparisonMethod);
fprintf(fileId, "Positive detection differences mean improvement; positive error reductions mean lower error; positive runtime changes mean greater cost. Relative changes use 100*difference/baseline and are NaN for zero or unavailable baselines. Received-SNR differences are in dB; they are not beamforming gain.\n\n");
fprintf(fileId, "Thresholds remain detector operating parameters. Nominal operating points are retained alongside observed false-alarm probabilities. ROC tables, where available, show threshold tradeoffs. No design acceptance decision is made.\n\n");
fprintf(fileId, "Localization below pools H1 directions within each condition; performance_byDirection.csv separates repeated noise observations at each direction. Missing estimates are counted and excluded from numerical percentiles. performance_extrema.csv retains every tied extreme with its source seed/direction/trial where applicable. Untested conditions remain unknown.\n\n");
fprintf(fileId, "Timing: %s Total study runtime before export: %.4g s. Output writing and plotting are excluded.\n\n", ...
    results.metadata.reportingTimingDefinition, results.metadata.reportingTotalRuntime_s);
fprintf(fileId, "## Condition-level data\n\n");
fprintf(fileId, "| Detector | Geometry | N | Hz | Input SNR dB | Nominal Pfa | Pd [CI] | Pfa [CI] | All H1 min / median / p95 / max deg | Detected H1 min / median / p95 / max deg | Runtime s/observation |\n");
fprintf(fileId, "|---|---|---:|---:|---:|---:|---|---|---|---|---:|\n");
for k = 1:height(report.conditions)
    row = report.conditions(k, :);
    fprintf(fileId, "| %s | %s | %d | %g | %g | %.4g | %.4g [%.4g, %.4g] | %.4g [%.4g, %.4g] | %.4g / %.4g / %.4g / %.4g | %.4g / %.4g / %.4g / %.4g | %.4g |\n", ...
        row.detectorType, row.arrayShape, row.sensorCount, row.frequency_Hz, row.inputSNR_dB, row.nominalFalseAlarmProbability, ...
        row.detectionProbability, row.detectionLowerBound, row.detectionUpperBound, ...
        row.falseAlarmProbability, row.falseAlarmLowerBound, row.falseAlarmUpperBound, ...
        row.allMinError_deg, row.allMedianError_deg, row.allP95Error_deg, row.allMaxError_deg, ...
        row.detectedMinError_deg, row.detectedMedianError_deg, row.detectedP95Error_deg, ...
        row.detectedMaxError_deg, row.runtimePerObservation_s);
end
fprintf(fileId, "\n## Baseline differences\n\n");
fprintf(fileId, "| Detector | Geometry | Hz | SNR dB | N baseline -> current | Pd difference pp | Pd relative improvement %% | All-H1 p95 reduction deg | All-H1 p95 reduction %% | Received SNR difference dB |\n");
fprintf(fileId, "|---|---|---:|---:|---|---:|---:|---:|---:|---:|\n");
for k = 1:height(report.baselineComparisons)
    row = report.baselineComparisons(k, :);
    fprintf(fileId, "| %s | %s | %g | %g | %d -> %d | %.4g | %.4g | %.4g | %.4g | %.4g |\n", ...
        row.detectorType, row.arrayShape, row.frequency_Hz, row.inputSNR_dB, ...
        row.baselineSensorCount, row.sensorCount, row.detectionImprovement_pp, ...
        row.detectionRelativeImprovement_pct, row.allP95ErrorReduction_deg, ...
        row.allP95ErrorReduction_pct, row.receivedSNRDifference_dB);
end
fprintf(fileId, "\n## Interpretation limits\n\n");
fprintf(fileId, "Confidence intervals quantify Monte Carlo sampling uncertainty, not physical-model uncertainty. Differences have no paired inference or confidence intervals. Direction-specific H0 estimates are unavailable because noise-only observations have no true source direction. Known detector frequency and ideal independent noise may favor methods differently from a real environment. Strongest-bin localization can choose a noise frequency even when a known-frequency detector detects the tone. No thresholds, seeds, tolerances, or physical parameters were tuned to obtain favorable outcomes.\n");
end
