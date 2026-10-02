function runStackedGeometryVerification()
%RUNSTACKEDGEOMETRYVERIFICATION Geometry checks, planar regression and 3D figures.
root=string(fileparts(fileparts(mfilename("fullpath"))));
addpath(fullfile(root,"src"),fullfile(root,"config"));
audit=fullfile(root,"results","stacked_geometry_validation");
output=fullfile(root,"results","stacked_geometry");
if ~isfolder(audit), mkdir(audit); end
if ~isfolder(output), mkdir(output); end
diary(fullfile(audit,"verification.log"));
cleanup=onCleanup(@()diary("off"));
focused=runtests(fullfile(root,"tests","TestStackedCircularGeometry.m"));
save(fullfile(audit,"focused_checks.mat"),"focused");
assertSuccess(focused);
checks=runtests(fullfile(root,"tests"),IncludeSubfolders=true);
save(fullfile(audit,"correctness_checks.mat"),"checks");
assertSuccess(checks);
fprintf("Internal correctness checks: %d total, %d failures, %d incomplete.\n",numel(checks),sum([checks.Failed]),sum([checks.Incomplete]));
files=[dir(fullfile(root,"src","*.m"));dir(fullfile(root,"config","*.m")); ...
    dir(fullfile(root,"tests","*.m"));dir(fullfile(root,"simulations","*.m"))];
analyzer=cell(numel(files),1);
for k=1:numel(files)
    analyzer{k}=checkcode(fullfile(files(k).folder,files(k).name),"-id");
    for j=1:numel(analyzer{k})
        fprintf("Code Analyzer %s:%d %s\n",files(k).name,analyzer{k}(j).line,analyzer{k}(j).message);
    end
end
save(fullfile(audit,"code_analyzer.mat"),"files","analyzer");
assert(sum(cellfun(@numel,analyzer))==0,"Resolve Code Analyzer findings.");
fprintf("Code Analyzer: zero findings.\n");
example=stackedCircularArrayConfig();
cases=cell(3,1);
caseNames=["aligned","staggered","uneven"];
for k=1:3
    array=example;
    if k==1, array.stackedCircular.arrangement="aligned";
    elseif k==2, array.stackedCircular.arrangement="staggered";
    else
        array.numSensors=10; array.stackedCircular.numRings=3;
        array.stackedCircular.axialSeparation_m=0.015;
    end
    [~,g]=generateConfiguredArrayGeometry(array,array.numSensors,"stacked-circular");
    caseDirectory=fullfile(output,caseNames(k));
    if ~isfolder(caseDirectory), mkdir(caseDirectory); end
    geometrySummary=writeGeometryOutputs({g},caseDirectory);
    metadata=createRunMetadata(root);
    save(fullfile(caseDirectory,"geometry_results.mat"),"g","array","metadata","geometrySummary");
    cases{k}=g;
    disp(geometrySummary);
end
% An unchanged old smoke configuration checks exact planar scientific behavior.
old=load(fullfile(root,"results","power_accounting","smoke","detection_study_results.mat"),"results");
expected=old.results;
actual=runDetectionStudy(expected.configuration);
for name=["calibrationTrials","trials","summary","roc","pdVsSnr","localization","minimumSnr","snrResponse","falseAlarmResolution","performance"]
    assert(isequaln(stripTiming(expected.(name)),stripTiming(actual.(name))),"Planar numerical behavior changed: "+name);
end
assert(isequaln(expected.powerAccounting.trials,actual.powerAccounting.trials));
assert(isequaln(expected.powerAccounting.summary,actual.powerAccounting.summary));
fprintf("Planar detector statistics, operating results and component powers exactly unchanged; timings excluded.\n");
% A small stack execution demonstrates supported processing, not a performance
% comparison or elevation-localization experiment.
cfg=detectionStudyConfig("smoke");
cfg.array.shapes="stacked-circular"; cfg.array.sensorCounts=16;
cfg.array.stackedCircular=example.stackedCircular;
cfg.array.cylindricalConstraints=example.cylindricalConstraints;
cfg.noise.inputSNR_dB=[-35,-20];
cfg.monteCarlo.numCalibrationH0Trials=20;
cfg.monteCarlo.numEvaluationH0Trials=20;
cfg.monteCarlo.numH1TrialsPerCondition=8;
cfg.output.directory=fullfile("results","stacked_geometry","azimuth_only_smoke");
results=runDetectionStudy(cfg);
writeDetectionStudyOutputs(results,root);
save(fullfile(audit,"verification_results.mat"),"results","actual","cases","-v7.3");
fprintf("Stacked geometry verification completed; processing remains azimuth-only.\n");
end

function value=stripTiming(value)
if isstruct(value)
    names=string(fieldnames(value));
    for name=names.', value.(name)=stripTiming(value.(name)); end
elseif istable(value)
    names=string(value.Properties.VariableNames);
    value=removevars(value,names(contains(lower(names),"runtime")));
end
end
