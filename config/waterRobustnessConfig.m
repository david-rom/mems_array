function cfg = waterRobustnessConfig(profile)
%WATERROBUSTNESSCONFIG Opt-in, hypothetical water burst/echo sensitivity study.
% No toolbox beyond base MATLAB. SMOKE is deliberately small, not inferential
% hardware qualification. RESEARCH must be previewed before expensive runs.
arguments
    profile (1,1) string {mustBeMember(profile,["smoke","research","high-frequency"])} = "smoke"
end
cfg.profile = profile;
cfg.environment.speedOfSound_mps = 1480;
cfg.sampling.sampleRate_Hz = 192000;
cfg.signal.frequencies_Hz = 1000;
cfg.signal.amplitudeRmsAt1m_Pa = 1;
cfg.signal.phase_rad = 0;
cfg.array.sensorCount = 64;
cfg.array.sensorsPerRing = 8;
cfg.array.diameter_m = .042926;
cfg.array.height_m = .1;
cfg.array.taperEndRadiusFraction = .5;
cfg.array.configurations = ["stacked-staggered","tapered-staggered"];
cfg.source.range_m = 1;
cfg.source.azimuths_deg = [37,127];
cfg.source.elevations_deg = [-75,0,75];
cfg.observation.durations_s = [.005,.05];
cfg.observation.offsetAfterCenterArrival_s = .0001;
cfg.noise.inputSNR_dB = -15;
cfg.noise.selfNoiseFraction = .25;
cfg.processing.grid = createDirectionGrid(0:15:345,-90:15:90);
cfg.processing.methods = ["delay-and-sum","differential-first-order","ring-fourier"];
cfg.processing.gradientRidge = 1e-3;
cfg.processing.gradientMaxPhase_rad = .5;
cfg.processing.fourierOrder = 1;
cfg.analysis.axisTolerance_deg = 15;
cfg.analysis.angularTolerance_deg = 15;
cfg.analysis.nearAxisElevation_deg = 60;
cfg.detection.falseAlarmProbability = .05;
cfg.monteCarlo.numCalibrationH0 = 256;
cfg.monteCarlo.numEvaluationH0 = 512;
cfg.monteCarlo.numH1PerDirection = 24;
cfg.monteCarlo.numHardwareRealizations = 1;
cfg.random.seed = 7611000;
% x/y/z are positive from one bottom corner; +z up, surface at z=Lz.
cfg.tank.dimensions_m = [15,10,3];
cfg.tank.arrayCenter_m = [7.5,5,1.5];
% Pressure amplitude coefficients: x-/x+/y-/y+/bottom/surface.
cfg.tank.pressureReflectionCoefficients = [.8,.8,.8,.8,.8,-1];
cfg.output.directory = ""; % Required explicit fresh folder at execution.
base = struct(id="baseline",reflectionModel="none",echoDelay_s=.01, ...
    echoPressureRatio=.5,echoAzimuthOffset_deg=110,echoElevation_deg=10, ...
    burstDuration_s=Inf,burstPeriod_s=.04,numBursts=1, ...
    gainStd_dB=0,phaseStd_deg=0,timingStd_s=0,positionStd_m=0, ...
    noiseCorrelationFraction=0,noiseCorrelationModel="common",frequencyOffset_Hz=0);
cfg.scenarios = repmat(base,1,6);
cfg.scenarios(2).id = "continuous-echo";
cfg.scenarios(2).reflectionModel = "echo";
cfg.scenarios(3).id = "burst-direct";
cfg.scenarios(3).burstDuration_s = .005;
cfg.scenarios(4) = cfg.scenarios(3);
cfg.scenarios(4).id = "burst-echo";
cfg.scenarios(4).reflectionModel = "echo";
cfg.scenarios(5).id = "tank-first-order";
cfg.scenarios(5).reflectionModel = "tank";
cfg.scenarios(6).id = "combined-echo-imperfections";
cfg.scenarios(6).reflectionModel = "echo";
cfg.scenarios(6).gainStd_dB = .5;
cfg.scenarios(6).phaseStd_deg = 1;
cfg.scenarios(6).timingStd_s = 1e-6;
cfg.scenarios(6).positionStd_m = .0002;
cfg.scenarios(6).noiseCorrelationFraction = .25;
if profile == "research"
    cfg.array.configurations = ["stacked-aligned","stacked-staggered","tapered-staggered"];
    cfg.source.azimuths_deg = [37,127,217,307];
    cfg.source.elevations_deg = [-85,-75,-60,-30,0,30,60,75,85];
    cfg.observation.durations_s = [.005,.02,.05,.25,1,2];
    cfg.noise.inputSNR_dB = [-25,-20,-15,-10,0];
    cfg.processing.grid = createDirectionGrid(0:5:355,-90:5:90);
    cfg.monteCarlo.numCalibrationH0 = 1000;
    cfg.monteCarlo.numEvaluationH0 = 1000;
    cfg.monteCarlo.numH1PerDirection = 100;
    cfg.monteCarlo.numHardwareRealizations = 3;
    for delay = [.002,.01,.03]
        for ratio = [.1,.5,1]
            for duration = [.002,.01,Inf]
                s = base; s.reflectionModel = "echo";
                s.echoDelay_s = delay; s.echoPressureRatio = ratio;
                s.burstDuration_s = duration;
                s.id = compose("echo_delay%g_ratio%g_burst%g",delay,ratio,duration);
                cfg.scenarios(end+1) = s;
            end
        end
    end
    fields = ["gainStd_dB","phaseStd_deg","timingStd_s","positionStd_m","noiseCorrelationFraction"];
    values = [.5,1,1e-6,.0002,.25];
    for k = 1:numel(fields)
        s = base; s.id = "only-"+fields(k); s.(fields(k)) = values(k);
        cfg.scenarios(end+1) = s;
    end
    s = base; s.id = "diffuse-noise"; s.noiseCorrelationFraction = .5;
    s.noiseCorrelationModel = "diffuse"; cfg.scenarios(end+1) = s;
    s = cfg.scenarios(4); s.id = "repeated-burst-echo";
    s.numBursts = 100; s.burstPeriod_s = .04; cfg.scenarios(end+1) = s;
    s = base; s.id = "frequency-offset-0p5Hz";
    s.frequencyOffset_Hz = .5; cfg.scenarios(end+1) = s;
elseif profile == "high-frequency"
    cfg.signal.frequencies_Hz = [10000,60000];
    cfg.observation.durations_s = .005;
    cfg.scenarios = cfg.scenarios([1,2,5,6]);
end
cfg.provenance = struct(geometry="Hypothetical matched sensor count, maximum diameter and active height", ...
    tank="15x10 m footprint reported by user; 3 m depth and all boundary coefficients hypothetical", ...
    imperfections="Hypothetical sensitivity values, not waterproofed MEMS measurements", ...
    baseline="Separate opt-in analytic fractional-delay waveform model; archived duration results untouched", ...
    limits="First-order specular tank echoes only; no tube, scattering, full reverberation, absorption, motion or actual MEMS response");
end
