function results = runDesignStudy(cfg)
%RUNDESIGNSTUDY Run the bounded free-field array comparison.
%   The study uses deterministic condition-indexed seeds, a common
%   frequency-domain delay-and-sum azimuth scan, and checkpoint files per
%   shape/count design. Runtime is intentionally excluded from numerical
%   repeatability comparisons.

arguments
    cfg (1, 1) struct
end

validateDesignStudyConfig(cfg);
projectRoot = string(fileparts(fileparts(mfilename("fullpath"))));
outputDirectory = resolveProjectPath(projectRoot, cfg.output.directory);
checkpointDirectory = fullfile(outputDirectory, "checkpoints");
if ~isfolder(checkpointDirectory)
    mkdir(checkpointDirectory);
end

priorFullMatrixRuntime_s = NaN;
priorResultsPath = fullfile(outputDirectory, "design_study_results.mat");
if isfile(priorResultsPath)
    prior = load(priorResultsPath, "results");
    if isfield(prior, "results") && isfield(prior.results, "metadata") && ...
            isfield(prior.results.metadata, "fullMatrixWallClockRuntime_s")
        if isfield(prior.results, "configuration") && isequaln(prior.results.configuration, cfg) && ...
                isfield(prior.results.metadata, "reportingVersion") && ...
                prior.results.metadata.reportingVersion == "descriptive-v1"
            priorFullMatrixRuntime_s = prior.results.metadata.fullMatrixWallClockRuntime_s;
        end
    end
end

studyTimer = tic;
trials = table();
numLoadedCheckpoints = 0;
for shapeIdx = 1:numel(cfg.array.shapes)
    for countIdx = 1:numel(cfg.array.sensorCounts)
        shape = cfg.array.shapes(shapeIdx);
        numSensors = cfg.array.sensorCounts(countIdx);
        checkpointPath = fullfile(checkpointDirectory, sprintf( ...
            "checkpoint_%s_%d_shared_processing_v1.mat", replace(shape, "-", "_"), numSensors));
        useCheckpoint = false;
        if cfg.execution.resumeFromCheckpoints && isfile(checkpointPath)
            checkpoint = load(checkpointPath, "designTrials", "checkpointCfg", "checkpointAlgorithmVersion");
            useCheckpoint = isfield(checkpoint, "checkpointCfg") && ...
                isequaln(checkpoint.checkpointCfg, cfg) && ...
                isfield(checkpoint, "designTrials") && ...
                ismember("noiseOnlyDetected", string(checkpoint.designTrials.Properties.VariableNames)) && ...
                isfield(checkpoint, "checkpointAlgorithmVersion") && ...
                checkpoint.checkpointAlgorithmVersion == "shared-processing-v1";
        end
        if useCheckpoint
            designTrials = checkpoint.designTrials;
            numLoadedCheckpoints = numLoadedCheckpoints + 1;
        else
            designTrials = runOneDesign(cfg, shapeIdx, countIdx);
            checkpointCfg = cfg;
            checkpointAlgorithmVersion = "shared-processing-v1";
            save(checkpointPath, "designTrials", "checkpointCfg", "checkpointAlgorithmVersion", "-v7.3");
        end
        % The study has only 15 bounded design blocks; incremental table
        % concatenation keeps checkpoint loading simple and readable.
        trials = [trials; designTrials]; %#ok<AGROW>
    end
end

summary = summarizeTrials(trials, cfg);
summary.isParetoEfficient = identifyParetoRows(summary, cfg);
marginalReturns = calculateMarginalReturns(summary, cfg);
representativeScans = createRepresentativeScans(cfg);

results.configuration = cfg;
results.trials = trials;
results.summary = summary;
results.marginalReturns = marginalReturns;
results.representativeScans = representativeScans;
results.metadata = createRunMetadata(projectRoot);
results.metadata.randomGenerator = "mt19937ar";
results.metadata.seedRule = ...
    "base + linear condition index over shape, count, frequency, SNR, " + ...
    "azimuth, and noise realization";
results.metadata.algorithm = "single-bin frequency-domain delay-and-sum";
results.metadata.fractionalDelay = "dsp.VariableFractionalDelay Farrow";
results.metadata.currentInvocationRuntime_s = toc(studyTimer);
results.metadata.totalTrialRuntime_s = sum(trials.runtime_s);
results.metadata.numLoadedCheckpoints = numLoadedCheckpoints;
if numLoadedCheckpoints == 0
    results.metadata.fullMatrixWallClockRuntime_s = ...
        results.metadata.currentInvocationRuntime_s;
else
    results.metadata.fullMatrixWallClockRuntime_s = priorFullMatrixRuntime_s;
end
results.metadata.totalStudyRuntime_s = ...
    results.metadata.fullMatrixWallClockRuntime_s;
keys = ["arrayShape", "sensorCount", "frequency_Hz", "inputSNR_dB"];
h1 = trials(:, keys);
h1.detectorType = repmat("multichannel-energy", height(trials), 1);
h1.hypothesis = repmat("H1", height(trials), 1);
h1.detected = trials.detected;
h1.localizationError_deg = trials.circularAngularError_deg;
h1.trueAzimuth_deg = trials.trueAzimuth_deg;
h1.randomSeed = trials.randomSeed;
h1.trialIndex = trials.trialIdentifier;
h1.actualSNR_dB = trials.actualSNR_dB;
h1.threshold_Pa2 = trials.detectionThreshold_Pa2;
h0 = h1;
h0.hypothesis(:) = "H0";
h0.detected = trials.noiseOnlyDetected;
h0.localizationError_deg(:) = NaN;
h0.trueAzimuth_deg(:) = NaN;
h0.randomSeed = trials.noiseOnlySeed;
h0.actualSNR_dB(:) = NaN;
timing = summary(:, keys);
timing.detectorType = repmat("multichannel-energy", height(summary), 1);
timing.runtimePerObservation_s = summary.runtimePerTrial_s / 2;
timing.conditionRuntime_s = summary.totalRuntime_s;
timing.nominalFalseAlarmProbability = repmat(cfg.algorithm.falseAlarmProbability, height(timing), 1);
results.performance = summarizeDescriptivePerformance([h0; h1], 0.95, timing);
results.performance.conditions.nominalFalseAlarmProbability = repmat(cfg.algorithm.falseAlarmProbability, height(summary), 1);
results.metadata.reportingVersion = "descriptive-v1";
results.metadata.reportingTotalRuntime_s = toc(studyTimer);
results.metadata.reportingTimingDefinition = ...
    "combined H1/H0 generation and processing time divided by two observations; source propagation, representative scans and export excluded; reused checkpoint times belong to their original invocation";
results.metadata.noiseEvaluationSeedRule = "H1 seed + 3000000; independent H0 evaluation";

end

function designTrials = runOneDesign(cfg, shapeIdx, countIdx)
shape = cfg.array.shapes(shapeIdx);
numSensors = cfg.array.sensorCounts(countIdx);
sensorPositions_m = generateArrayGeometry( ...
    shape, numSensors, cfg.array.maxDiameter_m);
numRows = numel(cfg.signal.frequencies_Hz) * ...
    numel(cfg.noise.inputSNR_dB) * numel(cfg.source.azimuths_deg) * ...
    cfg.monteCarlo.noiseRealizationsPerAzimuth;

arrayShape = strings(numRows, 1);
sensorCount = zeros(numRows, 1);
frequency_Hz = zeros(numRows, 1);
inputSNR_dB = zeros(numRows, 1);
trueAzimuth_deg = zeros(numRows, 1);
estimatedAzimuth_deg = zeros(numRows, 1);
circularAngularError_deg = zeros(numRows, 1);
detected = false(numRows, 1);
detectionStatistic_Pa2 = zeros(numRows, 1);
detectionThreshold_Pa2 = zeros(numRows, 1);
normalizedBeamformerPeak = zeros(numRows, 1);
secondHighestDistinctPeak = zeros(numRows, 1);
peakToSidelobeRatio_dB = zeros(numRows, 1);
beamwidth3dB_deg = zeros(numRows, 1);
spatialAliasingFlag = false(numRows, 1);
insufficientApertureFlag = false(numRows, 1);
wavelength_m = zeros(numRows, 1);
nearestNeighborSpacing_m = zeros(numRows, 1);
spacingOverWavelength = zeros(numRows, 1);
aperture_m = zeros(numRows, 1);
apertureOverWavelength = zeros(numRows, 1);
runtime_s = zeros(numRows, 1);
randomSeed = zeros(numRows, 1);
trialIdentifier = zeros(numRows, 1);
noiseRealization = zeros(numRows, 1);
actualSNR_dB = zeros(numRows, 1);
noiseOnlyDetected = false(numRows, 1);
noiseOnlyStatistic_Pa2 = zeros(numRows, 1);
noiseOnlySeed = zeros(numRows, 1);

row = 0;
for frequencyIdx = 1:numel(cfg.signal.frequencies_Hz)
    currentFrequency_Hz = cfg.signal.frequencies_Hz(frequencyIdx);
    metrics = calculateArraySamplingMetrics(sensorPositions_m, ...
        currentFrequency_Hz, cfg.environment.speedOfSound_mps);
    duration_s = max(cfg.signal.minimumDuration_s, ...
        cfg.signal.minimumCycles / currentFrequency_Hz);
    for azimuthIdx = 1:numel(cfg.source.azimuths_deg)
        currentAzimuth_deg = mod(cfg.source.azimuths_deg(azimuthIdx) + ...
            cfg.source.angularOffset_deg, 360);
        cleanPressure_Pa = simulateCleanObservation(cfg, sensorPositions_m, ...
            currentFrequency_Hz, currentAzimuth_deg, duration_s);
        for snrIdx = 1:numel(cfg.noise.inputSNR_dB)
            currentSNR_dB = cfg.noise.inputSNR_dB(snrIdx);
            for noiseIdx = 1:cfg.monteCarlo.noiseRealizationsPerAzimuth
                row = row + 1;
                conditionId = conditionIdentifier(cfg, shapeIdx, countIdx, ...
                    frequencyIdx, snrIdx, azimuthIdx, noiseIdx);
                currentSeed = cfg.random.seed + conditionId;
                trialTimer = tic;
                [observedPressure_Pa, ~, measuredSNR_dB, noiseRms_Pa] = ...
                    addIndependentSensorNoise(cleanPressure_Pa, "snr", ...
                    currentSNR_dB, cfg.environment.referencePressure_Pa, ...
                    currentSeed);
                observedPressure_Pa = applySensorMismatch( ...
                    observedPressure_Pa, cfg, currentSeed + 2000000);
                threshold_Pa2 = estimateNoiseEnergyThreshold(noiseRms_Pa, ...
                    size(observedPressure_Pa, 1), numSensors, 1, ...
                    cfg.algorithm.falseAlarmProbability, ...
                    currentSeed + 1000000, "analytical");
                detectionResult = detectSignalEnergy( ...
                    observedPressure_Pa, threshold_Pa2);
                h0Seed = currentSeed + 3000000;
                h0Pressure_Pa = generateDetectionObservation(zeros(size(cleanPressure_Pa)), ...
                    noiseRms_Pa, "H0", h0Seed);
                h0Pressure_Pa = applySensorMismatch(h0Pressure_Pa, cfg, currentSeed + 2000000);
                h0Result = detectSignalEnergy(h0Pressure_Pa, threshold_Pa2);
                noiseOnlyDetected(row) = h0Result.detected;
                noiseOnlyStatistic_Pa2(row) = h0Result.statistic_Pa2;
                noiseOnlySeed(row) = h0Seed;
                [estimated_deg, scanResponse] = estimateAzimuthDelayAndSum( ...
                    sensorPositions_m, observedPressure_Pa, ...
                    cfg.sampling.sampleRate_Hz, ...
                    cfg.environment.speedOfSound_mps, ...
                    cfg.algorithm.candidateAzimuths_deg);
                scanMetrics = calculateAzimuthScanMetrics(scanResponse, ...
                    cfg.algorithm.candidateAzimuths_deg, ...
                    cfg.algorithm.distinctPeakSeparation_deg);

                arrayShape(row) = shape;
                sensorCount(row) = numSensors;
                frequency_Hz(row) = currentFrequency_Hz;
                inputSNR_dB(row) = currentSNR_dB;
                trueAzimuth_deg(row) = currentAzimuth_deg;
                estimatedAzimuth_deg(row) = estimated_deg;
                circularAngularError_deg(row) = circularAngularError( ...
                    estimated_deg, currentAzimuth_deg);
                detected(row) = detectionResult.detected;
                detectionStatistic_Pa2(row) = detectionResult.statistic_Pa2;
                detectionThreshold_Pa2(row) = detectionResult.threshold_Pa2;
                normalizedBeamformerPeak(row) = scanMetrics.normalizedPeak;
                secondHighestDistinctPeak(row) = ...
                    scanMetrics.secondHighestDistinctPeak;
                peakToSidelobeRatio_dB(row) = ...
                    scanMetrics.peakToSidelobeRatio_dB;
                beamwidth3dB_deg(row) = scanMetrics.beamwidth3dB_deg;
                spatialAliasingFlag(row) = metrics.likelySpatialAliasing;
                insufficientApertureFlag(row) = metrics.insufficientAperture;
                wavelength_m(row) = metrics.wavelength_m;
                nearestNeighborSpacing_m(row) = metrics.nearestSpacing_m;
                spacingOverWavelength(row) = metrics.spacingOverWavelength;
                aperture_m(row) = metrics.aperture_m;
                apertureOverWavelength(row) = metrics.apertureOverWavelength;
                runtime_s(row) = toc(trialTimer);
                randomSeed(row) = currentSeed;
                trialIdentifier(row) = conditionId;
                noiseRealization(row) = noiseIdx;
                actualSNR_dB(row) = measuredSNR_dB;
            end
        end
    end
end

designTrials = table(arrayShape, sensorCount, frequency_Hz, inputSNR_dB, ...
    trueAzimuth_deg, estimatedAzimuth_deg, circularAngularError_deg, ...
    detected, detectionStatistic_Pa2, detectionThreshold_Pa2, ...
    normalizedBeamformerPeak, secondHighestDistinctPeak, ...
    peakToSidelobeRatio_dB, beamwidth3dB_deg, spatialAliasingFlag, ...
    insufficientApertureFlag, wavelength_m, nearestNeighborSpacing_m, ...
    spacingOverWavelength, aperture_m, apertureOverWavelength, runtime_s, ...
    randomSeed, trialIdentifier, noiseRealization, actualSNR_dB, ...
    noiseOnlyDetected, noiseOnlyStatistic_Pa2, noiseOnlySeed);
end

function cleanPressure_Pa = simulateCleanObservation(cfg, sensorPositions_m, ...
    frequency_Hz, azimuth_deg, duration_s)
sourcePosition_m = sourcePositionFromAngles(cfg.source.range_m, ...
    azimuth_deg, cfg.source.elevation_deg);
distances_m = sqrt(sum((sensorPositions_m - sourcePosition_m).^2, 2));
maximumDelay_s = max(distances_m) / cfg.environment.speedOfSound_mps;
numObservationSamples = round(duration_s * cfg.sampling.sampleRate_Hz);
startIdx = ceil(maximumDelay_s * cfg.sampling.sampleRate_Hz) + 1;
numFullSamples = startIdx + numObservationSamples + 2;
fullDuration_s = numFullSamples / cfg.sampling.sampleRate_Hz;
[time_s, sourcePressureAt1m_Pa] = generateNarrowbandSource( ...
    cfg.sampling.sampleRate_Hz, frequency_Hz, fullDuration_s, ...
    sqrt(2) * cfg.signal.amplitudeRmsAt1m_Pa, cfg.signal.phase_rad);
receivedPressure_Pa = propagatePointSourceFreeField(time_s, ...
    sourcePressureAt1m_Pa, sourcePosition_m, sensorPositions_m, ...
    cfg.environment.speedOfSound_mps, cfg.algorithm.fractionalDelayMethod);
cleanPressure_Pa = receivedPressure_Pa( ...
    startIdx:(startIdx + numObservationSamples - 1), :);
end

function observedPressure_Pa = applySensorMismatch( ...
    observedPressure_Pa, cfg, randomSeed)
if ~cfg.sensorMismatch.enabled
    return;
end
randomStream = RandStream("mt19937ar", Seed=randomSeed);
gain_dB = cfg.sensorMismatch.gainStd_dB * ...
    randn(randomStream, 1, size(observedPressure_Pa, 2));
observedPressure_Pa = observedPressure_Pa .* 10.^(gain_dB / 20);
end

function summary = summarizeTrials(trials, cfg)
numRows = numel(cfg.array.shapes) * numel(cfg.array.sensorCounts) * ...
    numel(cfg.signal.frequencies_Hz) * numel(cfg.noise.inputSNR_dB);
arrayShape = strings(numRows, 1);
sensorCount = zeros(numRows, 1);
frequency_Hz = zeros(numRows, 1);
inputSNR_dB = zeros(numRows, 1);
detectionProbability = zeros(numRows, 1);
detectionProbabilityLower95 = zeros(numRows, 1);
detectionProbabilityUpper95 = zeros(numRows, 1);
medianAngularError_deg = zeros(numRows, 1);
p25AngularError_deg = zeros(numRows, 1);
p75AngularError_deg = zeros(numRows, 1);
p95AngularError_deg = zeros(numRows, 1);
worstCaseAngularError_deg = zeros(numRows, 1);
fractionErrorGreaterThan15 = zeros(numRows, 1);
catastrophicErrorRate = zeros(numRows, 1);
medianPeakToSidelobeRatio_dB = zeros(numRows, 1);
medianBeamwidth3dB_deg = zeros(numRows, 1);
totalRuntime_s = zeros(numRows, 1);
runtimePerTrial_s = zeros(numRows, 1);
spatialAliasingFlag = false(numRows, 1);
insufficientApertureFlag = false(numRows, 1);

row = 0;
for shape = cfg.array.shapes
    for count = cfg.array.sensorCounts
        for frequency = cfg.signal.frequencies_Hz
            for snr = cfg.noise.inputSNR_dB
                row = row + 1;
                mask = trials.arrayShape == shape & ...
                    trials.sensorCount == count & ...
                    trials.frequency_Hz == frequency & ...
                    trials.inputSNR_dB == snr;
                selected = trials(mask, :);
                errors_deg = selected.circularAngularError_deg;
                arrayShape(row) = shape;
                sensorCount(row) = count;
                frequency_Hz(row) = frequency;
                inputSNR_dB(row) = snr;
                [detectionProbability(row), detectionProbabilityLower95(row), ...
                    detectionProbabilityUpper95(row)] = calculateBinomialRate(selected.detected);
                distribution = summarizeErrorDistribution(errors_deg);
                medianAngularError_deg(row) = distribution.median;
                p25AngularError_deg(row) = distribution.p25;
                p75AngularError_deg(row) = distribution.p75;
                p95AngularError_deg(row) = distribution.p95;
                worstCaseAngularError_deg(row) = distribution.maximum;
                fractionErrorGreaterThan15(row) = mean(errors_deg > 15);
                catastrophicErrorRate(row) = mean(errors_deg > 30);
                medianPeakToSidelobeRatio_dB(row) = median( ...
                    selected.peakToSidelobeRatio_dB);
                medianBeamwidth3dB_deg(row) = median( ...
                    selected.beamwidth3dB_deg);
                totalRuntime_s(row) = sum(selected.runtime_s);
                runtimePerTrial_s(row) = mean(selected.runtime_s);
                spatialAliasingFlag(row) = selected.spatialAliasingFlag(1);
                insufficientApertureFlag(row) = ...
                    selected.insufficientApertureFlag(1);
            end
        end
    end
end

summary = table(arrayShape, sensorCount, frequency_Hz, inputSNR_dB, ...
    detectionProbability, detectionProbabilityLower95, ...
    detectionProbabilityUpper95, medianAngularError_deg, ...
    p25AngularError_deg, p75AngularError_deg, p95AngularError_deg, ...
    worstCaseAngularError_deg, fractionErrorGreaterThan15, ...
    catastrophicErrorRate, medianPeakToSidelobeRatio_dB, ...
    medianBeamwidth3dB_deg, totalRuntime_s, runtimePerTrial_s, ...
    spatialAliasingFlag, insufficientApertureFlag);
end

function isParetoEfficient = identifyParetoRows(summary, cfg)
isParetoEfficient = false(height(summary), 1);
for frequency = cfg.signal.frequencies_Hz
    for snr = cfg.noise.inputSNR_dB
        groupRows = find(summary.frequency_Hz == frequency & ...
            summary.inputSNR_dB == snr);
        for candidateIdx = 1:numel(groupRows)
            candidate = summary(groupRows(candidateIdx), :);
            dominated = false;
            for comparisonIdx = 1:numel(groupRows)
                if comparisonIdx == candidateIdx
                    continue;
                end
                comparison = summary(groupRows(comparisonIdx), :);
                noWorse = comparison.sensorCount <= candidate.sensorCount && ...
                    comparison.p95AngularError_deg <= ...
                    candidate.p95AngularError_deg && ...
                    comparison.detectionProbability >= ...
                    candidate.detectionProbability;
                strictlyBetter = comparison.sensorCount < candidate.sensorCount || ...
                    comparison.p95AngularError_deg < ...
                    candidate.p95AngularError_deg || ...
                    comparison.detectionProbability > ...
                    candidate.detectionProbability;
                if noWorse && strictlyBetter
                    dominated = true;
                    break;
                end
            end
            isParetoEfficient(groupRows(candidateIdx)) = ~dominated;
        end
    end
end
end

function marginal = calculateMarginalReturns(summary, cfg)
numRows = numel(cfg.array.shapes) * numel(cfg.signal.frequencies_Hz) * ...
    numel(cfg.noise.inputSNR_dB) * (numel(cfg.array.sensorCounts) - 1);
arrayShape = strings(numRows, 1);
frequency_Hz = zeros(numRows, 1);
inputSNR_dB = zeros(numRows, 1);
fromSensorCount = zeros(numRows, 1);
toSensorCount = zeros(numRows, 1);
detectionProbabilityImprovement = zeros(numRows, 1);
medianErrorReduction_deg = zeros(numRows, 1);
p95ErrorReduction_deg = zeros(numRows, 1);
catastrophicRateReduction = zeros(numRows, 1);
beamwidthReduction_deg = zeros(numRows, 1);
runtimeCostIncrease_s = zeros(numRows, 1);
interpretation = strings(numRows, 1);
performanceTrend = strings(numRows, 1);
limitingRegime = strings(numRows, 1);

row = 0;
for shape = cfg.array.shapes
    for frequency = cfg.signal.frequencies_Hz
        for snr = cfg.noise.inputSNR_dB
            for countIdx = 2:numel(cfg.array.sensorCounts)
                row = row + 1;
                previousCount = cfg.array.sensorCounts(countIdx - 1);
                currentCount = cfg.array.sensorCounts(countIdx);
                previous = summary(summary.arrayShape == shape & ...
                    summary.sensorCount == previousCount & ...
                    summary.frequency_Hz == frequency & ...
                    summary.inputSNR_dB == snr, :);
                current = summary(summary.arrayShape == shape & ...
                    summary.sensorCount == currentCount & ...
                    summary.frequency_Hz == frequency & ...
                    summary.inputSNR_dB == snr, :);
                arrayShape(row) = shape;
                frequency_Hz(row) = frequency;
                inputSNR_dB(row) = snr;
                fromSensorCount(row) = previousCount;
                toSensorCount(row) = currentCount;
                detectionProbabilityImprovement(row) = ...
                    current.detectionProbability - previous.detectionProbability;
                medianErrorReduction_deg(row) = ...
                    previous.medianAngularError_deg - ...
                    current.medianAngularError_deg;
                p95ErrorReduction_deg(row) = previous.p95AngularError_deg - ...
                    current.p95AngularError_deg;
                catastrophicRateReduction(row) = ...
                    previous.catastrophicErrorRate - ...
                    current.catastrophicErrorRate;
                beamwidthReduction_deg(row) = ...
                    previous.medianBeamwidth3dB_deg - ...
                    current.medianBeamwidth3dB_deg;
                runtimeCostIncrease_s(row) = ...
                    current.runtimePerTrial_s - previous.runtimePerTrial_s;
                [performanceTrend(row), limitingRegime(row)] = ...
                    classifyMarginalReturn(current, ...
                    p95ErrorReduction_deg(row), ...
                    catastrophicRateReduction(row), ...
                    medianErrorReduction_deg(row), cfg);
                if limitingRegime(row) == "none"
                    interpretation(row) = performanceTrend(row);
                else
                    interpretation(row) = performanceTrend(row) + "; " + ...
                        limitingRegime(row);
                end
            end
        end
    end
end

marginal = table(arrayShape, frequency_Hz, inputSNR_dB, ...
    fromSensorCount, toSensorCount, detectionProbabilityImprovement, ...
    medianErrorReduction_deg, p95ErrorReduction_deg, ...
    catastrophicRateReduction, beamwidthReduction_deg, ...
    runtimeCostIncrease_s, performanceTrend, limitingRegime, interpretation);
end

function [performanceTrend, limitingRegime] = classifyMarginalReturn( ...
    current, p95Reduction_deg, ...
    catastrophicReduction, medianReduction_deg, cfg)
scanStep_deg = median(diff(cfg.algorithm.candidateAzimuths_deg));
if current.insufficientApertureFlag
    limitingRegime = "insufficient aperture";
elseif current.spatialAliasingFlag
    limitingRegime = "spatial aliasing risk";
else
    limitingRegime = "none";
end
if p95Reduction_deg < -scanStep_deg || catastrophicReduction < -0.05
    performanceTrend = "performance became worse";
elseif p95Reduction_deg >= 5 || catastrophicReduction >= 0.10
    performanceTrend = "large improvement";
elseif current.medianAngularError_deg <= scanStep_deg && ...
        abs(medianReduction_deg) <= scanStep_deg
    performanceTrend = "limited by scan resolution";
elseif abs(p95Reduction_deg) < scanStep_deg && ...
        abs(catastrophicReduction) < 0.02
    performanceTrend = "negligible improvement";
else
    performanceTrend = "moderate or mixed improvement";
end
end

function representativeScans = createRepresentativeScans(cfg)
cases = {"Multiple-ring example", "multiple-ring", 32, 10000, 10; ...
    "Low-frequency circular example", "circular", 32, 100, 10; ...
    "Sparse high-frequency circular example", "circular", 4, 60000, 10};
representativeScans = repmat(struct(), size(cases, 1), 1);
for caseIdx = 1:size(cases, 1)
    label = string(cases{caseIdx, 1});
    shape = string(cases{caseIdx, 2});
    count = cases{caseIdx, 3};
    requestedFrequency_Hz = cases{caseIdx, 4};
    requestedSNR_dB = cases{caseIdx, 5};
    shapeIdx = find(cfg.array.shapes == shape, 1);
    countIdx = find(cfg.array.sensorCounts == count, 1);
    [~, frequencyIdx] = min(abs( ...
        cfg.signal.frequencies_Hz - requestedFrequency_Hz));
    [~, snrIdx] = min(abs(cfg.noise.inputSNR_dB - requestedSNR_dB));
    frequency_Hz = cfg.signal.frequencies_Hz(frequencyIdx);
    snr_dB = cfg.noise.inputSNR_dB(snrIdx);
    azimuthIdx = 1;
    noiseIdx = 1;
    trueAzimuth_deg = mod(cfg.source.azimuths_deg(azimuthIdx) + ...
        cfg.source.angularOffset_deg, 360);
    positions_m = generateArrayGeometry(shape, count, ...
        cfg.array.maxDiameter_m);
    duration_s = max(cfg.signal.minimumDuration_s, ...
        cfg.signal.minimumCycles / frequency_Hz);
    cleanPressure_Pa = simulateCleanObservation(cfg, positions_m, ...
        frequency_Hz, trueAzimuth_deg, duration_s);
    conditionId = conditionIdentifier(cfg, shapeIdx, countIdx, ...
        frequencyIdx, snrIdx, azimuthIdx, noiseIdx);
    seed = cfg.random.seed + conditionId;
    observedPressure_Pa = addIndependentSensorNoise(cleanPressure_Pa, ...
        "snr", snr_dB, cfg.environment.referencePressure_Pa, seed);
    [estimatedAzimuth_deg, scanResponse] = estimateAzimuthDelayAndSum( ...
        positions_m, observedPressure_Pa, cfg.sampling.sampleRate_Hz, ...
        cfg.environment.speedOfSound_mps, ...
        cfg.algorithm.candidateAzimuths_deg);
    representativeScans(caseIdx).label = label;
    representativeScans(caseIdx).arrayShape = shape;
    representativeScans(caseIdx).sensorCount = count;
    representativeScans(caseIdx).frequency_Hz = frequency_Hz;
    representativeScans(caseIdx).inputSNR_dB = snr_dB;
    representativeScans(caseIdx).trueAzimuth_deg = trueAzimuth_deg;
    representativeScans(caseIdx).estimatedAzimuth_deg = estimatedAzimuth_deg;
    representativeScans(caseIdx).candidateAzimuths_deg = ...
        cfg.algorithm.candidateAzimuths_deg;
    representativeScans(caseIdx).scanResponse = scanResponse;
end
end

function conditionId = conditionIdentifier(cfg, shapeIdx, countIdx, ...
    frequencyIdx, snrIdx, azimuthIdx, noiseIdx)
indices = [shapeIdx, countIdx, frequencyIdx, snrIdx, azimuthIdx, noiseIdx];
sizes = [numel(cfg.array.shapes), numel(cfg.array.sensorCounts), ...
    numel(cfg.signal.frequencies_Hz), numel(cfg.noise.inputSNR_dB), ...
    numel(cfg.source.azimuths_deg), ...
    cfg.monteCarlo.noiseRealizationsPerAzimuth];
conditionId = indices(1) - 1;
for idx = 2:numel(indices)
    conditionId = conditionId * sizes(idx) + indices(idx) - 1;
end
conditionId = conditionId + 1;
end
