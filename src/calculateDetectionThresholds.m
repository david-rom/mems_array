function thresholds_Pa2 = calculateDetectionThresholds( ...
    calibrationStatistics_Pa2, falseAlarmProbabilities)
%CALCULATEDETECTIONTHRESHOLDS Calibrate upper-tail empirical thresholds.
%   CALIBRATIONSTATISTICS_PA2 must contain independent H0 statistics.

arguments
    calibrationStatistics_Pa2 (:, 1) double {mustBeFinite, mustBeNonnegative}
    falseAlarmProbabilities (1, :) double {mustBeFinite}
end

if isempty(calibrationStatistics_Pa2)
    error("memsArray:EmptyCalibrationStatistics", ...
        "At least one calibration statistic is required.");
end
if any(falseAlarmProbabilities <= 0) || ...
        any(falseAlarmProbabilities >= 1)
    error("memsArray:InvalidFalseAlarmProbability", ...
        "False-alarm probabilities must be strictly between zero and one.");
end

thresholds_Pa2 = zeros(size(falseAlarmProbabilities));
for probabilityIdx = 1:numel(falseAlarmProbabilities)
    thresholds_Pa2(probabilityIdx) = calculateEmpiricalPercentile( ...
        calibrationStatistics_Pa2, ...
        1 - falseAlarmProbabilities(probabilityIdx));
end
end
