function writeDesignStudyOutputs(results, projectRoot)
%WRITEDESIGNSTUDYOUTPUTS Save study tables, figures, MAT data, and report.

arguments
    results (1, 1) struct
    projectRoot (1, 1) string
end

cfg = results.configuration;
outputDirectory = resolveProjectPath(projectRoot, cfg.output.directory);
if ~isfolder(outputDirectory)
    mkdir(outputDirectory);
end

writetable(results.trials, fullfile(outputDirectory, ...
    "design_study_trials.csv"));
writetable(results.summary, fullfile(outputDirectory, ...
    "design_study_summary.csv"));
writetable(results.marginalReturns, fullfile(outputDirectory, ...
    "design_study_marginal_returns.csv"));
save(fullfile(outputDirectory, "design_study_results.mat"), ...
    "results", "cfg", "-v7.3");

plotDesignStudyResults(results, outputDirectory);
writeDescriptivePerformanceOutputs(results, outputDirectory);
end
