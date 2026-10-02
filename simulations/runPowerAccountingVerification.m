function runPowerAccountingVerification()
%RUNPOWERACCOUNTINGVERIFICATION Reproduce existing smoke data with additive powers.
root = string(fileparts(fileparts(mfilename("fullpath"))));
addpath(fullfile(root,"src"),fullfile(root,"config"));
audit = fullfile(root,"results","power_accounting_validation");
if ~isfolder(audit), mkdir(audit); end
diary(fullfile(audit,"verification.log"));
cleanup = onCleanup(@() diary("off"));
checks = runtests(fullfile(root,"tests"),IncludeSubfolders=true);
save(fullfile(audit,"correctness_checks.mat"),"checks");
assertSuccess(checks);
fprintf("Internal correctness checks: %d total, %d failures, %d incomplete.\n", ...
    numel(checks),sum([checks.Failed]),sum([checks.Incomplete]));
files = [dir(fullfile(root,"src","*.m"));dir(fullfile(root,"config","*.m")); ...
    dir(fullfile(root,"tests","*.m"));dir(fullfile(root,"simulations","*.m"))];
analyzer = cell(numel(files),1);
for k = 1:numel(files)
    analyzer{k} = checkcode(fullfile(files(k).folder,files(k).name),"-id");
    if ~isempty(analyzer{k})
        fprintf("Code Analyzer %s\n",files(k).name); disp(analyzer{k});
    end
end
save(fullfile(audit,"code_analyzer.mat"),"files","analyzer");
fprintf("Code Analyzer findings: %d\n",sum(cellfun(@numel,analyzer)));
old = load(fullfile(root,"results","refactor_validation","after.mat"),"actual");
expected = old.actual.detection;
cfg = expected.configuration;
cfg.output.directory = fullfile("results","power_accounting","smoke");
results = runDetectionStudy(cfg);
for name = ["calibrationTrials","trials","summary","roc","pdVsSnr","localization","snrResponse","minimumSnr","falseAlarmResolution","performance"]
    assert(isequaln(stripTiming(expected.(name)),stripTiming(results.(name))), ...
        "Existing scientific field changed: " + name);
end
fprintf("Existing detection scientific fields exactly unchanged; timings excluded.\n");
% Repeat a small independent execution, without rerunning the full experiment.
repeatCfg = cfg;
repeatCfg.array.sensorCounts = 4;
repeatCfg.noise.inputSNR_dB = [-35,-10];
repeatCfg.monteCarlo.numCalibrationH0Trials = 8;
repeatCfg.monteCarlo.numEvaluationH0Trials = 8;
repeatCfg.monteCarlo.numH1TrialsPerCondition = 8;
a = runDetectionStudy(repeatCfg); b = runDetectionStudy(repeatCfg);
assert(isequaln(a.powerAccounting.trials,b.powerAccounting.trials));
assert(isequaln(a.powerAccounting.summary,b.powerAccounting.summary));
fprintf("Repeated small-run powers, gains, summaries and extrema exactly reproducible.\n");
writeDetectionStudyOutputs(results,root);
save(fullfile(audit,"verification_results.mat"),"results","-v7.3");
pooled = results.powerAccounting.summary;
pooled = pooled(pooled.variationScope == "fixed-direction-mixture" & ...
    pooled.method == "beamformed-target" & ismember(pooled.metric, ...
    ["snr_dB","gainVsReferenceSameBandwidth_dB","gainVsUnsteeredTarget_dB"]),:);
disp(pooled(:,["sensorCount","inputSNR_dB","metric","finiteMean","meanCiLower","meanCiUpper","minimum","maximum"]));
fprintf("Power accounting verification and exports completed.\n");
end

function value = stripTiming(value)
if isstruct(value)
    names = string(fieldnames(value));
    for name = names.'
        value.(name) = stripTiming(value.(name));
    end
elseif istable(value)
    names = string(value.Properties.VariableNames);
    value = removevars(value,names(contains(lower(names),"runtime")));
end
end
