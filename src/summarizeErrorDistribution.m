function distribution = summarizeErrorDistribution(errors)
%SUMMARIZEERRORDISTRIBUTION Descriptive finite-error statistics in input units.
%   Invalid/missing estimates are counted, excluded from quantiles, never zeroed.
%   Empty distributions are NaN. Quantiles use calculateEmpiricalPercentile.
arguments
    errors (:, 1) double
end
distribution.numValid = sum(isfinite(errors));
distribution.numMissing = sum(~isfinite(errors));
values = errors(isfinite(errors));
distribution.minimum = NaN;
distribution.median = NaN;
distribution.p25 = NaN;
distribution.p75 = NaN;
distribution.p95 = NaN;
distribution.maximum = NaN;
if isempty(values)
    return
end
distribution.minimum = min(values);
distribution.median = median(values);
distribution.p25 = calculateEmpiricalPercentile(values, 0.25);
distribution.p75 = calculateEmpiricalPercentile(values, 0.75);
distribution.p95 = calculateEmpiricalPercentile(values, 0.95);
distribution.maximum = max(values);
end
