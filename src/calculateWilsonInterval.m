function [lowerBound, upperBound] = calculateWilsonInterval( ...
    numSuccesses, numTrials, confidenceLevel)
%CALCULATEWILSONINTERVAL Binomial Wilson score confidence interval.
%   No statistics toolbox is required. CONFIDENCELEVEL defaults to 0.95.

arguments
    numSuccesses (1, 1) double {mustBeInteger, mustBeNonnegative}
    numTrials (1, 1) double {mustBeInteger, mustBePositive}
    confidenceLevel (1, 1) double ...
        {mustBeGreaterThan(confidenceLevel, 0), ...
        mustBeLessThan(confidenceLevel, 1)} = 0.95
end

if numSuccesses > numTrials
    error("memsArray:SuccessCountExceedsTrials", ...
        "numSuccesses cannot exceed numTrials.");
end

tailProbability = (1 - confidenceLevel) / 2;
zScore = sqrt(2) * erfcinv(2 * tailProbability);
observedProportion = numSuccesses / numTrials;
denominator = 1 + zScore^2 / numTrials;
center = (observedProportion + zScore^2 / (2 * numTrials)) / denominator;
halfWidth = zScore * sqrt(observedProportion * ...
    (1 - observedProportion) / numTrials + zScore^2 / ...
    (4 * numTrials^2)) / denominator;
lowerBound = max(0, center - halfWidth);
upperBound = min(1, center + halfWidth);
end
