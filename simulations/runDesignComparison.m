%RUNDESIGNCOMPARISON Run and save the bounded comparative design study.

simulationDirectory = fileparts(mfilename("fullpath"));
projectRoot = fileparts(simulationDirectory);
addpath(fullfile(projectRoot, "config"), fullfile(projectRoot, "src"));

cfg = designStudyConfig();
results = runDesignStudy(cfg);
writeDesignStudyOutputs(results, string(projectRoot));

fprintf("Design study complete: %d trials, %d summary rows.\n", ...
    height(results.trials), height(results.summary));
if isfinite(results.metadata.fullMatrixWallClockRuntime_s)
    fprintf("Observed full-matrix wall-clock runtime: %.1f s.\n", ...
        results.metadata.fullMatrixWallClockRuntime_s);
end
fprintf("Current invocation runtime: %.1f s (%d checkpoints loaded).\n", ...
    results.metadata.currentInvocationRuntime_s, ...
    results.metadata.numLoadedCheckpoints);
fprintf("Outputs written to: %s\n", ...
    fullfile(projectRoot, cfg.output.directory));
