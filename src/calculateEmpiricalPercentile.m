function percentileValue = calculateEmpiricalPercentile(values, probability)
%CALCULATEEMPIRICALPERCENTILE Linear-interpolated percentile without toolboxes.
%   VALUES is a finite column vector and PROBABILITY is in [0, 1]. The
%   result uses linear interpolation between adjacent sorted observations.

arguments
    values (:, 1) double {mustBeFinite}
    probability (1, 1) double {mustBeFinite, mustBeGreaterThanOrEqual(probability, 0), mustBeLessThanOrEqual(probability, 1)}
end

if isempty(values)
    error("memsArray:EmptyPercentileInput", "values must not be empty.");
end

sortedValues = sort(values);
position = 1 + (numel(sortedValues) - 1) * probability;
lowerIndex = floor(position);
upperIndex = ceil(position);
fraction = position - lowerIndex;
percentileValue = sortedValues(lowerIndex) + fraction * ...
    (sortedValues(upperIndex) - sortedValues(lowerIndex));
end
