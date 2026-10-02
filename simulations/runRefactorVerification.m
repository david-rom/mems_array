function runRefactorVerification(mode)
%RUNREFACTORVERIFICATION Capture or compare bounded numerical references.
arguments
    mode (1, 1) string {mustBeMember(mode, ["capture", "compare"])}
end
root = string(fileparts(fileparts(mfilename("fullpath"))));
addpath(fullfile(root, "src"), fullfile(root, "config"));
audit = fullfile(root, "results", "refactor_validation");
if ~isfolder(audit), mkdir(audit); end
diary(fullfile(audit, mode + ".log"));
referencePath = fullfile(audit, "reference.mat");
if mode == "capture"
    if isfile(referencePath)
        error("memsArray:ReferenceAlreadyExists", "Preserve the existing numerical reference.");
    end
    detectionCfg = detectionStudyConfig("smoke");
    detectionCfg.output.directory = fullfile("results", "refactor_validation", "detection");
    designCfg = designStudyConfig();
    designCfg.signal.frequencies_Hz = 10e3;
    designCfg.source.azimuths_deg = [0, 180];
    designCfg.monteCarlo.noiseRealizationsPerAzimuth = 2;
    designCfg.execution.resumeFromCheckpoints = false;
    designCfg.output.directory = fullfile("results", "refactor_validation", "design");
    customerCfg = customerBenchmarkConfig();
    reference.detection = runDetectionStudy(detectionCfg);
    reference.design = runDesignStudy(designCfg);
    reference.customer = runCustomerBenchmark(customerCfg);
    save(referencePath, "reference", "-v7.3");
    fprintf("Pre-refactor reference captured.\n");
else
    saved = load(referencePath, "reference");
    reference = saved.reference;
    actual.detection = runDetectionStudy(reference.detection.configuration);
    actual.design = runDesignStudy(reference.design.configuration);
    actual.customer = runCustomerBenchmark(reference.customer.configuration);
    for name = ["detection", "design", "customer"]
        expected = stripNonNumerical(reference.(name));
        observed = stripNonNumerical(actual.(name));
        assert(isequaln(expected, observed), "Numerical behavior changed for " + name);
        fprintf("%s: every existing scientific value is exactly unchanged.\n", name);
    end
    save(fullfile(audit, "after.mat"), "actual", "-v7.3");
    checks = runtests(fullfile(root, "tests"), IncludeSubfolders=true);
    save(fullfile(audit, "correctness_checks.mat"), "checks");
    assertSuccess(checks);
    fprintf("Correctness checks: %d total, %d failures, %d incomplete.\n", ...
        numel(checks), sum([checks.Failed]), sum([checks.Incomplete]));
    files = [dir(fullfile(root, "src", "*.m")); dir(fullfile(root, "config", "*.m")); ...
        dir(fullfile(root, "tests", "*.m")); dir(fullfile(root, "simulations", "*.m"))];
    analyzer = cell(numel(files), 1);
    for k = 1:numel(files)
        analyzer{k} = checkcode(fullfile(files(k).folder, files(k).name), "-id");
        if ~isempty(analyzer{k})
            fprintf("Code Analyzer %s: %d findings\n", files(k).name, numel(analyzer{k}));
            disp(analyzer{k});
        end
    end
    save(fullfile(audit, "code_analyzer.mat"), "files", "analyzer");
    fprintf("Code Analyzer total findings: %d\n", sum(cellfun(@numel, analyzer)));
    fprintf("Refactor verification completed.\n");
end
diary off;
end

function value = stripNonNumerical(value)
% Ignore timing/provenance only. Every existing scientific field is compared.
if isstruct(value)
    fields = string(fieldnames(value));
    for name = fields.'
        if contains(lower(name), "runtime") || name == "metadata"
            value = rmfield(value, name);
        else
            for k = 1:numel(value)
                value(k).(name) = stripNonNumerical(value(k).(name));
            end
        end
    end
elseif istable(value)
    names = string(value.Properties.VariableNames);
    value = removevars(value, names(contains(lower(names), "runtime")));
end
end
