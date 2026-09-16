function cfg = customerBenchmarkConfig(mediumName)
%CUSTOMERBENCHMARKCONFIG Configuration for requirements-oriented benchmark.
%   Values marked as engineering assumptions are not approved customer
%   acceptance thresholds. SI units are used internally.

arguments
    mediumName (1, 1) string {mustBeMember(mediumName, ["air", "water"])} = "air"
end

cfg.environment.mediumName = mediumName;
switch mediumName
    case "air"
        cfg.environment.speedOfSound_mps = 343;
        cfg.environment.referencePressure_Pa = 20e-6;
    case "water"
        % Nominal engineering values, not measured tank properties.
        cfg.environment.speedOfSound_mps = 1480;
        cfg.environment.referencePressure_Pa = 1e-6;
end

cfg.sampling.sampleRate_Hz = 192e3;

cfg.signal.validationFrequencies_Hz = [100, 1e3, 10e3, 60e3];
cfg.signal.frequency_Hz = 10e3;
cfg.signal.duration_s = 20e-3;
cfg.signal.sourceLevel_dBSPL = 40;
cfg.signal.phase_rad = 0;

% Azimuth is measured counterclockwise in the x-y plane: 0 deg is +x and
% 90 deg is +y. Elevation is positive toward +z.
cfg.source.range_m = 1;
cfg.source.azimuth_deg = 45;
cfg.source.elevation_deg = 0;

cfg.noise.mode = "snr";
cfg.noise.inputSNR_dB = 10;
cfg.noise.level_dBSPL = 30;

cfg.array.shape = "circular";
cfg.array.numSensors = 8;
cfg.array.sensorCounts = [4, 8, 16, 32, 64];
cfg.array.maxDiameter_m = 1.69 * 0.0254;

cfg.algorithm.candidateAzimuths_deg = 0:2:358;
cfg.algorithm.falseAlarmProbability = 0.05;
cfg.algorithm.numNoiseCalibrationTrials = 40;

cfg.monteCarlo.numTrials = 4;
cfg.random.seed = 4210;

% Provisional engineering rule for flagging diminishing returns. This is
% not a customer-approved requirement.
cfg.analysis.diminishingReturnImprovement_deg = 1;

cfg.output.directory = fullfile("results", "customer_acceptance");

% Parameter provenance. These labels describe the basis of consequential
% inputs; they are not evidence of customer approval or hardware validation.
cfg.provenance.environment = "nominal engineering assumption";
cfg.provenance.sourceLevel = "unsigned customer requirement";
cfg.provenance.arrayDiameter = "unsigned customer requirement";
cfg.provenance.noise = "engineering benchmark assumption";
cfg.provenance.falseAlarmProbability = "engineering benchmark assumption";
end
