%RUNBASELINE Run the first ideal free-field MEMS-array simulation.

simulationDirectory = fileparts(mfilename("fullpath"));
projectRoot = fileparts(simulationDirectory);
addpath(fullfile(projectRoot, "config"), fullfile(projectRoot, "src"));

cfg = defaultConfig();

sensorPositions_m = generateUniformLinearArray( ...
    cfg.array.numSensors, cfg.array.spacing_m);
wavelength_m = calculateWavelength( ...
    cfg.signal.frequency_Hz, cfg.environment.speedOfSound_mps);
spacingOverWavelength = cfg.array.spacing_m / wavelength_m;

[time_s, sourcePressureAt1m_Pa] = generateNarrowbandSource( ...
    cfg.sampling.sampleRate_Hz, cfg.signal.frequency_Hz, ...
    cfg.signal.duration_s, cfg.signal.amplitudeAt1m_Pa, ...
    cfg.signal.phase_rad);

[receivedPressure_Pa, distance_m, propagationDelay_s] = ...
    propagatePointSourceFreeField(time_s, sourcePressureAt1m_Pa, ...
    cfg.source.position_m, sensorPositions_m, ...
    cfg.environment.speedOfSound_mps);

relativeDelay_us = 1e6 * (propagationDelay_s - min(propagationDelay_s));

fprintf("Wavelength: %.4f m\n", wavelength_m);
fprintf("Spacing / wavelength: %.4f\n", spacingOverWavelength);
fprintf("Sensor distance range: %.4f m to %.4f m\n", ...
    min(distance_m), max(distance_m));
fprintf("Received signal matrix: %d samples by %d sensors\n", ...
    size(receivedPressure_Pa, 1), size(receivedPressure_Pa, 2));

plotBaselineRelativeDelays(relativeDelay_us);
