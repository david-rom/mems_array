function [estimate, lowerBound, upperBound] = calculateBinomialRate(decisions, confidenceLevel)
%CALCULATEBINOMIALRATE Observed fraction and Wilson confidence bounds.
%   Empty evaluation sets are unavailable (NaN), not a zero probability.
arguments
    decisions (:, 1) logical
    confidenceLevel (1, 1) double {mustBeGreaterThan(confidenceLevel, 0), mustBeLessThan(confidenceLevel, 1)} = 0.95
end
estimate = NaN;
lowerBound = NaN;
upperBound = NaN;
if ~isempty(decisions)
    estimate = mean(decisions);
    [lowerBound, upperBound] = calculateWilsonInterval(sum(decisions), numel(decisions), confidenceLevel);
end
end
