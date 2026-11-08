function data = createWaterOptimizationDataset(cfg, geometry, frequency_Hz, stage, partition, hardwareId, seed)
%CREATEWATEROPTIMIZATIONDATASET Shared recordings, isolated noise-fit/H0/H1.
% Plane controls exactly match nominal steering when device errors are zero.
% Point/tank stages reuse the existing analytic burst/path implementation.
% Partition-specific direction lists, device streams and noise streams are
% fixed in configuration; held-out generation occurs only after freezing.
arguments
    cfg (1,1) struct
    geometry (1,1) struct
    frequency_Hz (1,1) double {mustBeFinite,mustBePositive}
    stage (1,1) struct
    partition (1,1) string {mustBeMember(partition,["development","evaluation"])}
    hardwareId (1,1) double {mustBeInteger,mustBePositive}
    seed (1,1) double {mustBeInteger,mustBeNonnegative}
end
settings=cfg.(partition);
directions=createDirectionGrid(settings.azimuths_deg,settings.elevations_deg);
hardware=createWaterHardwareErrors(geometry.sensorCount,stage,settings.deviceSeedBase+hardwareId);
positions=geometry.sensorPositions_m+hardware.positionError_m;
duration=cfg.observation.durations_s; f=frequency_Hz;
clean=zeros(geometry.sensorCount,numel(directions.azimuths_deg)); paths=cell(size(clean,2),1);
timing=paths;
for d=1:size(clean,2)
    path=createWaterAcousticPaths(cfg,positions,directions.azimuths_deg(d),directions.elevations_deg(d),stage);
    if stage.propagationModel=="plane"
        if stage.reflectionModel~="none"
            error("memsArray:InvalidOptimizationPlaneStage","Matched plane control cannot also contain point-source echoes.");
        end
        path.delay_s=cfg.source.range_m/cfg.environment.speedOfSound_mps ...
            -(positions*directions.directionVectors(:,d)).'/cfg.environment.speedOfSound_mps;
        path.amplitudeRms_Pa=repmat(cfg.signal.amplitudeRmsAt1m_Pa/cfg.source.range_m,1,geometry.sensorCount);
    elseif stage.propagationModel~="point"
        error("memsArray:InvalidOptimizationPropagation","Use plane or point.");
    end
    [clean(:,d),timing{d}]=projectWaterBurst(cfg,path,f,duration,stage,hardware);
    paths{d}=path;
end
truthIndex=repelem((1:size(clean,2)).',settings.numH1PerDirection);
noiseRms=cfg.signal.amplitudeRmsAt1m_Pa*10^(-cfg.noise.inputSNR_dB/20);
if stage.noiseless, noiseRms=0; end
counts=[cfg.comparison.numNoiseFit,cfg.monteCarlo.numCalibrationH0, ...
    cfg.monteCarlo.numEvaluationH0,numel(truthIndex)];
if partition=="development", counts(2:3)=0; end
noise=cell(1,4);
for part=1:4
    noise{part}=zeros(geometry.sensorCount,counts(part));
    if counts(part)>0
        noise{part}=drawWaterProjectedNoise(cfg,positions,f,duration,stage,hardware,noiseRms,counts(part),seed+part-1);
    end
end
data.partition=partition; data.stage=stage; data.frequency_Hz=f;
data.hardwareId=hardwareId; data.hardware=hardware;
data.noiseFit=noise{1}; data.calibrationH0=noise{2}; data.evaluationH0=noise{3};
data.observations_Pa=noise{4}+clean(:,truthIndex);
data.cleanCoefficients_Pa=clean; data.truthIndex=truthIndex;
data.directions=directions; data.seeds=seed+(0:3);
data.paths=paths; data.timing=timing;
end
