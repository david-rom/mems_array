function [estimatedAzimuth_deg, scanResponse, dominantFrequency_Hz, processing] = ...
    estimateAzimuthDelayAndSum(sensorPositions_m, pressure_Pa, ...
    sampleRate_Hz, speedOfSound_mps, candidateAzimuths_deg)
%ESTIMATEAZIMUTHDELAYANDSUM Frequency-domain plane-wave azimuth scan.
%   Azimuth is counterclockwise from +x toward +y. The estimator selects
%   the strongest non-DC FFT bin using aggregate sensor power, then applies
%   continuous phase steering. SCANRESPONSE is a coherence in [0, 1], so
%   scores are comparable across sensor counts. The model assumes a
%   far-field source in the x-y plane and ideal synchronized sensors.
%   Optional PROCESSING records the selected bin and reusable weights.

arguments
    sensorPositions_m (:, 3) double {mustBeFinite}
    pressure_Pa (:, :) double {mustBeFinite}
    sampleRate_Hz (1, 1) double {mustBeFinite, mustBePositive}
    speedOfSound_mps (1, 1) double {mustBeFinite, mustBePositive}
    candidateAzimuths_deg (1, :) double {mustBeFinite}
end

if size(pressure_Pa, 2) ~= size(sensorPositions_m, 1)
    error("memsArray:SensorChannelMismatch", ...
        "pressure_Pa columns must match the number of sensor positions.");
end
if size(pressure_Pa, 1) < 4
    error("memsArray:InsufficientSamples", ...
        "At least four pressure samples are required.");
end

[sensorSpectrum, dominantFrequency_Hz, extraction] = extractFrequencyComponent( ...
    pressure_Pa, sampleRate_Hz, "dominant");

spectralPower = sum(abs(sensorSpectrum).^2);
if spectralPower == 0
    error("memsArray:NoSpectralEnergy", ...
        "The pressure data contain no non-DC spectral energy.");
end

directions = [cosd(candidateAzimuths_deg); ...
    sind(candidateAzimuths_deg); zeros(size(candidateAzimuths_deg))];
steering = createPlaneWaveSteering(sensorPositions_m, dominantFrequency_Hz, ...
    speedOfSound_mps, directions);
coherentSum = applySteeringWeights(sensorSpectrum, steering, "sum");
scanResponse = abs(coherentSum).^2 / ...
    (size(sensorPositions_m, 1) * spectralPower);
selection = selectSteeringWeights(scanResponse, steering, "sum");
estimatedAzimuth_deg = mod(candidateAzimuths_deg(selection.index), 360);
processing.extraction = extraction;
processing.selection = selection;
processing.scanNormalization = "abs(coherent sum)^2/(N*sum(abs(channel FFT)^2))";
end
