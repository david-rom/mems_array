function [noisyPressure_Pa, noisePressure_Pa, actualSNR_dB, noiseRms_Pa] = ...
    addIndependentSensorNoise(cleanPressure_Pa, mode, level_dB, ...
    referencePressure_Pa, randomSeed)
%ADDINDEPENDENTSENSORNOISE Add reproducible independent Gaussian noise.
%   MODE is "snr" when LEVEL_DB is the target signal-to-noise ratio, or
%   "spl" when LEVEL_DB is the noise sound pressure level. Inputs and
%   pressure outputs are sample-by-sensor matrices in Pa. RANDOMSEED drives
%   a private stream and does not change MATLAB's global random state.

arguments
    cleanPressure_Pa (:, :) double {mustBeFinite}
    mode (1, 1) string {mustBeMember(mode, ["snr", "spl"])}
    level_dB (1, 1) double {mustBeFinite}
    referencePressure_Pa (1, 1) double {mustBeFinite, mustBePositive}
    randomSeed (1, 1) double {mustBeInteger, mustBeNonnegative}
end

signalRms_Pa = sqrt(mean(cleanPressure_Pa.^2, "all"));
if mode == "snr"
    if signalRms_Pa == 0
        error("memsArray:ZeroSignalForSNRNoise", ...
            "SNR noise mode requires a nonzero clean signal.");
    end
    noiseRms_Pa = signalRms_Pa / 10^(level_dB / 20);
else
    noiseRms_Pa = convertSPLToRmsPressure(level_dB, referencePressure_Pa);
end

randomStream = RandStream("mt19937ar", Seed=randomSeed);
noisePressure_Pa = noiseRms_Pa * randn(randomStream, size(cleanPressure_Pa));
noisyPressure_Pa = cleanPressure_Pa + noisePressure_Pa;

measuredNoiseRms_Pa = sqrt(mean(noisePressure_Pa.^2, "all"));
if signalRms_Pa == 0
    actualSNR_dB = -Inf;
else
    actualSNR_dB = 20 * log10(signalRms_Pa / measuredNoiseRms_Pa);
end
end
