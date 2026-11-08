function preview = validateWaterOptimizationConfig(cfg)
%VALIDATEWATEROPTIMIZATIONCONFIG Validate split, seeds and search in advance.
arguments
    cfg (1,1) struct
end
validateattributes(cfg.observation.durations_s,"double",{"scalar","finite","positive"});
validateattributes(cfg.noise.inputSNR_dB,"double",{"scalar","finite"});
validateattributes(cfg.comparison.numNoiseFit,"double",{"scalar","finite","integer",">=",2});
validateattributes(cfg.comparison.batchSize,"double",{"scalar","finite","integer","positive"});
validateattributes(cfg.optimization.covarianceLoadings,"double",{"row","real","nonnan","positive","nonempty"});
validateattributes(cfg.optimization.gradientRidges,"double",{"row","finite","positive","nonempty"});
validateattributes(cfg.optimization.minimumWhiteNoiseGains_dB,"double",{"row","finite","nonempty"});
validateattributes(cfg.optimization.tieTolerance_deg,"double",{"scalar","finite","nonnegative"});
validateattributes(cfg.optimization.fourierOrders,"double",{"row","real","nonnan","nonnegative","nonempty"});
validateattributes(cfg.sampling.sampleRate_Hz,"double",{"scalar","finite","positive"});
cycles=round(cfg.sampling.sampleRate_Hz*cfg.observation.durations_s)* ...
    cfg.signal.frequencies_Hz/cfg.sampling.sampleRate_Hz;
if any(abs(cycles-round(cycles))>1e-9)
    error("memsArray:ImproperOptimizationProjection","The complex covariance likelihood currently requires integer-cycle windows.");
end
if any(cfg.optimization.minimumWhiteNoiseGains_dB>10*log10(cfg.array.sensorCount)+1e-10)
    error("memsArray:InfeasibleOptimizationWng","A configured WNG floor exceeds the sensor-count bound.");
end
if ~isequal(cfg.comparison.methods,["delay-and-sum","fourier-full", ...
        "sensor-whitened","fourier-tuned","differential-tuned","gradient-likelihood"])
    error("memsArray:InvalidOptimizationMethods","Keep the declared comparison methods and ordering.");
end
directionSets=cell(1,2); totals=zeros(1,2);
partitionNames=["development","evaluation"];
for part=1:2
    partition=partitionNames(part); settings=cfg.(partition);
    validateattributes(settings.numH1PerDirection,"double",{"scalar","finite","integer","positive"});
    validateattributes(settings.hardwareIds,"double",{"row","finite","integer","positive","nonempty"});
    validateattributes(settings.noiseSeedBase,"double",{"scalar","finite","integer","nonnegative"});
    validateattributes(settings.deviceSeedBase,"double",{"scalar","finite","integer","nonnegative"});
    if numel(unique(settings.hardwareIds))~=numel(settings.hardwareIds)
        error("memsArray:DuplicateOptimizationHardware","Hardware IDs must be unique per partition.");
    end
    physics=cfg; physics.source.azimuths_deg=settings.azimuths_deg;
    physics.source.elevations_deg=settings.elevations_deg;
    physics.scenarios=settings.scenarios;
    validateWaterRobustnessConfig(physics);
    for stage=settings.scenarios
        if ~ismember(stage.propagationModel,["plane","point"]) || ~islogical(stage.noiseless) || ~isscalar(stage.noiseless)
            error("memsArray:InvalidOptimizationStage","Declare propagation model and scalar logical noiseless flag.");
        end
        if stage.propagationModel=="plane" && stage.reflectionModel~="none"
            error("memsArray:InvalidOptimizationPlaneStage","Plane controls cannot contain point echoes.");
        end
    end
    if partition=="development" && any([settings.scenarios.noiseless])
        error("memsArray:InvalidOptimizationDevelopment","Tune on noisy development cases, not the noiseless sanity control.");
    end
    directionSets{part}=createDirectionGrid(settings.azimuths_deg,settings.elevations_deg);
    totals(part)=numel(cfg.array.configurations)*numel(cfg.signal.frequencies_Hz)* ...
        numel(settings.scenarios)*numel(settings.hardwareIds);
    if settings.noiseSeedBase+4*totals(part)>=double(intmax("uint32")) || ...
            settings.deviceSeedBase+max(settings.hardwareIds)>=double(intmax("uint32"))
        error("memsArray:OptimizationSeedOverflow","Seed range exceeds uint32.");
    end
end
a=directionSets{1}.directionVectors.'; b=directionSets{2}.directionVectors.';
for k=1:size(a,1)
    if any(vecnorm(b-a(k,:),2,2)<1e-12)
        error("memsArray:OptimizationDirectionLeakage","Development and held-out true directions must differ.");
    end
end
if ~isempty(intersect(cfg.development.hardwareIds,cfg.evaluation.hardwareIds))
    error("memsArray:OptimizationHardwareLeakage","Development/evaluation hardware IDs must differ.");
end
noiseRanges=[cfg.development.noiseSeedBase,cfg.development.noiseSeedBase+4*totals(1)-1; ...
    cfg.evaluation.noiseSeedBase,cfg.evaluation.noiseSeedBase+4*totals(2)-1];
if max(noiseRanges(:,1))<=min(noiseRanges(:,2))
    error("memsArray:OptimizationSeedLeakage","Noise seed ranges overlap across partitions.");
end
deviceA=cfg.development.deviceSeedBase+cfg.development.hardwareIds;
deviceB=cfg.evaluation.deviceSeedBase+cfg.evaluation.hardwareIds;
if ~isempty(intersect(deviceA,deviceB))
    error("memsArray:OptimizationSeedLeakage","Device seed ranges overlap across partitions.");
end
for id=cfg.array.configurations
    geometry=createWaterRobustnessGeometry(cfg,id);
    for order=cfg.optimization.fourierOrders, createWaterRingTransform(geometry,order); end
end
candidates=createWaterOptimizationCandidates(cfg);
if numel(unique(string({candidates.id})))~=numel(candidates)
    error("memsArray:DuplicateOptimizationCandidate","Search candidates must have unique IDs.");
end
preview.numDevelopmentDatasets=totals(1); preview.numEvaluationDatasets=totals(2);
preview.numCandidates=numel(candidates); preview.numMethods=numel(cfg.comparison.methods);
preview.numDevelopmentDirections=numel(directionSets{1}.azimuths_deg);
preview.numEvaluationDirections=numel(directionSets{2}.azimuths_deg);
preview.numDevelopmentH1PerDataset=preview.numDevelopmentDirections*cfg.development.numH1PerDirection;
preview.numEvaluationH1PerDataset=preview.numEvaluationDirections*cfg.evaluation.numH1PerDirection;
preview.scanDirectionCount=numel(cfg.processing.grid.azimuths_deg);
preview.selectionObjective=cfg.optimization.objective;
preview.evaluationTuningAllowed=false;
end
