function validateCustomerBenchmarkConfig(cfg)
%VALIDATECUSTOMERBENCHMARKCONFIG Validate benchmark structure and values.

arguments
    cfg (1, 1) struct
end

requiredTopLevel = ["environment", "sampling", "signal", "source", ...
    "noise", "array", "algorithm", "monteCarlo", "random", ...
    "analysis", "output", "provenance"];
requireFields(cfg, requiredTopLevel, "configuration");
requireFields(cfg.environment, ["mediumName", "speedOfSound_mps", ...
    "referencePressure_Pa"], "environment");
requireFields(cfg.signal, ["validationFrequencies_Hz", "frequency_Hz", ...
    "duration_s", "sourceLevel_dBSPL", "phase_rad"], "signal");
requireFields(cfg.array, ["shape", "numSensors", "sensorCounts", ...
    "maxDiameter_m"], "array");
requireFields(cfg.algorithm, ["candidateAzimuths_deg", ...
    "falseAlarmProbability", "numNoiseCalibrationTrials"], "algorithm");

validateattributes(cfg.environment.speedOfSound_mps, {"double"}, ...
    {"scalar", "finite", "positive"}, mfilename, "speedOfSound_mps");
validateattributes(cfg.environment.referencePressure_Pa, {"double"}, ...
    {"scalar", "finite", "positive"}, mfilename, "referencePressure_Pa");
validateattributes(cfg.sampling.sampleRate_Hz, {"double"}, ...
    {"scalar", "finite", "positive"}, mfilename, "sampleRate_Hz");
validateattributes(cfg.signal.validationFrequencies_Hz, {"double"}, ...
    {"row", "finite", "positive", "nonempty"}, mfilename, ...
    "validationFrequencies_Hz");
validateattributes(cfg.monteCarlo.numTrials, {"double"}, ...
    {"scalar", "integer", "positive"}, mfilename, "numTrials");
validateattributes(cfg.random.seed, {"double"}, ...
    {"scalar", "integer", "nonnegative"}, mfilename, "seed");

maximumFrequency_Hz = max(cfg.signal.validationFrequencies_Hz);
if cfg.sampling.sampleRate_Hz <= 2 * maximumFrequency_Hz
    error("memsArray:BenchmarkNyquistViolation", ...
        "sampleRate_Hz must exceed twice the maximum validation frequency.");
end
if abs(cfg.array.maxDiameter_m - 1.69 * 0.0254) > 1e-12
    error("memsArray:IncorrectDiameterLimit", ...
        "The customer benchmark diameter limit must be 42.926 mm.");
end
if ~all(ismember([4, 8, 16, 32, 64], cfg.array.sensorCounts))
    error("memsArray:MissingRequiredSensorCount", ...
        "sensorCounts must include 4, 8, 16, 32, and 64.");
end
if cfg.signal.sourceLevel_dBSPL ~= 40
    error("memsArray:IncorrectMinimumSignalLevel", ...
        "The benchmark must include the 40 dB SPL customer level.");
end
if ~ismember(cfg.noise.mode, ["snr", "spl"])
    error("memsArray:InvalidNoiseMode", ...
        "noise.mode must be either 'snr' or 'spl'.");
end
if cfg.algorithm.falseAlarmProbability <= 0 || ...
        cfg.algorithm.falseAlarmProbability >= 1
    error("memsArray:InvalidFalseAlarmProbability", ...
        "falseAlarmProbability must be strictly between zero and one.");
end
end

function requireFields(value, fieldNames, groupName)
for fieldName = fieldNames
    if ~isfield(value, fieldName)
        error("memsArray:MissingConfigurationField", ...
            "Missing %s field: %s.", groupName, fieldName);
    end
end
end
