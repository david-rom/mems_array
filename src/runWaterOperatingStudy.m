function study = runWaterOperatingStudy(cfg,directory)
%RUNWATEROPERATINGSTUDY Deterministic gate atlas + fixed-noise level curves.
% Prespecified DAS reference, no hyperparameter or gate selection. Each level
% shares noise within a case (paired curves); H0 calibration/evaluation and
% H1 use independent seeds. Separate cases/replicates use disjoint seeds.
arguments
    cfg (1,1) struct
    directory (1,1) string
end
atlasPlan=createWaterOperatingPlan(cfg,"atlas"); sweepPlan=createWaterOperatingPlan(cfg,"sweep");
root=string(fileparts(fileparts(mfilename("fullpath"))));
if strlength(directory)==0, error("memsArray:OperatingDirectoryRequired","Choose an output directory."); end
directory=string(resolveProjectPath(root,directory));
[sourceSnapshot,planHash]=snapshot(root,cfg);
if ~isfolder(directory), mkdir(directory); end
file=fullfile(directory,"prespecified_plan.mat");
if isfile(file)
    previous=load(file,"planHash");
    if previous.planHash~=planHash, error("memsArray:IncompatibleOperatingPlan","Source/config changed; use a fresh directory."); end
else
    metadata=createRunMetadata(root); metadata.processingVersion="water-operating-v1";
    save(file,"cfg","atlasPlan","sweepPlan","sourceSnapshot","planHash","metadata");
end
writetable(atlasPlan,fullfile(directory,"atlas_plan.csv"));
writetable(sweepPlan,fullfile(directory,"sweep_plan.csv"));
atlasFolder=fullfile(directory,"atlas"); if ~isfolder(atlasFolder), mkdir(atlasFolder); end
sweepFolder=fullfile(directory,"sweep"); if ~isfolder(sweepFolder), mkdir(sweepFolder); end
atlasRows=cell(height(atlasPlan),1);
for k=1:height(atlasPlan)
    identity=atlasPlan(k,:); file=fullfile(atlasFolder,compose("case_%04d.mat",k));
    if isfile(file)
        old=checkpoint(file,planHash,identity); diagnostic=old.diagnostic;
    else
        signal=createWaterOperatingSignals(cfg,identity); diagnostic=signal.diagnostics;
        % Preserve analytic coefficients/path delays without large waveforms.
        save(file,"signal","diagnostic","identity","planHash");
    end
    atlasRows{k}=[repmat(identity,height(diagnostic),1),diagnostic];
    if mod(k,12)==0 || k==height(atlasPlan), fprintf("Timing atlas %d/%d\n",k,height(atlasPlan)); end
end
atlas=vertcat(atlasRows{:}); writetable(atlas,fullfile(directory,"gate_timing_atlas.csv"));
rows=cell(height(sweepPlan),1);
for k=1:height(sweepPlan)
    identity=sweepPlan(k,:); file=fullfile(sweepFolder,compose("case_%04d.mat",k));
    if isfile(file)
        old=checkpoint(file,planHash,identity); summary=old.summary;
    else
        signal=createWaterOperatingSignals(cfg,identity);
        [summary,results,noise]=sweepCase(cfg,identity,signal);
        save(file,"signal","summary","results","noise","identity","planHash");
    end
    rows{k}=summary;
    fprintf("Operating sweep %d/%d: %s %s burst %.1f ms gate %.1f ms replicate %d\n", ...
        k,height(sweepPlan),identity.configurationId,identity.conditionId, ...
        identity.burstDuration_s*1000,identity.gateDuration_s*1000,identity.noiseReplicateId);
end
study.summary=vertcat(rows{:}); study.atlas=atlas; study.cfg=cfg;
study.limits=summarizeWaterOperatingLimits(study.summary,cfg);
study.planHash=planHash; study.outputDirectory=directory;
writetable(study.summary,fullfile(directory,"operating_summary.csv"));
writetable(study.limits,fullfile(directory,"operating_limits.csv"));
save(fullfile(directory,"completed_water_operating.mat"),"study");
end

function [summary,results,noise]=sweepCase(cfg,identity,signal)
local=signal.cfg; local.observation.durations_s=identity.gateDuration_s;
local.noise.inputSNR_dB=20*log10(cfg.operating.referenceSourceRmsAt1m_Pa/cfg.operating.noiseRms_Pa);
directions=signal.directions;
truthIndex=repelem((1:numel(directions.azimuths_deg)).',cfg.operating.numH1PerDirection);
count=[cfg.monteCarlo.numCalibrationH0,cfg.monteCarlo.numEvaluationH0,numel(truthIndex)];
noise=cell(1,3); seeds=[identity.calibrationSeed,identity.evaluationH0Seed,identity.h1NoiseSeed];
for j=1:3
    noise{j}=drawWaterProjectedNoise(local,signal.geometry.sensorPositions_m,identity.frequency_Hz, ...
        identity.gateDuration_s,signal.stage,signal.hardware,cfg.operating.noiseRms_Pa,count(j),seeds(j));
end
candidate=struct(method="delay-and-sum",id="delay-and-sum");
processor=createWaterOptimizedProcessor(local,signal.geometry,identity.frequency_Hz,candidate,ones(signal.geometry.sensorCount,2));
calibration=scanWaterOptimizedProcessor(noise{1},processor,cfg.comparison.batchSize);
h0=scanWaterOptimizedProcessor(noise{2},processor,cfg.comparison.batchSize);
threshold=calculateEmpiricalPercentile(calibration,1-cfg.detection.falseAlarmProbability);
data.directions=directions; data.truthIndex=truthIndex; data.stage=signal.stage;
levels=cfg.operating.sourceReferenceSNRs_dB; rows=cell(numel(levels),1); results=rows;
for level=1:numel(levels)
    sourceRms=cfg.operating.noiseRms_Pa*10^(levels(level)/20);
    gain=sourceRms/cfg.operating.referenceSourceRmsAt1m_Pa;
    data.observations_Pa=signal.cleanCoefficients_Pa(:,truthIndex)*gain+noise{3};
    local.noise.inputSNR_dB=levels(level);
    result=evaluateWaterOptimizedMethod(local,data,processor,true);
    detected=result.trials.statistic>threshold;
    result.trials.detected=detected; result.trials.jointSuccess=detected & result.trials.bothAxisSuccess;
    row=result.summary; row.threshold=threshold; row.numEvaluationH0=numel(h0);
    row.pd=mean(detected); row.pfa=mean(h0>threshold); row.jointRate=mean(result.trials.jointSuccess);
    [row.pdLower95,row.pdUpper95]=calculateWilsonInterval(sum(detected),numel(detected));
    [row.pfaLower95,row.pfaUpper95]=calculateWilsonInterval(sum(h0>threshold),numel(h0));
    [row.jointRateLower95,row.jointRateUpper95]=calculateWilsonInterval(sum(result.trials.jointSuccess),numel(detected));
    row.sourceReferenceSNR_dB=levels(level); row.sourceRmsAt1m_Pa=sourceRms;
    row.fixedNoiseRms_Pa=cfg.operating.noiseRms_Pa; row.sourceAmplitudeGain=gain;
    row.numCalibrationH0=numel(calibration);
    row.cleanDirectionFraction=mean(signal.diagnostics.fullyCleanGate);
    row.minimumCleanPrefixCycles=min(signal.diagnostics.cleanPrefixCycles);
    row.minimumDirectSampleFraction=min(signal.diagnostics.anyDirectSampleFraction);
    row.maximumReflectedSampleFraction=max(signal.diagnostics.reflectedSampleFraction);
    row.caseGroupIndex=ceil(identity.caseIndex/numel(cfg.operating.noiseReplicateIds));
    rows{level}=[identity,row];
    result.summary=row; result.calibrationStatistics=calibration; result.evaluationH0Statistics=h0;
    results{level}=result;
end
summary=vertcat(rows{:});
end

function old=checkpoint(file,hash,identity)
old=load(file);
if old.planHash~=hash || ~isequal(old.identity,identity)
    error("memsArray:IncompatibleOperatingCheckpoint","Checkpoint source/config/identity differs.");
end
end

function [sources,hash]=snapshot(root,cfg)
files=[dir(fullfile(root,"src","*.m"));dir(fullfile(root,"config","*.m"))];
sources=cell(numel(files),2); digest=java.security.MessageDigest.getInstance('SHA-256');
digest.update(typecast(uint8(unicode2native(jsonencode(cfg),'UTF-8')),'int8'));
for k=1:numel(files)
    name=erase(string(fullfile(files(k).folder,files(k).name)),root);
    content=string(fileread(fullfile(files(k).folder,files(k).name))); sources(k,:)={name,content};
    digest.update(typecast(uint8(unicode2native(char(name+newline+content+newline),'UTF-8')),'int8'));
end
hash=lower(string(reshape(dec2hex(typecast(int8(digest.digest()),'uint8'),2).',1,[])));
end
