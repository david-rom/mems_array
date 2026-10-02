function selection = selectSteeringWeights(response, steering, normalization)
%SELECTSTEERINGWEIGHTS Select the first maximum from an observation-derived scan.
%   Does not access the true source direction or optimize components separately.
%   The returned N-by-1 weights and normalization can be reused for accounting.
arguments
    response (1, :) double {mustBeFinite, mustBeNonnegative}
    steering (:, :) double {mustBeFinite}
    normalization (1, 1) string {mustBeMember(normalization, ["sum", "mean"])}
end
if isempty(response) || size(steering, 2) ~= numel(response) || isempty(steering)
    error("memsArray:SteeringResponseMismatch", "Scan response must match the steering grid.");
end
[selection.peakResponse, selection.index] = max(response);
selection.weights = steering(:, selection.index);
selection.normalization = normalization;
selection.rule = "first maximum of noisy-observation response";
end
