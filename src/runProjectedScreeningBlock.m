function block = runProjectedScreeningBlock(cfg, context, inputSNR_dB, firstSeed)
%RUNPROJECTEDSCREENINGBLOCK Exact known-bin Gaussian observation distribution.
%   For integer-cycle tones below Nyquist and a rectangular record, each
%   real/imaginary component of the 2/M noise projection has variance
%   2*sigma_time^2/M. Mean removal does not change these non-DC bins.
%   This samples that distribution directly, not time-domain waveforms.
%   Physical propagation/clean coefficients remain those of the existing sim.
arguments
    cfg (1,1) struct
    context (1,1) struct
    inputSNR_dB (1,1) double {mustBeFinite}
    firstSeed (1,1) double {mustBeInteger,mustBeNonnegative}
end
timer = tic;
n = context.geometry.sensorCount;
numCal = cfg.monteCarlo.numCalibrationH0Trials;
numH0 = cfg.monteCarlo.numEvaluationH0Trials;
numH1 = numel(context.directions.azimuths_deg)*cfg.monteCarlo.numH1TrialsPerDirection;
if firstSeed+2>double(intmax("uint32")), error("memsArray:ScreeningSeedRange","Seed outside uint32 range."); end
noiseRms_Pa = cfg.signal.amplitudeRmsAt1m_Pa/10^(inputSNR_dB/20);
projectionStd_Pa = noiseRms_Pa*sqrt(2/context.numSamples);
calibration = gaussianCoefficients(n,numCal,projectionStd_Pa,firstSeed);
calStatistics = scanKnownToneCoefficients(calibration,context.steering);
threshold = calculateDetectionThresholds(calStatistics,cfg.analysis.falseAlarmProbability);
noiseH0 = gaussianCoefficients(n,numH0,projectionStd_Pa,firstSeed+1);
h0Statistics = scanKnownToneCoefficients(noiseH0,context.steering);
noiseH1 = gaussianCoefficients(n,numH1,projectionStd_Pa,firstSeed+2);
directionIndex = repelem((1:numel(context.directions.azimuths_deg)),cfg.monteCarlo.numH1TrialsPerDirection);
clean = context.cleanCoefficients_Pa(:,directionIndex);
[h1Statistics,selected] = scanKnownToneCoefficients(clean+noiseH1,context.steering);
weights = context.steering(:,selected);
signal = sum(clean.*weights,1).'/n;
noise = sum(noiseH1.*weights,1).'/n;
signalPower = abs(signal).^2/2; noisePower = abs(noise).^2/2;
crossTerm = real(signal.*conj(noise));
ref = cfg.powerAccounting.referenceMicrophone;
referenceSNR = calculatePowerSnr(abs(clean(ref,:)).'.^2/2,abs(noiseH1(ref,:)).'.^2/2);
outputSNR = calculatePowerSnr(signalPower,noisePower);
gain = outputSNR-referenceSNR;
azimuth = cfg.detectors.directionGrid.azimuths_deg(selected).';
elevation = cfg.detectors.directionGrid.elevations_deg(selected).';
trueAzimuth = context.directions.azimuths_deg(directionIndex).';
trueElevation = context.directions.elevations_deg(directionIndex).';
errors = zeros(numH1,1); azErrors = errors; verticalErrors = errors;
for k = 1:numH1
    value = calculateDirectionErrors(azimuth(k),elevation(k),trueAzimuth(k),trueElevation(k));
    errors(k) = value.totalAngularError_deg;
    azErrors(k) = value.azimuthError_deg;
    verticalErrors(k) = value.verticalError_deg;
end
h0Detected = h0Statistics>threshold; h1Detected = h1Statistics>threshold;
row = table(cfg.screening.group,context.geometry.configurationId,n,context.geometry.ringCount, ...
    context.frequency_Hz,inputSNR_dB,"beamformed-target-bin","target", ...
    VariableNames=["studyGroup","configurationId","sensorCount","ringCount","frequency_Hz","inputSNR_dB","detectorType","localizationFrequencySelection"]);
row.numCalibrationH0 = numCal; row.numH0 = numH0; row.numH1 = numH1;
row.numSourceDirections = numel(context.directions.azimuths_deg);
row.detectionCount = sum(h1Detected); row.falseAlarmCount = sum(h0Detected);
[row.detectionProbability,row.detectionLowerBound,row.detectionUpperBound] = calculateBinomialRate(h1Detected,cfg.analysis.confidenceLevel);
[row.falseAlarmProbability,row.falseAlarmLowerBound,row.falseAlarmUpperBound] = calculateBinomialRate(h0Detected,cfg.analysis.confidenceLevel);
row.nominalFalseAlarmProbability = cfg.analysis.falseAlarmProbability;
row.confidenceLevel = cfg.analysis.confidenceLevel;
row.threshold_Pa2 = threshold;
row.allTotalAngularErrorMedian_deg = median(errors);
row.allTotalAngularErrorP95_deg = calculateEmpiricalPercentile(errors,.95);
finiteAzimuthErrors = azErrors(isfinite(azErrors));
row.allAzimuthErrorMedian_deg = NaN; row.allAzimuthErrorP95_deg = NaN;
if ~isempty(finiteAzimuthErrors)
    row.allAzimuthErrorMedian_deg = median(finiteAzimuthErrors);
    row.allAzimuthErrorP95_deg = calculateEmpiricalPercentile(finiteAzimuthErrors,.95);
end
row.allVerticalErrorMedian_deg = median(verticalErrors);
row.allVerticalErrorP95_deg = calculateEmpiricalPercentile(verticalErrors,.95);
row.localizationMissingCount = sum(~isfinite(errors));
row.gainVsReferenceSameBandwidth_dBMedian = median(gain);
row.outputSNR_dBMedian = median(outputSNR);
row.observationDuration_s = cfg.signal.observationDuration_s;
row.sampleRate_Hz = cfg.sampling.sampleRate_Hz;
row.mediumName = cfg.environment.mediumName;
row.speedOfSound_mps = cfg.environment.speedOfSound_mps;
row.sourceRange_m = cfg.source.range_m;
row.sourceReferenceRms_Pa = cfg.signal.amplitudeRmsAt1m_Pa;
row.inputSNRReference = "nominal source-reference RMS versus full-band per-channel time noise";
row.numScanDirections = numel(cfg.detectors.directionGrid.azimuths_deg);
row.expectedH0FalseAlarms = numH0*cfg.analysis.falseAlarmProbability;
row.radialDiameter_m = context.geometry.metrics.radialDiameter_m;
row.axialHeight_m = context.geometry.metrics.axialHeight_m;
row.aperture_m = context.geometry.metrics.maximumPairwiseSeparation_m;
row.minimumSpacing_m = min(context.geometry.metrics.pairSpacings.distance_m);
row.wavelength_m = cfg.environment.speedOfSound_mps/context.frequency_Hz;
row.minimumSpacingOverWavelength = row.minimumSpacing_m/row.wavelength_m;
row.planarElevationSignAmbiguous = context.geometry.planarElevationSignAmbiguous;
row.linearDirectionAmbiguous = context.geometry.configurationId=="linear";
row.calibrationSeed = firstSeed; row.evaluationH0Seed = firstSeed+1; row.evaluationH1Seed = firstSeed+2;
row.maxPowerReconciliationResidual_Pa2 = max(abs(h1Statistics-signalPower-noisePower-crossTerm));
row.simulationConditionRuntime_s = toc(timer);
block.summary = row;
block.calibrationStatistics_Pa2 = calStatistics;
block.calibrationSeed = firstSeed;
trialIndex = [(1:numH0).';(1:numH1).'];
hypothesis = [repmat("H0",numH0,1);repmat("H1",numH1,1)];
datasetSeed = [repmat(firstSeed+1,numH0,1);repmat(firstSeed+2,numH1,1)];
block.trials = table(hypothesis,datasetSeed,trialIndex,[h0Statistics;h1Statistics], ...
    [h0Detected;h1Detected],[NaN(numH0,1);trueAzimuth],[NaN(numH0,1);trueElevation], ...
    [NaN(numH0,1);azimuth],[NaN(numH0,1);elevation],[NaN(numH0,1);errors], ...
    [zeros(numH0,1);signalPower],[h0Statistics;noisePower],[zeros(numH0,1);crossTerm], ...
    [NaN(numH0,1);gain],VariableNames=["hypothesis","datasetSeed","trialIndex","statistic_Pa2", ...
    "detected","trueAzimuth_deg","trueElevation_deg","estimatedAzimuth_deg","estimatedElevation_deg", ...
    "totalAngularError_deg","beamformedSignalPower_Pa2","beamformedNoisePower_Pa2","crossTerm_Pa2","gainVsReference_dB"]);
block.directionSummary = table(context.directions.azimuths_deg.',context.directions.elevations_deg.', ...
    VariableNames=["trueAzimuth_deg","trueElevation_deg"]);
block.directionSummary.numH1 = repmat(cfg.monteCarlo.numH1TrialsPerDirection,numel(context.directions.azimuths_deg),1);
block.directionSummary.detectionProbability = zeros(height(block.directionSummary),1);
block.directionSummary.totalAngularErrorMedian_deg = zeros(height(block.directionSummary),1);
block.directionSummary.totalAngularErrorP95_deg = zeros(height(block.directionSummary),1);
for k = 1:height(block.directionSummary)
    subset = directionIndex==k;
    block.directionSummary.detectionProbability(k) = mean(h1Detected(subset));
    block.directionSummary.totalAngularErrorMedian_deg(k) = median(errors(subset));
    block.directionSummary.totalAngularErrorP95_deg(k) = calculateEmpiricalPercentile(errors(subset),.95);
end
if isfield(cfg,"geometryStudy")
    block = addWaterLocalizationMetrics(block,cfg,context.geometry);
end
end

function coefficients = gaussianCoefficients(channels,trials,componentStd,seed)
stream = RandStream("mt19937ar","Seed",seed);
draws = randn(stream,2*channels,trials);
coefficients = componentStd*(draws(1:channels,:)+1i*draws(channels+1:end,:));
end
