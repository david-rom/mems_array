function result = detectSignalEnergy(pressure_Pa, threshold_Pa2)
%DETECTSIGNALENERGY Compare multichannel energy with a fixed threshold.
%   PRESSURE_PA is sample-by-sensor. THRESHOLD_PA2 must be calibrated
%   independently; RESULT contains the statistic, threshold, and decision.

arguments
    pressure_Pa (:, :) double {mustBeFinite}
    threshold_Pa2 (1, 1) double {mustBeFinite, mustBeNonnegative}
end

result.statistic_Pa2 = energyDetectionStatistic(pressure_Pa);
result.threshold_Pa2 = threshold_Pa2;
result.detected = result.statistic_Pa2 > threshold_Pa2;
end
