function cfg = waterOptimizationConfig(profile)
%WATEROPTIMIZATIONCONFIG Prespecified development and held-out comparison.
% Tune accuracy parameters on DEVELOPMENT only, freeze, then evaluate.
% Does not replace the archived robustness experiments or optimize test data.
arguments
    profile (1,1) string {mustBeMember(profile,["bounded","research"])} = "bounded"
end
cfg = waterRobustnessConfig("smoke");
cfg.profile = "optimization-"+profile;
cfg.signal.frequencies_Hz = [1000,60000];
cfg.observation.durations_s = .05;
cfg.processing.grid = createDirectionGrid(0:5:355,-90:5:90);
cfg.noise.inputSNR_dB = -15;
cfg.optimization.fourierOrders = [0,1,2,3,Inf];
cfg.optimization.covarianceLoadings = [.05,.5,Inf]; % Inf: isotropic/no-whitening fallback.
cfg.optimization.gradientRidges = [1e-5,1e-3,.1];
cfg.optimization.minimumWhiteNoiseGains_dB = [0,6,12,10*log10(cfg.array.sensorCount)];
cfg.optimization.tieTolerance_deg = .05;
cfg.optimization.objective = "mean total angular error over equally weighted development scenarios/directions";
cfg.comparison.batchSize = 256;
cfg.comparison.methods = ["delay-and-sum","fourier-full", ...
    "sensor-whitened","fourier-tuned","differential-tuned","gradient-likelihood"];
cfg.comparison.numNoiseFit = 256;
cfg.monteCarlo.numCalibrationH0 = 256;
cfg.monteCarlo.numEvaluationH0 = 512;
cfg.development.azimuths_deg = [22,112,202,292];
cfg.development.elevations_deg = [-65,0,65];
cfg.development.numH1PerDirection = 16;
cfg.development.hardwareIds = 1;
cfg.development.noiseSeedBase = 31000000;
cfg.development.deviceSeedBase = 410000000;
cfg.evaluation.azimuths_deg = [37,127,217,307];
cfg.evaluation.elevations_deg = [-75,0,75];
cfg.evaluation.numH1PerDirection = 64;
cfg.evaluation.hardwareIds = [2,3];
cfg.evaluation.noiseSeedBase = 131000000;
cfg.evaluation.deviceSeedBase = 610000000;
s = cfg.scenarios(1); s.propagationModel = "plane"; s.noiseless = false;
s.id = "plane-white";
dev = repmat(s,1,2);
dev(2).id = "point-mild-correlated"; dev(2).propagationModel = "point";
dev(2).gainStd_dB = .25; dev(2).phaseStd_deg = .5;
dev(2).timingStd_s = .5e-6; dev(2).positionStd_m = .0001;
dev(2).noiseCorrelationFraction = .25;
cfg.development.scenarios = dev;
stages = repmat(s,1,6);
stages(1).id = "plane-noiseless"; stages(1).noiseless = true;
stages(2).id = "plane-white";
stages(3).id = "point-white"; stages(3).propagationModel = "point";
stages(4).id = "point-hardware-correlated"; stages(4).propagationModel = "point";
stages(4).gainStd_dB = .5; stages(4).phaseStd_deg = 1;
stages(4).timingStd_s = 1e-6; stages(4).positionStd_m = .0002;
stages(4).noiseCorrelationFraction = .5;
stages(5).id = "point-echo"; stages(5).propagationModel = "point";
stages(5).reflectionModel = "echo";
stages(6).id = "tank-first-order"; stages(6).propagationModel = "point";
stages(6).reflectionModel = "tank";
cfg.evaluation.scenarios = stages;
if profile == "research"
    cfg.signal.frequencies_Hz = [1000,10000,60000];
    cfg.processing.grid = createDirectionGrid(0:2:358,-90:2:90);
    cfg.comparison.numNoiseFit = 1000;
    cfg.monteCarlo.numCalibrationH0 = 1000;
    cfg.monteCarlo.numEvaluationH0 = 2000;
    cfg.development.numH1PerDirection = 64;
    cfg.development.hardwareIds = [1,4,5];
    cfg.evaluation.numH1PerDirection = 200;
    cfg.evaluation.hardwareIds = [2,3,6,7];
end
cfg.provenance.optimization = "Finite prespecified accuracy search on development cases only; no held-out parameter selection";
cfg.provenance.noiseFit = "Noise-only covariance-fit records are independent of H0 threshold calibration, evaluation H0 and H1";
cfg.provenance.scope = "Nominal manifold and hypothetical device/tank models; known carrier, controlled timing; no measured hardware or blind multipath estimator";
end
