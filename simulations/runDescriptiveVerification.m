% Reproducible verification; scientific output contains no design decisions.
projectRoot = string(fileparts(fileparts(mfilename("fullpath"))));
cd(projectRoot);
addpath("config", "src");
auditDirectory = fullfile(projectRoot, "results", "descriptive_verification");
if ~isfolder(auditDirectory), mkdir(auditDirectory); end
diary(fullfile(auditDirectory, "verification.log"));
fprintf("Reporting verification started %s\n", string(datetime("now", TimeZone="UTC")));
testResults = runtests("tests", IncludeSubfolders=true);
save(fullfile(auditDirectory, "correctness_checks.mat"), "testResults");
assertSuccess(testResults);
files = ["src/summarizeDescriptivePerformance.m", "src/writeDescriptivePerformanceOutputs.m", ...
    "src/runDetectionStudy.m", "src/writeDetectionStudyOutputs.m", ...
    "src/runDesignStudy.m", "src/writeDesignStudyOutputs.m", ...
    "config/detectionStudyConfig.m", "config/designStudyConfig.m", ...
    "tests/TestDescriptivePerformance.m"];
analyzer = cell(numel(files), 1);
for k = 1:numel(files)
    analyzer{k} = checkcode(files(k), "-id");
    fprintf("Code Analyzer %s: %d findings\n", files(k), numel(analyzer{k}));
    disp(analyzer{k});
end
save(fullfile(auditDirectory, "code_analyzer.mat"), "files", "analyzer");
cfg = detectionStudyConfig("smoke");
results = runDetectionStudy(cfg);
writeDetectionStudyOutputs(results, projectRoot);
firstPerformance = results.performance;
repeated = runDetectionStudy(cfg);
assert(isequaln(results.trials, repeated.trials), "Detection trial repeatability changed.");
assert(isequaln(removevars(firstPerformance.conditions, ["runtimePerObservation_s", "conditionRuntime_s"]), ...
    removevars(repeated.performance.conditions, ["runtimePerObservation_s", "conditionRuntime_s"])), ...
    "Detection summaries changed.");
designCfg = designStudyConfig();
designCfg.signal.frequencies_Hz = 10e3;
designCfg.source.azimuths_deg = [0, 180];
designCfg.monteCarlo.noiseRealizationsPerAzimuth = 2;
designCfg.execution.resumeFromCheckpoints = false;
designCfg.output.directory = fullfile("results", "descriptive_design", "reporting_smoke");
designResults = runDesignStudy(designCfg);
writeDesignStudyOutputs(designResults, projectRoot);
fprintf("Completed descriptive verification; total detection H0/H1 rows %d, design H1 rows %d.\n", height(results.trials), height(designResults.trials));
diary off;
