function results = runArrayComparisonStudy(cfg, callbacks)
%RUNARRAYCOMPARISONSTUDY Serial, deterministic, resumable matched 3D matrix.
%   Checkpoint identity includes scientific configuration, algorithm version
%   and source/config text. Incompatible checkpoints error rather than merge.
%   Output is project-relative (or an explicitly supplied absolute directory).
arguments
    cfg (1,1) struct
    callbacks (1,1) struct = struct()
end
directions = validateArrayComparisonConfig(cfg);
projectRoot = string(fileparts(fileparts(mfilename("fullpath"))));
algorithmVersion = "array-comparison-3d-v1";
sourceSnapshot = readSourceSnapshot(projectRoot);
scientificCfg = rmfield(cfg,["output","execution"]);
blockIdentities = createBlockIdentities(cfg);
numBlocks = height(blockIdentities);
numH1 = numel(directions.azimuths_deg)*cfg.monteCarlo.numH1TrialsPerDirection;
stride = max([cfg.monteCarlo.numCalibrationH0Trials,cfg.monteCarlo.numEvaluationH0Trials,numH1])+1;
if cfg.random.seed+3*stride*numBlocks>double(intmax("uint32"))
    error("memsArray:ComparisonSeedRangeExceeded","Matrix exceeds the uint32 private-stream seed range.");
end
% Check all geometries before creating result directories.
for id=cfg.comparison.configurations
    for count=cfg.array.sensorCounts
        createComparisonGeometry(cfg,id,count);
    end
end
outputDirectory = fullfile(projectRoot,cfg.output.directory);
% fullfile does not reliably replace the root with an absolute Windows path.
if startsWith(string(cfg.output.directory),["/","\"]) || ~isempty(regexp(char(cfg.output.directory),'^[A-Za-z]:[\\/]','once'))
    outputDirectory = string(cfg.output.directory);
end
checkpointDirectory = fullfile(outputDirectory,"checkpoints");
if ~isfolder(checkpointDirectory), mkdir(checkpointDirectory); end
fprintf("3D comparison: %d blocks, %d H1 directions, %d H1 trials per block; serial execution.\n",numBlocks,numel(directions.azimuths_deg),numH1);
if cfg.monteCarlo.numEvaluationH0Trials*cfg.analysis.falseAlarmProbability<cfg.analysis.minimumExpectedFalseAlarms
    fprintf("Small H0 count: smoke false-alarm estimates have coarse resolution.\n");
end
blocks = cell(numBlocks,1); reused = false(numBlocks,1);
invocationTimer = tic; completedNew = 0; newRuntime_s = 0;
for blockIdx=1:numBlocks
    event=struct(phase="running",blockIndex=blockIdx,numBlocks=numBlocks,withinBlockFraction=0,...
        fractionComplete=(blockIdx-1)/numBlocks,message="Starting block "+blockIdx+" of "+numBlocks);
    notifyArrayComparisonProgress(callbacks,event);
    identity = blockIdentities(blockIdx,:);
    checkpointPath = fullfile(checkpointDirectory,sprintf("block_%05d.mat",blockIdx));
    key = struct(configuration=scientificCfg,identity=identity,algorithmVersion=algorithmVersion,sourceSnapshot={sourceSnapshot});
    if isfile(checkpointPath) && cfg.execution.resumeFromCheckpoints
        saved = load(checkpointPath,"key","block");
        if ~isfield(saved,"key") || ~isequaln(saved.key,key) || ~isfield(saved,"block") || ...
                ~all(isfield(saved.block,["identity","runtime_s","trials","calibrationTrials","powerTrials","summary","geometry","metadata"])) || ...
                ~isequaln(saved.block.identity,identity)
            error("memsArray:IncompatibleComparisonCheckpoint",...
                "Checkpoint %s is incompatible or incomplete. Use a new output directory.",checkpointPath);
        end
        blocks{blockIdx} = saved.block; reused(blockIdx)=true;
    else
        firstSeed = cfg.random.seed+(blockIdx-1)*3*stride;
        blockCallbacks=callbacks;
        if isfield(callbacks,"ProgressFcn")
            blockCallbacks.ProgressFcn=@(detail)callbacks.ProgressFcn(struct(phase=detail.phase,...
                blockIndex=blockIdx,numBlocks=numBlocks,withinBlockFraction=detail.withinBlockFraction,...
                fractionComplete=(blockIdx-1+detail.withinBlockFraction)/numBlocks,message=detail.message));
        end
        block = runArrayComparisonBlock(cfg,identity,directions,firstSeed,stride,blockCallbacks);
        block.metadata = createRunMetadata(projectRoot);
        block.metadata.processingVersion = algorithmVersion;
        tempPath = string(tempname(checkpointDirectory))+".mat";
        save(tempPath,"key","block","-v7.3");
        movefile(tempPath,checkpointPath,"f");
        blocks{blockIdx}=block;
        completedNew=completedNew+1; newRuntime_s=newRuntime_s+block.runtime_s;
    end
    eta_s = NaN;
    if completedNew>0, eta_s = newRuntime_s/completedNew*(numBlocks-blockIdx); end
    fprintf("Block %d/%d: %s N=%d %.0f Hz %+.0f dB; reused=%d; estimated remaining %.1f s\n",...
        blockIdx,numBlocks,identity.configurationId,identity.sensorCount,identity.frequency_Hz,identity.inputSNR_dB,reused(blockIdx),eta_s);
    event.withinBlockFraction=1; event.fractionComplete=blockIdx/numBlocks;
    event.message="Completed block "+blockIdx+" of "+numBlocks+"; checkpoint reused="+reused(blockIdx);
    notifyArrayComparisonProgress(callbacks,event);
end
results.configuration = cfg;
results.algorithmVersion = algorithmVersion;
results.sourceSnapshot = sourceSnapshot;
results.sourceDirections = directions;
results.blocks = blocks;
results.summary = vertcatBlocks(blocks,"summary");
results.trials = vertcatBlocks(blocks,"trials");
results.calibrationTrials = vertcatBlocks(blocks,"calibrationTrials");
results.powerTrials = vertcatBlocks(blocks,"powerTrials");
results.execution = blockIdentities;
results.execution.reusedCheckpoint = reused;
results.execution.originalBlockRuntime_s = cellfun(@(b)b.runtime_s,blocks);
results.metadata = createRunMetadata(projectRoot);
results.metadata.processingVersion = algorithmVersion;
results.metadata.invocationRuntime_s = toc(invocationTimer);
results.metadata.seedRule = "base+(blockIndex-1)*3*stride+datasetIndex*stride+trialIndex; dataset 0 calibration, 1 H0 evaluation, 2 H1";
results.metadata.seedStride = stride;
results.metadata.processingModel = "Spherical free-field synthetic propagation; plane-wave 3D detection scan at known tone; separate localization at strongest non-DC FFT bin.";
results.metadata.timingDefinition = "Block runtime includes generation, independent calibration/evaluation, localization and power accounting; excludes metadata/export. Reused runtimes belong to original runs. ETA assumes remaining blocks have comparable cost.";
results.metadata.h0Definition = "H0 calibration and evaluation each once per block; repeated direction summary rates are the same H0 observations. Do not sum repeated counts.";
results.metadata.comparisonDefinition = "Matched sensor count and radial envelope; axial height/aperture vary; no fixed power/cost claim. Seeds are disjoint across configurations; comparisons are unpaired.";
results.outputDirectory = outputDirectory;
notifyArrayComparisonProgress(callbacks,struct(phase="exporting",blockIndex=numBlocks,numBlocks=numBlocks,...
    withinBlockFraction=1,fractionComplete=1,message="Exporting results and offline dashboard"));
writeArrayComparisonOutputs(results);
end

function identities = createBlockIdentities(cfg)
count = numel(cfg.comparison.configurations)*numel(cfg.array.sensorCounts)*numel(cfg.signal.frequencies_Hz)*numel(cfg.noise.inputSNR_dB);
identities = table((1:count).',repmat("",count,1),zeros(count,1),zeros(count,1),zeros(count,1),...
    VariableNames=["blockIndex","configurationId","sensorCount","frequency_Hz","inputSNR_dB"]);
k=0;
for id=cfg.comparison.configurations
    for n=cfg.array.sensorCounts
        for f=cfg.signal.frequencies_Hz
            for snr=cfg.noise.inputSNR_dB
                k=k+1; identities(k,:)={k,id,n,f,snr};
            end
        end
    end
end
end

function snapshot = readSourceSnapshot(root)
files = [dir(fullfile(root,"src","*.m"));dir(fullfile(root,"config","*.m"))];
snapshot = cell(numel(files),2);
for k=1:numel(files)
    snapshot{k,1}=string(files(k).folder)+"/"+files(k).name;
    snapshot{k,1}=erase(snapshot{k,1},root);
    snapshot{k,2}=fileread(fullfile(files(k).folder,files(k).name));
end
end

function combined = vertcatBlocks(blocks,field)
parts = cellfun(@(b)b.(field),blocks,UniformOutput=false);
combined = vertcat(parts{:});
end
