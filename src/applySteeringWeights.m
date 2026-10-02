function combined = applySteeringWeights(channelCoefficients, weights, normalization)
%APPLYSTEERINGWEIGHTS Apply the same explicit weights to channel components.
%   N-by-1 coefficients and N-by-D weights produce 1-by-D combined values.
%   Transpose is non-conjugating; complex conjugation belongs in the supplied
%   steering convention. "mean" divides the coherent sum by sensor count.
%   Reuse selected weights AND normalization for clean signal, noise and mixture.
arguments
    channelCoefficients (:, 1) double {mustBeFinite}
    weights (:, :) double {mustBeFinite}
    normalization (1, 1) string {mustBeMember(normalization, ["sum", "mean"])} = "mean"
end
if isempty(channelCoefficients) || size(weights, 1) ~= numel(channelCoefficients) || isempty(weights)
    error("memsArray:SteeringChannelMismatch", "Weights must match the nonempty channel vector.");
end
combined = channelCoefficients.' * weights;
if normalization == "mean"
    combined = combined / numel(channelCoefficients);
end
end
