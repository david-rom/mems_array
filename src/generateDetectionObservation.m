function [observedPressure_Pa, noisePressure_Pa] = ...
    generateDetectionObservation(cleanPressure_Pa, noiseRms_Pa, ...
    hypothesis, randomSeed, noiseModel)
%GENERATEDETECTIONOBSERVATION Generate an independent H0 or H1 observation.
%   H0 contains noise only. H1 contains CLEANPRESSURE_PA plus a statistically
%   independent noise realization. Inputs and outputs are sample-by-sensor
%   matrices in Pa. A private stream preserves MATLAB's global random state.

arguments
    cleanPressure_Pa (:, :) double {mustBeFinite}
    noiseRms_Pa (1, 1) double {mustBeFinite, mustBeNonnegative}
    hypothesis (1, 1) string {mustBeMember(hypothesis, ["H0", "H1"])}
    randomSeed (1, 1) double {mustBeInteger, mustBeNonnegative}
    noiseModel (1, 1) string {mustBeMember(noiseModel, ...
        "independent-gaussian")} = "independent-gaussian"
end

switch noiseModel
    case "independent-gaussian"
        randomStream = RandStream("mt19937ar", Seed=randomSeed);
        noisePressure_Pa = noiseRms_Pa * ...
            randn(randomStream, size(cleanPressure_Pa));
end
if hypothesis == "H0"
    observedPressure_Pa = noisePressure_Pa;
else
    observedPressure_Pa = cleanPressure_Pa + noisePressure_Pa;
end
end
