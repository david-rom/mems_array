function cfg = waterAdaptiveConfig(profile)
%WATERADAPTIVECONFIG Separate, base-MATLAB multisnapshot sensitivity study.
% Primary benchmark: 64 staggered sensors, 1 kHz, nominal water c=1480 m/s.
arguments
    profile (1,1) string {mustBeMember(profile,["smoke","bounded","research"])} = "bounded"
end
cfg = waterRobustnessConfig("smoke");
cfg.profile = "adaptive-"+profile;
cfg.algorithmVersion = "water-adaptive-v1";
cfg.array.configurations = "stacked-staggered";
cfg.signal.frequencies_Hz = 1000;
cfg.processing.grid = createDirectionGrid(0:15:345,-75:15:75);
cfg.snapshot.duration_s = .005;
cfg.snapshot.gateDuration_s = .001;
cfg.snapshot.period_s = .04;
cfg.snapshot.counts = [8,64];
cfg.snapshot.numTraining = 128;
cfg.adaptive.loadings = [.05,.5,5];
cfg.adaptive.fourierOrders = [1,Inf];
cfg.adaptive.peakSeparation_deg = 30;
cfg.adaptive.methods = ["delay-and-sum","gated-delay-and-sum","fourier-full","differential", ...
    "mvdr","capon","music-known","music-mdl","gated-mvdr", ...
    "music-mvdr","fourier-mvdr"];
cfg.development.directions_deg = [22,-30;112,30;202,0];
cfg.evaluation.directions_deg = [37,-45;127,15;277,45];
cfg.development.deviceIds = 1;
cfg.evaluation.deviceIds = [2,3];
cfg.development.numCalibrationH0 = 0;
cfg.development.numEvaluationH0 = 0;
cfg.development.numH1PerDirection = 2;
cfg.evaluation.numCalibrationH0 = 32;
cfg.evaluation.numEvaluationH0 = 64;
cfg.evaluation.numH1PerDirection = 4;
cfg.development.seedBase = 12000000;
cfg.evaluation.seedBase = 22000000;
cfg.development.deviceSeedBase = 32000000;
cfg.evaluation.deviceSeedBase = 42000000;
cfg.output.reportTimeZone = "America/Chicago";
base = cfg.scenarios(1);
base.burstDuration_s = .02;
base.burstPeriod_s = cfg.snapshot.period_s;
base.interferenceINR_dB = -Inf;
base.interferenceAzimuth_deg = 210;
base.interferenceElevation_deg = -15;
base.secondaryPressureRatio = 0;
base.id = "direct";
stages = repmat(base,1,7);
stages(2).id = "independent-source"; stages(2).secondaryPressureRatio = 1;
stages(3).id = "strong-interference"; stages(3).interferenceINR_dB = 0;
stages(4).id = "echo-2ms"; stages(4).reflectionModel = "echo";
stages(4).echoDelay_s = .002; stages(4).echoPressureRatio = .5;
stages(5) = stages(4); stages(5).id = "echo-strong-1ms";
stages(5).echoDelay_s = .001; stages(5).echoPressureRatio = 1;
stages(6).id = "channel-mismatch"; stages(6).gainStd_dB = .5;
stages(6).phaseStd_deg = 1; stages(6).timingStd_s = 1e-6;
stages(6).positionStd_m = .0002; stages(6).noiseCorrelationFraction = .5;
stages(7).id = "tank-first-order"; stages(7).reflectionModel = "tank";
cfg.evaluation.scenarios = stages;
cfg.development.scenarios = stages([1,3,4,6]);
if profile == "smoke"
    cfg.snapshot.counts = 8; cfg.snapshot.numTraining = 32;
    cfg.adaptive.loadings = [.05,.5]; cfg.adaptive.fourierOrders = Inf;
    cfg.development.scenarios = stages([1,3]);
    cfg.evaluation.scenarios = stages([1,3,4]);
    cfg.evaluation.deviceIds = 2;
    cfg.evaluation.numCalibrationH0 = 8; cfg.evaluation.numEvaluationH0 = 8;
    cfg.evaluation.numH1PerDirection = 1;
elseif profile == "research"
    cfg.array.configurations = ["stacked-staggered","tapered-staggered"];
    cfg.processing.grid = createDirectionGrid(0:5:355,-85:5:85);
    cfg.snapshot.counts = [8,32,128]; cfg.snapshot.numTraining = 512;
    cfg.evaluation.numCalibrationH0 = 512; cfg.evaluation.numEvaluationH0 = 1024;
    cfg.evaluation.numH1PerDirection = 64;
    cfg.development.numH1PerDirection = 16;
end
cfg.provenance.adaptive = "Hypothetical repeated, phase-continuous 1 kHz bursts; independent Gaussian nuisance coefficients per burst; no measured performance";
cfg.provenance.gating = "Known nominal direct-center arrival; early gate fixed a priori, not automatically estimated or guaranteed reflection-free";
cfg.provenance.covariance = "Uncentered second moments; nuisance-only fit independent of calibration/evaluation; loading and modal order frozen on development";
end
