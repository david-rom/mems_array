function validateWaterAdaptiveConfig(cfg)
%VALIDATEWATERADAPTIVECONFIG Reject leakage and unsupported snapshot assumptions.
arguments
    cfg (1,1) struct
end
validateDirectionGrid(cfg.processing.grid);
allowed=["delay-and-sum","gated-delay-and-sum","fourier-full","differential", ...
    "mvdr","capon","music-known","music-mdl","gated-mvdr","music-mvdr","fourier-mvdr"];
if isempty(cfg.adaptive.methods) || any(~ismember(cfg.adaptive.methods,allowed)) || ...
        numel(unique(cfg.adaptive.methods))~=numel(cfg.adaptive.methods) || ...
        ~ismember("delay-and-sum",cfg.adaptive.methods)
    error("memsArray:AdaptiveMethods","Choose unique supported methods including the DAS reference.");
end
if ~isequal(cfg.signal.frequencies_Hz,1000)
    error("memsArray:AdaptiveFrequency","This benchmark is explicitly 1 kHz; new frequencies need separate validation.");
end
validateattributes(cfg.snapshot.counts,"double",{"row","integer",">=",2});
validateattributes(cfg.snapshot.numTraining,"double",{"scalar","integer",">=",2});
validateattributes(cfg.adaptive.loadings,"double",{"row","real","finite","positive"});
validateattributes(cfg.adaptive.fourierOrders,"double",{"row","real","nonnan","nonnegative"});
validateattributes(cfg.detection.falseAlarmProbability,"double",{"scalar",">",0,"<",1});
f = cfg.signal.frequencies_Hz; fs = cfg.sampling.sampleRate_Hz;
t = [cfg.snapshot.duration_s,cfg.snapshot.gateDuration_s,cfg.snapshot.period_s];
if any(~isfinite(t)) || any(t<=0) || t(2)>=t(1) || t(3)<=t(1) || f>=fs/2 || ...
        any(abs(t*fs-round(t*fs))>1e-9) || any(abs(t*f-round(t*f))>1e-9)
    error("memsArray:AdaptiveWindow","Require nested positive integer-sample, integer-cycle windows and integer-cycle burst period.");
end
if ~isempty(intersect(cfg.development.directions_deg,cfg.evaluation.directions_deg,"rows")) || ...
        ~isempty(intersect(cfg.development.deviceIds,cfg.evaluation.deviceIds))
    error("memsArray:AdaptivePartitionLeakage","Development/evaluation directions and devices must be disjoint.");
end
if abs(cfg.development.seedBase-cfg.evaluation.seedBase)<1000000 || ...
        abs(cfg.development.deviceSeedBase-cfg.evaluation.deviceSeedBase)<1000000
    error("memsArray:AdaptivePartitionLeakage","Partition seed ranges must be separated by at least one million.");
end
for partition = ["development","evaluation"]
    settings = cfg.(partition);
    validateattributes(settings.directions_deg,"double",{"2d","ncols",2,"finite","nonempty"});
    validateattributes(settings.deviceIds,"double",{"row","integer","positive","<",10});
    validateattributes(settings.numH1PerDirection,"double",{"scalar","integer","positive"});
    if any(abs(settings.directions_deg(:,2))>90)
        error("memsArray:AdaptiveDirections","Elevations must lie in [-90,90].");
    end
    if numel(settings.scenarios)>20 || numel(cfg.snapshot.counts)>10 || numel(cfg.array.configurations)>3
        error("memsArray:AdaptiveSeedRange","Study dimensions exceed reserved seed blocks.");
    end
    for stage = settings.scenarios
        validateattributes(stage.secondaryPressureRatio,"double",{"scalar","finite","nonnegative"});
        validateattributes(stage.noiseCorrelationFraction,"double",{"scalar",">=",0,"<=",1});
        if stage.frequencyOffset_Hz~=0 || stage.burstDuration_s<cfg.snapshot.duration_s || ...
                stage.echoDelay_s+cfg.snapshot.duration_s>=cfg.snapshot.period_s
            error("memsArray:AdaptiveBurst","Require zero offset, supported direct burst, and echoes not overlapping the next burst.");
        end
    end
end
validateattributes(cfg.noise.selfNoiseFraction,"double",{"scalar",">=",0,"<=",1});
validateattributes(cfg.evaluation.numCalibrationH0,"double",{"scalar","integer","positive"});
validateattributes(cfg.evaluation.numEvaluationH0,"double",{"scalar","integer","positive"});
for id = cfg.array.configurations
    geometry = createWaterRobustnessGeometry(cfg,id);
    for order = cfg.adaptive.fourierOrders, createWaterRingTransform(geometry,order); end
end
end
