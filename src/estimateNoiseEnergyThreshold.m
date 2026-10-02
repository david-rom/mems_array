function threshold_Pa2 = estimateNoiseEnergyThreshold(noiseRms_Pa, ...
    numSamples, numSensors, numTrials, falseAlarmProbability, randomSeed, method)
%ESTIMATENOISEENERGYTHRESHOLD Calibrate energy threshold from noise-only data.
%   Calibration realizations are independent of evaluated observations.
%   NOISERMS_PA is per-sample Gaussian RMS pressure. The returned threshold
%   is in Pa^2. Seeded Monte Carlo uses a private random stream.

arguments
    noiseRms_Pa (1, 1) double {mustBeFinite, mustBeNonnegative}
    numSamples (1, 1) double {mustBeInteger, mustBePositive}
    numSensors (1, 1) double {mustBeInteger, mustBePositive}
    numTrials (1, 1) double {mustBeInteger, mustBePositive}
    falseAlarmProbability (1, 1) double {mustBeFinite, mustBeGreaterThan(falseAlarmProbability, 0), mustBeLessThan(falseAlarmProbability, 1)}
    randomSeed (1, 1) double {mustBeInteger, mustBeNonnegative}
    method (1, 1) string {mustBeMember(method, ...
        ["monte-carlo", "analytical"])} = "monte-carlo"
end

if method == "analytical"
    degreesOfFreedom = numSamples * numSensors;
    % For X~chi-square(nu), X/2 is gamma(nu/2, 1). GAMMAINCINV is
    % available in base MATLAB and avoids an otherwise unnecessary
    % Statistics and Machine Learning Toolbox dependency.
    chiSquareQuantile = 2 * gammaincinv( ...
        1 - falseAlarmProbability, degreesOfFreedom / 2, "lower");
    threshold_Pa2 = noiseRms_Pa^2 * chiSquareQuantile / degreesOfFreedom;
else
    if numTrials < 2
        error("memsArray:InsufficientNoiseCalibrationTrials", ...
            "Monte Carlo calibration requires at least two trials.");
    end
    randomStream = RandStream("mt19937ar", Seed=randomSeed);
    noiseStatistics_Pa2 = zeros(numTrials, 1);
    for trialIdx = 1:numTrials
        noiseOnly_Pa = noiseRms_Pa * randn( ...
            randomStream, numSamples, numSensors);
        noiseStatistics_Pa2(trialIdx) = energyDetectionStatistic(noiseOnly_Pa);
    end
    threshold_Pa2 = calculateEmpiricalPercentile( ...
        noiseStatistics_Pa2, 1 - falseAlarmProbability);
end
end
