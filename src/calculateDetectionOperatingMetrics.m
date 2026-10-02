function metrics = calculateDetectionOperatingMetrics(h0Statistics_Pa2, ...
    h1Statistics_Pa2, threshold_Pa2, localizationError_deg, ...
    localizationTolerance_deg, confidenceLevel)
%CALCULATEDETECTIONOPERATINGMETRICS Summarize an independent evaluation.
%   Localization metrics are conditional on H1 detections. Joint success
%   is the fraction of every H1 trial that is both detected and localized
%   within the requested circular-error tolerance.

arguments
    h0Statistics_Pa2 (:, 1) double {mustBeFinite, mustBeNonnegative}
    h1Statistics_Pa2 (:, 1) double {mustBeFinite, mustBeNonnegative}
    threshold_Pa2 (1, 1) double {mustBeFinite, mustBeNonnegative}
    localizationError_deg (:, 1) double
    localizationTolerance_deg (1, 1) double {mustBeFinite, mustBePositive}
    confidenceLevel (1, 1) double {mustBeGreaterThan(confidenceLevel, 0), mustBeLessThan(confidenceLevel, 1)} = 0.95
end

if numel(localizationError_deg) ~= numel(h1Statistics_Pa2)
    error("memsArray:LocalizationTrialCountMismatch", ...
        "There must be one localization error for every H1 statistic.");
end

h0Detections = h0Statistics_Pa2 > threshold_Pa2;
h1Detections = h1Statistics_Pa2 > threshold_Pa2;
metrics.numH0Trials = numel(h0Statistics_Pa2);
metrics.numH1Trials = numel(h1Statistics_Pa2);
metrics.falseAlarmCount = sum(h0Detections);
metrics.detectionCount = sum(h1Detections);
[metrics.falseAlarmProbability, metrics.falseAlarmLower, metrics.falseAlarmUpper] = ...
    calculateBinomialRate(h0Detections, confidenceLevel);
[metrics.detectionProbability, metrics.detectionLower, metrics.detectionUpper] = ...
    calculateBinomialRate(h1Detections, confidenceLevel);

validDetected = h1Detections & isfinite(localizationError_deg);
detectedErrors_deg = localizationError_deg(validDetected);
if isempty(detectedErrors_deg)
    metrics.medianDetectedLocalizationError_deg = NaN;
    metrics.p95DetectedLocalizationError_deg = NaN;
    metrics.fractionDetectedWithinTolerance = NaN;
else
    distribution = summarizeErrorDistribution(detectedErrors_deg);
    metrics.medianDetectedLocalizationError_deg = distribution.median;
    metrics.p95DetectedLocalizationError_deg = distribution.p95;
    metrics.fractionDetectedWithinTolerance = ...
        mean(detectedErrors_deg <= localizationTolerance_deg);
end

jointSuccess = h1Detections & isfinite(localizationError_deg) & ...
    localizationError_deg <= localizationTolerance_deg;
metrics.jointSuccessCount = sum(jointSuccess);
metrics.jointDetectionLocalizationProbability = ...
    metrics.jointSuccessCount / metrics.numH1Trials;
[metrics.jointSuccessLower, metrics.jointSuccessUpper] = ...
    calculateWilsonInterval(metrics.jointSuccessCount, metrics.numH1Trials, ...
    confidenceLevel);
end
