function cfg = detectionStudyConfig(studySize)
%DETECTIONSTUDYCONFIG Configure the statistical detection study.
%   CFG = DETECTIONSTUDYCONFIG("smoke") returns a small configuration for
%   workflow verification. DETECTIONSTUDYCONFIG("full") returns the bounded
%   research matrix. Detection targets are provisional engineering study
%   settings, not customer-approved acceptance criteria.

arguments
    studySize (1, 1) string {mustBeMember(studySize, ["smoke", "full"])} = "smoke"
end

cfg.studySize = studySize;
cfg.environment.mediumName = "air";
cfg.environment.speedOfSound_mps = 343;
cfg.environment.referencePressure_Pa = 20e-6;

cfg.sampling.sampleRate_Hz = 192e3;
cfg.signal.frequencies_Hz = 10e3;
cfg.signal.observationDuration_s = 20e-3;
cfg.signal.amplitudeRmsAt1m_Pa = 1;
cfg.signal.phase_rad = 0;

cfg.source.range_m = 1;
cfg.source.elevation_deg = 0;
cfg.source.azimuths_deg = [37, 127, 217, 307];

cfg.array.shapes = "circular";
cfg.array.sensorCounts = [4, 8];
cfg.array.maxDiameter_m = 42.926e-3;

cfg.noise.model = "independent-gaussian";
cfg.noise.inputSNR_dB = [-35, -30, -25, -20, -15, -10];

cfg.detectors.types = ["multichannel-energy", ...
    "beamformed-target-bin", "target-bin-energy"];
cfg.detectors.candidateAzimuths_deg = 0:2:358;

cfg.monteCarlo.numCalibrationH0Trials = 100;
cfg.monteCarlo.numEvaluationH0Trials = 100;
cfg.monteCarlo.numH1TrialsPerCondition = 40;

cfg.analysis.falseAlarmProbability = 0.05;
cfg.analysis.rocFalseAlarmProbabilities = ...
    [0.99, 0.9, 0.75, 0.5, 0.2, 0.1, 0.05, 0.02, 0.01];
cfg.analysis.targetDetectionProbability = 0.9;
cfg.analysis.localizationTolerance_deg = 15;
cfg.analysis.confidenceLevel = 0.95;
cfg.analysis.minimumExpectedFalseAlarms = 10;
cfg.analysis.evaluateLocalization = true;

cfg.powerAccounting.referenceMicrophone = 1; % fixed channel order, not best-channel selection

cfg.random.seed = 73000;
cfg.output.directory = fullfile("results", "descriptive_detection", studySize);

cfg.provenance.signal = "ideal narrowband source at a 1 m reference distance";
cfg.provenance.noise = "ideal independent Gaussian engineering assumption";
cfg.provenance.operatingPoint = ...
    "provisional engineering study setting, not customer approval";
cfg.provenance.modelBoundary = ...
    "ideal free field; no microphone, electronics, enclosure, tank, or casing model";

if studySize == "full"
    cfg.signal.frequencies_Hz = [100, 1e3, 10e3, 60e3];
    cfg.array.shapes = ["linear", "circular", "multiple-ring"];
    cfg.array.sensorCounts = [4, 8, 16, 32, 64];
    cfg.noise.inputSNR_dB = -40:5:0;
    cfg.detectors.candidateAzimuths_deg = 0:1:359;
    cfg.monteCarlo.numCalibrationH0Trials = 500;
    cfg.monteCarlo.numEvaluationH0Trials = 500;
    cfg.monteCarlo.numH1TrialsPerCondition = 200;
end
end
