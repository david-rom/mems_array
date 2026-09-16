function metrics = calculateArraySamplingMetrics(sensorPositions_m, ...
    frequency_Hz, speedOfSound_mps)
%CALCULATEARRAYSAMPLINGMETRICS Calculate wavelength and geometry ratios.
%   SENSORPOSITIONS_M is N-by-3. The output reports wavelength, minimum
%   nonzero pair spacing, maximum pairwise aperture, dimensionless ratios,
%   and diagnostic half-wavelength flags for a homogeneous medium.

arguments
    sensorPositions_m (:, 3) double {mustBeFinite}
    frequency_Hz (1, 1) double {mustBeFinite, mustBePositive}
    speedOfSound_mps (1, 1) double {mustBeFinite, mustBePositive}
end

numSensors = size(sensorPositions_m, 1);
if numSensors < 2
    nearestSpacing_m = 0;
    aperture_m = 0;
else
    pairDistances_m = zeros(numSensors * (numSensors - 1) / 2, 1);
    nextDistanceIdx = 1;
    for firstIdx = 1:(numSensors - 1)
        offsets_m = sensorPositions_m((firstIdx + 1):end, :) - ...
            sensorPositions_m(firstIdx, :);
        numOffsets = size(offsets_m, 1);
        pairDistances_m(nextDistanceIdx:(nextDistanceIdx + numOffsets - 1)) = ...
            sqrt(sum(offsets_m.^2, 2));
        nextDistanceIdx = nextDistanceIdx + numOffsets;
    end
    positiveDistances_m = pairDistances_m(pairDistances_m > 0);
    if isempty(positiveDistances_m)
        nearestSpacing_m = 0;
    else
        nearestSpacing_m = min(positiveDistances_m);
    end
    aperture_m = max(pairDistances_m);
end

metrics.wavelength_m = speedOfSound_mps / frequency_Hz;
metrics.nearestSpacing_m = nearestSpacing_m;
metrics.spacingOverWavelength = nearestSpacing_m / metrics.wavelength_m;
metrics.aperture_m = aperture_m;
metrics.apertureOverWavelength = aperture_m / metrics.wavelength_m;
metrics.likelySpatialAliasing = nearestSpacing_m > metrics.wavelength_m / 2;
metrics.insufficientAperture = aperture_m < metrics.wavelength_m / 2;
end
