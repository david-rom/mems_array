function results = runCustomerBenchmark(cfg)
%RUNCUSTOMERBENCHMARK Execute detection and azimuth performance sweeps.
%   This idealized benchmark evaluates configured sensor counts and
%   frequencies. It does not model microphone response, ADC limitations,
%   waterproofing, self-noise, casing propagation, pressure, or temperature.
%   RESULTS contains raw trial arrays, summary tables, physical checks,
%   representative plot data, configuration, and run provenance.

arguments
    cfg (1, 1) struct
end

validateCustomerBenchmarkConfig(cfg);

sensorCounts = cfg.array.sensorCounts(:);
frequencies_Hz = cfg.signal.validationFrequencies_Hz(:).';
numCounts = numel(sensorCounts);
numFrequencies = numel(frequencies_Hz);
numTrials = cfg.monteCarlo.numTrials;
trialAzimuths_deg = mod(cfg.source.azimuth_deg + ...
    (0:(numTrials - 1)) * 360 / numTrials, 360);

azimuthError_deg = zeros(numCounts, numFrequencies, numTrials);
detected = false(numCounts, numFrequencies, numTrials);
detectionStatistic_Pa2 = zeros(numCounts, numFrequencies, numTrials);
detectionThreshold_Pa2 = zeros(numCounts, numFrequencies, numTrials);
actualSNR_dB = zeros(numCounts, numFrequencies, numTrials);
estimatedAzimuth_deg = zeros(numCounts, numFrequencies, numTrials);
runtime_s = zeros(numCounts, 1);

physicalRows = numCounts * numFrequencies;
physicalSensorCount = zeros(physicalRows, 1);
physicalFrequency_Hz = zeros(physicalRows, 1);
wavelength_m = zeros(physicalRows, 1);
nearestSpacing_m = zeros(physicalRows, 1);
spacingOverWavelength = zeros(physicalRows, 1);
aperture_m = zeros(physicalRows, 1);
apertureOverWavelength = zeros(physicalRows, 1);
likelySpatialAliasing = false(physicalRows, 1);
insufficientAperture = false(physicalRows, 1);

physicalRow = 0;
for countIdx = 1:numCounts
    countTimer = tic;
    numSensors = sensorCounts(countIdx);
    sensorPositions_m = generateArrayGeometry( ...
        cfg.array.shape, numSensors, cfg.array.maxDiameter_m);

    for frequencyIdx = 1:numFrequencies
        frequency_Hz = frequencies_Hz(frequencyIdx);
        metrics = calculateArraySamplingMetrics(sensorPositions_m, ...
            frequency_Hz, cfg.environment.speedOfSound_mps);
        physicalRow = physicalRow + 1;
        physicalSensorCount(physicalRow) = numSensors;
        physicalFrequency_Hz(physicalRow) = frequency_Hz;
        wavelength_m(physicalRow) = metrics.wavelength_m;
        nearestSpacing_m(physicalRow) = metrics.nearestSpacing_m;
        spacingOverWavelength(physicalRow) = metrics.spacingOverWavelength;
        aperture_m(physicalRow) = metrics.aperture_m;
        apertureOverWavelength(physicalRow) = metrics.apertureOverWavelength;
        likelySpatialAliasing(physicalRow) = metrics.likelySpatialAliasing;
        insufficientAperture(physicalRow) = metrics.insufficientAperture;

        pressureRmsAt1m_Pa = convertSPLToRmsPressure( ...
            cfg.signal.sourceLevel_dBSPL, ...
            cfg.environment.referencePressure_Pa);
        [time_s, sourcePressureAt1m_Pa] = generateNarrowbandSource( ...
            cfg.sampling.sampleRate_Hz, frequency_Hz, ...
            cfg.signal.duration_s, sqrt(2) * pressureRmsAt1m_Pa, ...
            cfg.signal.phase_rad);

        for trialIdx = 1:numTrials
            trueAzimuth_deg = trialAzimuths_deg(trialIdx);
            sourcePosition_m = sourcePositionFromAngles( ...
                cfg.source.range_m, trueAzimuth_deg, ...
                cfg.source.elevation_deg);
            cleanPressure_Pa = propagatePointSourceFreeField( ...
                time_s, sourcePressureAt1m_Pa, sourcePosition_m, ...
                sensorPositions_m, cfg.environment.speedOfSound_mps);

            if cfg.noise.mode == "snr"
                noiseLevel_dB = cfg.noise.inputSNR_dB;
            else
                noiseLevel_dB = cfg.noise.level_dBSPL;
            end
            trialSeed = cfg.random.seed + 1000 * countIdx + ...
                100 * frequencyIdx + trialIdx;
            [observedPressure_Pa, ~, actualSNR_dB(countIdx, frequencyIdx, trialIdx), ...
                noiseRms_Pa] = addIndependentSensorNoise(cleanPressure_Pa, ...
                cfg.noise.mode, noiseLevel_dB, ...
                cfg.environment.referencePressure_Pa, trialSeed);

            threshold_Pa2 = estimateNoiseEnergyThreshold(noiseRms_Pa, ...
                size(observedPressure_Pa, 1), numSensors, ...
                cfg.algorithm.numNoiseCalibrationTrials, ...
                cfg.algorithm.falseAlarmProbability, trialSeed + 100000);
            detectionResult = detectSignalEnergy( ...
                observedPressure_Pa, threshold_Pa2);
            detected(countIdx, frequencyIdx, trialIdx) = ...
                detectionResult.detected;
            detectionStatistic_Pa2(countIdx, frequencyIdx, trialIdx) = ...
                detectionResult.statistic_Pa2;
            detectionThreshold_Pa2(countIdx, frequencyIdx, trialIdx) = ...
                detectionResult.threshold_Pa2;

            estimatedAzimuth_deg(countIdx, frequencyIdx, trialIdx) = ...
                estimateAzimuthDelayAndSum(sensorPositions_m, ...
                observedPressure_Pa, cfg.sampling.sampleRate_Hz, ...
                cfg.environment.speedOfSound_mps, ...
                cfg.algorithm.candidateAzimuths_deg);
            azimuthError_deg(countIdx, frequencyIdx, trialIdx) = ...
                circularAngularError( ...
                estimatedAzimuth_deg(countIdx, frequencyIdx, trialIdx), ...
                trueAzimuth_deg);
        end
    end
    runtime_s(countIdx) = toc(countTimer);
end

detectionRate = zeros(numCounts, 1);
detectionRateLower95 = zeros(numCounts, 1);
detectionRateUpper95 = zeros(numCounts, 1);
fractionWithin15_deg = zeros(numCounts, 1);
medianAzimuthError_deg = zeros(numCounts, 1);
p25AzimuthError_deg = zeros(numCounts, 1);
p75AzimuthError_deg = zeros(numCounts, 1);
p95AzimuthError_deg = zeros(numCounts, 1);
improvementFromPrevious_deg = NaN(numCounts, 1);
diminishingReturnFlag = false(numCounts, 1);
for countIdx = 1:numCounts
    countDetected = reshape(detected(countIdx, :, :), [], 1);
    countError_deg = reshape(azimuthError_deg(countIdx, :, :), [], 1);
    detectionRate(countIdx) = mean(countDetected);
    [detectionRateLower95(countIdx), detectionRateUpper95(countIdx)] = ...
        calculateWilsonInterval(sum(countDetected), numel(countDetected));
    fractionWithin15_deg(countIdx) = mean(countError_deg <= 15);
    medianAzimuthError_deg(countIdx) = median(countError_deg);
    p25AzimuthError_deg(countIdx) = calculateEmpiricalPercentile( ...
        countError_deg, 0.25);
    p75AzimuthError_deg(countIdx) = calculateEmpiricalPercentile( ...
        countError_deg, 0.75);
    p95AzimuthError_deg(countIdx) = calculateEmpiricalPercentile(countError_deg, 0.95);
    if countIdx > 1
        improvementFromPrevious_deg(countIdx) = ...
            medianAzimuthError_deg(countIdx - 1) - ...
            medianAzimuthError_deg(countIdx);
        diminishingReturnFlag(countIdx) = ...
            improvementFromPrevious_deg(countIdx) >= 0 && ...
            improvementFromPrevious_deg(countIdx) < ...
            cfg.analysis.diminishingReturnImprovement_deg;
    end
end

results.configuration = cfg;
results.trialAzimuths_deg = trialAzimuths_deg;
results.azimuthError_deg = azimuthError_deg;
results.estimatedAzimuth_deg = estimatedAzimuth_deg;
results.detected = detected;
results.detectionStatistic_Pa2 = detectionStatistic_Pa2;
results.detectionThreshold_Pa2 = detectionThreshold_Pa2;
results.actualSNR_dB = actualSNR_dB;
results.summary = table(sensorCounts, detectionRate, detectionRateLower95, ...
    detectionRateUpper95, fractionWithin15_deg, medianAzimuthError_deg, ...
    p25AzimuthError_deg, p75AzimuthError_deg, p95AzimuthError_deg, ...
    runtime_s, improvementFromPrevious_deg, diminishingReturnFlag);
results.physicalChecks = table(physicalSensorCount, physicalFrequency_Hz, ...
    wavelength_m, nearestSpacing_m, spacingOverWavelength, aperture_m, ...
    apertureOverWavelength, likelySpatialAliasing, insufficientAperture);
results.representativeCase = ...
    createCustomerBenchmarkRepresentativeCase(cfg);
projectRoot = string(fileparts(fileparts(mfilename("fullpath"))));
results.metadata = createRunMetadata(projectRoot);
results.metadata.randomGenerator = "mt19937ar";
results.metadata.seedRule = ...
    "base seed plus deterministic count, frequency, and trial offsets";
results.metadata.model = "ideal spherical free-field propagation";
results.metadata.detector = ...
    "mean multichannel pressure-squared energy with independent calibration";
end
