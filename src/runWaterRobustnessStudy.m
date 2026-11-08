function study = runWaterRobustnessStudy(cfg, directory)
%RUNWATERROBUSTNESSSTUDY Resumable opt-in paired burst/reflection comparison.
% Legacy studies/results are not read or modified. Exact source/config hash
% is required to resume. Per-block MAT records retain trials and seeds.
arguments
    cfg (1,1) struct
    directory (1,1) string
end
preview = validateWaterRobustnessConfig(cfg);
if strlength(directory)==0, error("memsArray:RobustnessOutputRequired","Choose an explicit output directory."); end
root = string(fileparts(fileparts(mfilename("fullpath"))));
directory = string(resolveProjectPath(root,directory));
[sourceSnapshot,planHash] = snapshot(root,cfg);
if ~isfolder(directory), mkdir(directory); end
planFile = fullfile(directory,"prespecified_plan.mat");
if isfile(planFile)
    prior = load(planFile,"planHash");
    if prior.planHash~=planHash
        error("memsArray:IncompatibleRobustnessPlan","Source/config changed: use a fresh output directory.");
    end
else
    metadata = createRunMetadata(root);
    metadata.processingVersion = "water-robustness-v1";
    save(planFile,"cfg","preview","sourceSnapshot","planHash","metadata");
end
checkpointDirectory = fullfile(directory,"checkpoints");
if ~isfolder(checkpointDirectory), mkdir(checkpointDirectory); end
rows = cell(preview.numBlocks,1); blockIndex = 0;
for id = cfg.array.configurations
    for f = cfg.signal.frequencies_Hz
        for duration = cfg.observation.durations_s
            for snr = cfg.noise.inputSNR_dB
                for s = 1:numel(cfg.scenarios)
                    for hardware = 1:cfg.monteCarlo.numHardwareRealizations
                        blockIndex = blockIndex+1;
                        rows{blockIndex} = table(blockIndex,id,f,duration,snr,string(cfg.scenarios(s).id),s,hardware, ...
                            cfg.random.seed+3*(blockIndex-1), ...
                            VariableNames=["blockIndex","configurationId","frequency_Hz","duration_s", ...
                            "inputSNR_dB","scenarioId","scenarioIndex","hardwareRealization","calibrationSeed"]);
                    end
                end
            end
        end
    end
end
manifest = vertcat(rows{:}); writetable(manifest,fullfile(directory,"planned_conditions.csv"));
summaryRows = rows; directionRows = rows; pathRows = rows; pairedRows = rows; modeRows = rows;
for index = 1:height(manifest)
    identity = manifest(index,:); checkpoint = fullfile(checkpointDirectory,compose("block_%05d.mat",index));
    if isfile(checkpoint)
        saved = load(checkpoint,"block","planHash");
        if saved.planHash~=planHash, error("memsArray:IncompatibleRobustnessCheckpoint","Checkpoint hash mismatch."); end
        block = saved.block;
    else
        geometry = createWaterRobustnessGeometry(cfg,identity.configurationId);
        block = runWaterRobustnessBlock(cfg,geometry,identity.frequency_Hz,identity.duration_s, ...
            identity.inputSNR_dB,cfg.scenarios(identity.scenarioIndex),identity.hardwareRealization,identity.calibrationSeed);
        temporary = string(tempname(checkpointDirectory))+".mat";
        save(temporary,"block","planHash"); movefile(temporary,checkpoint,"f");
    end
    summaryRows{index} = attach(identity,block.summary);
    directionRows{index} = attach(identity,block.directionSummary);
    pathRows{index} = attach(identity,block.pathDiagnostics);
    pairedRows{index} = attach(identity,block.pairedComparisons);
    modeRows{index} = attach(identity,block.modeDiagnostics);
    fprintf("Water robustness %d/%d: %s %s %.0f Hz %.3g s %+.0f dB\n", ...
        index,height(manifest),identity.configurationId,identity.scenarioId,identity.frequency_Hz,identity.duration_s,identity.inputSNR_dB);
end
study.summary = vertcat(summaryRows{:}); study.directionSummary = vertcat(directionRows{:});
study.pathDiagnostics = vertcat(pathRows{:}); study.pairedComparisons = vertcat(pairedRows{:});
study.modeDiagnostics = vertcat(modeRows{:}); study.manifest = manifest;
study.cfg = cfg; study.planHash = planHash; study.preview = preview;
study.outputDirectory = directory;
writetable(study.summary,fullfile(directory,"summary.csv"));
writetable(study.directionSummary,fullfile(directory,"direction_summary.csv"));
writetable(study.pathDiagnostics,fullfile(directory,"path_diagnostics.csv"));
if ~isempty(study.pairedComparisons), writetable(study.pairedComparisons,fullfile(directory,"paired_comparisons.csv")); end
if ~isempty(study.modeDiagnostics), writetable(study.modeDiagnostics,fullfile(directory,"ring_mode_diagnostics.csv")); end
save(fullfile(directory,"completed_water_robustness.mat"),"study");
end

function result = attach(identity,values)
if isempty(values), result=table; return; end
result = [repmat(identity,height(values),1),values];
end

function [sources,hash] = snapshot(root,cfg)
files = [dir(fullfile(root,"src","*.m"));dir(fullfile(root,"config","*.m"))];
sources = cell(numel(files),2);
digest = java.security.MessageDigest.getInstance('SHA-256');
digest.update(typecast(uint8(unicode2native(jsonencode(cfg),'UTF-8')),'int8'));
for k = 1:numel(files)
    name = erase(string(fullfile(files(k).folder,files(k).name)),root);
    content = string(fileread(fullfile(files(k).folder,files(k).name)));
    sources(k,:) = {name,content};
    digest.update(typecast(uint8(unicode2native(char(name+newline+content+newline),'UTF-8')),'int8'));
end
hash = lower(string(reshape(dec2hex(typecast(int8(digest.digest()),'uint8'),2).',1,[])));
end
