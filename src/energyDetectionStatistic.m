function statistic_Pa2 = energyDetectionStatistic(pressure_Pa)
%ENERGYDETECTIONSTATISTIC Return mean multichannel pressure-squared energy.
%   PRESSURE_PA is sample-by-sensor in Pa. The scalar result is in Pa^2 and
%   averages across both samples and sensors.

arguments
    pressure_Pa (:, :) double {mustBeFinite}
end

statistic_Pa2 = mean(pressure_Pa.^2, "all");
end
