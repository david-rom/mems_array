function cfg = designStudyConfig()
%DESIGNSTUDYCONFIG Configuration for the bounded array design study.

cfg.environment.mediumName = "air";
cfg.environment.speedOfSound_mps = 343;
cfg.environment.referencePressure_Pa = 20e-6;

cfg.sampling.sampleRate_Hz = 192e3;
cfg.signal.frequencies_Hz = [100, 1e3, 10e3, 60e3];
cfg.signal.minimumDuration_s = 20e-3;
cfg.signal.minimumCycles = 5;
cfg.signal.amplitudeRmsAt1m_Pa = 1;
cfg.signal.phase_rad = 0;

cfg.source.range_m = 1;
cfg.source.elevation_deg = 0;
cfg.source.azimuths_deg = 0:30:330;
cfg.source.angularOffset_deg = 7;

cfg.array.shapes = ["linear", "circular", "multiple-ring"];
cfg.array.sensorCounts = [4, 8, 16, 32, 64];
cfg.array.maxDiameter_m = 42.926e-3;

cfg.noise.inputSNR_dB = [-10, 0, 10];
cfg.monteCarlo.noiseRealizationsPerAzimuth = 5;
cfg.random.seed = 42100;

cfg.algorithm.candidateAzimuths_deg = 0:1:359;
cfg.algorithm.falseAlarmProbability = 0.05;
cfg.algorithm.fractionalDelayMethod = "farrow";
cfg.algorithm.distinctPeakSeparation_deg = 5;

cfg.sensorMismatch.enabled = false;
cfg.sensorMismatch.gainStd_dB = 0;
cfg.sensorMismatch.phaseStd_deg = 0;
cfg.execution.useParallel = false;
cfg.execution.resumeFromCheckpoints = true;
cfg.output.directory = fullfile("results", "design_study");

cfg.provenance.environment = "nominal engineering assumption";
cfg.provenance.arrayDiameter = "customer size constraint";
cfg.provenance.signalAndNoise = "bounded research-study assumptions";
cfg.provenance.acceptanceCriteria = "screening metrics, not customer approval";
end
