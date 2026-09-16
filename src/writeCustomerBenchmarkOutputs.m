function outputDirectory = writeCustomerBenchmarkOutputs(results, projectRoot)
%WRITECUSTOMERBENCHMARKOUTPUTS Save benchmark data, figures, and summary.
%   RESULTS must come from runCustomerBenchmark. PROJECTROOT anchors the
%   configured relative output path. The returned path is the output folder.

arguments
    results (1, 1) struct
    projectRoot (1, 1) string
end

cfg = results.configuration;
outputDirectory = resolveProjectPath(projectRoot, cfg.output.directory);
if ~isfolder(outputDirectory)
    mkdir(outputDirectory);
end

save(fullfile(outputDirectory, "customer_acceptance_results.mat"), ...
    "results");
writetable(results.summary, fullfile(outputDirectory, ...
    "sensor_count_summary.csv"));
writetable(results.physicalChecks, fullfile(outputDirectory, ...
    "physical_sampling_checks.csv"));

figures = createCustomerBenchmarkFigures(results);
figureNames = struct( ...
    geometry="array_geometry.png", ...
    scan="azimuth_scan.png", ...
    error="azimuth_error_by_count.png", ...
    detection="detection_rate_by_count.png");
figureFields = fieldnames(figures);
for figureIdx = 1:numel(figureFields)
    fieldName = figureFields{figureIdx};
    exportgraphics(figures.(fieldName), ...
        fullfile(outputDirectory, figureNames.(fieldName)), ...
        "Resolution", 180);
    close(figures.(fieldName));
end

printSummary(results, outputDirectory);
end

function printSummary(results, outputDirectory)
cfg = results.configuration;
fprintf("\nCustomer-requirements benchmark\n");
fprintf("Medium: %s, c = %.1f m/s, reference pressure = %.3g Pa\n", ...
    cfg.environment.mediumName, cfg.environment.speedOfSound_mps, ...
    cfg.environment.referencePressure_Pa);
fprintf("Array: %s, maximum diameter = %.3f mm\n", ...
    cfg.array.shape, 1e3 * cfg.array.maxDiameter_m);
fprintf("Sample rate: %.0f Hz; source level: %.1f dB SPL\n", ...
    cfg.sampling.sampleRate_Hz, cfg.signal.sourceLevel_dBSPL);
fprintf("Frequencies evaluated: %s Hz\n", ...
    strjoin(string(cfg.signal.validationFrequencies_Hz), ", "));
disp(results.summary);

numAliasingCases = sum(results.physicalChecks.likelySpatialAliasing);
numSmallApertureCases = sum(results.physicalChecks.insufficientAperture);
fprintf("Likely spatial-aliasing cases: %d of %d.\n", ...
    numAliasingCases, height(results.physicalChecks));
fprintf("Insufficient-aperture cases: %d of %d.\n", ...
    numSmallApertureCases, height(results.physicalChecks));
fprintf("Sensor counts and diameter are implemented. Frequency coverage, " + ...
    "40 dB SPL detection, +/-15 deg localization, and 133 dB hardware " + ...
    "dynamic range remain partially implemented or unresolved.\n");
fprintf("Results written to: %s\n", outputDirectory);
end
