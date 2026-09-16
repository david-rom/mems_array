function representativeCase = createCustomerBenchmarkRepresentativeCase(cfg)
%CREATECUSTOMERBENCHMARKREPRESENTATIVECASE Build reproducible plot data.
%   The case uses the configured representative sensor count, frequency,
%   first trial azimuth, and an independently seeded noise realization.

arguments
    cfg (1, 1) struct
end

sensorPositions_m = generateArrayGeometry(cfg.array.shape, ...
    cfg.array.numSensors, cfg.array.maxDiameter_m);
trueAzimuth_deg = cfg.source.azimuth_deg;
sourcePosition_m = sourcePositionFromAngles(cfg.source.range_m, ...
    trueAzimuth_deg, cfg.source.elevation_deg);
pressureRmsAt1m_Pa = convertSPLToRmsPressure( ...
    cfg.signal.sourceLevel_dBSPL, cfg.environment.referencePressure_Pa);
[time_s, sourcePressureAt1m_Pa] = generateNarrowbandSource( ...
    cfg.sampling.sampleRate_Hz, cfg.signal.frequency_Hz, ...
    cfg.signal.duration_s, sqrt(2) * pressureRmsAt1m_Pa, ...
    cfg.signal.phase_rad);
cleanPressure_Pa = propagatePointSourceFreeField(time_s, ...
    sourcePressureAt1m_Pa, sourcePosition_m, sensorPositions_m, ...
    cfg.environment.speedOfSound_mps);

if cfg.noise.mode == "snr"
    noiseLevel_dB = cfg.noise.inputSNR_dB;
else
    noiseLevel_dB = cfg.noise.level_dBSPL;
end
representativeSeed = cfg.random.seed + 900000;
observedPressure_Pa = addIndependentSensorNoise(cleanPressure_Pa, ...
    cfg.noise.mode, noiseLevel_dB, cfg.environment.referencePressure_Pa, ...
    representativeSeed);
[estimatedAzimuth_deg, scanResponse, dominantFrequency_Hz] = ...
    estimateAzimuthDelayAndSum(sensorPositions_m, observedPressure_Pa, ...
    cfg.sampling.sampleRate_Hz, cfg.environment.speedOfSound_mps, ...
    cfg.algorithm.candidateAzimuths_deg);

representativeCase.sensorPositions_m = sensorPositions_m;
representativeCase.trueAzimuth_deg = trueAzimuth_deg;
representativeCase.estimatedAzimuth_deg = estimatedAzimuth_deg;
representativeCase.candidateAzimuths_deg = ...
    cfg.algorithm.candidateAzimuths_deg;
representativeCase.scanResponse = scanResponse;
representativeCase.dominantFrequency_Hz = dominantFrequency_Hz;
representativeCase.randomSeed = representativeSeed;
end
