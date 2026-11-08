function preview = validateWaterRobustnessConfig(cfg)
%VALIDATEWATERROBUSTNESSCONFIG Validate all factors before writing output.
arguments
    cfg (1,1) struct
end
positive = [cfg.environment.speedOfSound_mps,cfg.sampling.sampleRate_Hz, ...
    cfg.signal.amplitudeRmsAt1m_Pa,cfg.source.range_m,cfg.processing.gradientRidge];
validateattributes(positive,"double",{"finite","positive"});
validateattributes(cfg.signal.frequencies_Hz,"double",{"row","nonempty","finite","positive"});
validateattributes(cfg.observation.durations_s,"double",{"row","nonempty","finite","positive"});
validateattributes(cfg.noise.inputSNR_dB,"double",{"row","nonempty","finite"});
validateattributes(cfg.source.azimuths_deg,"double",{"row","nonempty","finite"});
validateattributes(cfg.source.elevations_deg,"double",{"row","nonempty","finite",">=",-90,"<=",90});
validateattributes(cfg.observation.offsetAfterCenterArrival_s,"double",{"scalar","finite","nonnegative"});
validateattributes(cfg.signal.phase_rad,"double",{"scalar","finite"});
validateattributes(cfg.noise.selfNoiseFraction,"double",{"scalar","finite",">=",0,"<=",1});
validateattributes(cfg.processing.fourierOrder,"double",{"scalar","finite","integer","nonnegative"});
validateattributes(cfg.processing.gradientMaxPhase_rad,"double",{"scalar","finite","positive"});
validateattributes(cfg.analysis.axisTolerance_deg,"double",{"scalar","finite","positive","<=",180});
validateattributes(cfg.analysis.angularTolerance_deg,"double",{"scalar","finite","positive","<=",180});
validateattributes(cfg.analysis.nearAxisElevation_deg,"double",{"scalar","finite",">=",0,"<=",90});
validateattributes(cfg.detection.falseAlarmProbability,"double",{"scalar","finite",">",0,"<",1});
for count = [cfg.monteCarlo.numCalibrationH0,cfg.monteCarlo.numEvaluationH0, ...
        cfg.monteCarlo.numH1PerDirection,cfg.monteCarlo.numHardwareRealizations]
    validateattributes(count,"double",{"scalar","finite","integer","positive"});
end
if cfg.monteCarlo.numCalibrationH0<2
    error("memsArray:InvalidRobustnessTrials","At least two threshold calibration samples are required.");
end
validateattributes(cfg.tank.dimensions_m,"double",{"size",[1,3],"finite","positive"});
validateattributes(cfg.tank.arrayCenter_m,"double",{"size",[1,3],"finite","positive"});
validateattributes(cfg.tank.pressureReflectionCoefficients,"double",{"size",[1,6],"finite",">=",-1,"<=",1});
if any(cfg.tank.arrayCenter_m>=cfg.tank.dimensions_m)
    error("memsArray:OutsideTank","Array center must lie inside the tank.");
end
if any(cfg.signal.frequencies_Hz>=cfg.sampling.sampleRate_Hz/2) || ...
        any(round(cfg.observation.durations_s*cfg.sampling.sampleRate_Hz)<4)
    error("memsArray:InvalidRobustnessSampling","Use at least four samples and carriers below Nyquist.");
end
validateDirectionGrid(cfg.processing.grid);
directions = createDirectionGrid(cfg.source.azimuths_deg,cfg.source.elevations_deg);
if isempty(cfg.scenarios) || numel(unique(string({cfg.scenarios.id})))~=numel(cfg.scenarios)
    error("memsArray:InvalidRobustnessScenarios","Scenario IDs must be unique and nonempty.");
end
for k = 1:numel(cfg.scenarios)
    s = cfg.scenarios(k);
    validateattributes([s.gainStd_dB,s.phaseStd_deg,s.timingStd_s,s.positionStd_m,s.echoDelay_s],"double",{"finite","nonnegative"});
    validateattributes(s.echoPressureRatio,"double",{"scalar","finite"});
    validateattributes(s.noiseCorrelationFraction,"double",{"scalar","finite",">=",0,"<=",1});
    validateattributes(s.burstDuration_s,"double",{"scalar","positive","nonnan"});
    validateattributes(s.burstPeriod_s,"double",{"scalar","finite","positive"});
    validateattributes(s.numBursts,"double",{"scalar","integer","finite","positive"});
    validateattributes(s.echoElevation_deg,"double",{"scalar","finite",">=",-90,"<=",90});
    validateattributes(s.echoAzimuthOffset_deg,"double",{"scalar","finite"});
    validateattributes(s.frequencyOffset_Hz,"double",{"scalar","finite"});
    if isfinite(s.burstDuration_s) && s.burstDuration_s>s.burstPeriod_s
        error("memsArray:OverlappingBursts","Burst duration cannot exceed repetition period.");
    end
    if ~ismember(s.reflectionModel,["none","echo","tank"]) || ...
            ~ismember(s.noiseCorrelationModel,["common","diffuse"]) || strlength(s.id)==0
        error("memsArray:InvalidRobustnessScenarios","Unknown scenario model or empty ID.");
    end
    actualFrequencies = cfg.signal.frequencies_Hz+s.frequencyOffset_Hz;
    if any(actualFrequencies<=0 | actualFrequencies>=cfg.sampling.sampleRate_Hz/2)
        error("memsArray:InvalidRobustnessFrequency","Offset carrier must lie inside Nyquist.");
    end
end
if isempty(cfg.array.configurations) || isempty(cfg.processing.methods) || ...
        numel(unique(cfg.array.configurations))~=numel(cfg.array.configurations) || ...
        numel(unique(cfg.processing.methods))~=numel(cfg.processing.methods)
    error("memsArray:DuplicateRobustnessAxes","Geometry and processing lists must be nonempty and unique.");
end
for values = {cfg.signal.frequencies_Hz,cfg.observation.durations_s,cfg.noise.inputSNR_dB}
    if numel(unique(values{1}))~=numel(values{1})
        error("memsArray:DuplicateRobustnessAxes","Scientific factor axes must be unique.");
    end
end
for id = cfg.array.configurations
    geometry = createWaterRobustnessGeometry(cfg,id);
    for f = cfg.signal.frequencies_Hz
        for method = cfg.processing.methods
            createWaterProcessingWeights(cfg,geometry,f,method);
        end
    end
    if any(string({cfg.scenarios.reflectionModel})=="tank")
        for d = 1:numel(directions.azimuths_deg)
            s = cfg.scenarios(find(string({cfg.scenarios.reflectionModel})=="tank",1));
            createWaterAcousticPaths(cfg,geometry.sensorPositions_m,directions.azimuths_deg(d),directions.elevations_deg(d),s);
        end
    end
end
preview.numBlocks = numel(cfg.array.configurations)*numel(cfg.signal.frequencies_Hz)* ...
    numel(cfg.observation.durations_s)*numel(cfg.noise.inputSNR_dB)* ...
    numel(cfg.scenarios)*cfg.monteCarlo.numHardwareRealizations;
preview.numDirections = numel(directions.azimuths_deg);
preview.numMethods = numel(cfg.processing.methods);
preview.numH1PerBlock = preview.numDirections*cfg.monteCarlo.numH1PerDirection;
preview.numProjectedObservations = preview.numBlocks*(cfg.monteCarlo.numCalibrationH0+ ...
    cfg.monteCarlo.numEvaluationH0+preview.numH1PerBlock);
validateattributes(cfg.random.seed,"double",{"scalar","integer","finite","nonnegative"});
if cfg.random.seed+max(3*preview.numBlocks,200000000+cfg.monteCarlo.numHardwareRealizations)>=double(intmax("uint32"))
    error("memsArray:RobustnessSeedOverflow","Seed allocation exceeds uint32.");
end
preview.expectedCalibrationFalseAlarms = cfg.monteCarlo.numCalibrationH0*cfg.detection.falseAlarmProbability;
preview.tankDepthIsHypothetical = true;
end
