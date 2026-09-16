function [estimatedAzimuth_deg, scanResponse, dominantFrequency_Hz] = ...
    estimateAzimuthDelayAndSum(sensorPositions_m, pressure_Pa, ...
    sampleRate_Hz, speedOfSound_mps, candidateAzimuths_deg)
%ESTIMATEAZIMUTHDELAYANDSUM Frequency-domain plane-wave azimuth scan.
%   Azimuth is counterclockwise from +x toward +y. The estimator selects
%   the strongest non-DC FFT bin using aggregate sensor power, then applies
%   continuous phase steering. SCANRESPONSE is a coherence in [0, 1], so
%   scores are comparable across sensor counts. The model assumes a
%   far-field source in the x-y plane and ideal synchronized sensors.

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

centeredPressure_Pa = pressure_Pa - mean(pressure_Pa, 1);
numSamples = size(centeredPressure_Pa, 1);
spectrum = fft(centeredPressure_Pa, [], 1);
positiveBinCount = floor(numSamples / 2) + 1;
aggregatePower = sum(abs(spectrum(2:positiveBinCount, :)).^2, 2);
[~, relativeBin] = max(aggregatePower);
dominantBin = relativeBin + 1;
dominantFrequency_Hz = (dominantBin - 1) * sampleRate_Hz / numSamples;
sensorSpectrum = spectrum(dominantBin, :).';

spectralPower = sum(abs(sensorSpectrum).^2);
if spectralPower == 0
    error("memsArray:NoSpectralEnergy", ...
        "The pressure data contain no non-DC spectral energy.");
end

waveNumber_radpm = 2 * pi * dominantFrequency_Hz / speedOfSound_mps;
directions = [cosd(candidateAzimuths_deg); ...
    sind(candidateAzimuths_deg); zeros(size(candidateAzimuths_deg))];
steering = exp(-1i * waveNumber_radpm * sensorPositions_m * directions);
coherentSum = sensorSpectrum.' * steering;
scanResponse = abs(coherentSum).^2 / ...
    (size(sensorPositions_m, 1) * spectralPower);

[~, peakIdx] = max(scanResponse);
estimatedAzimuth_deg = mod(candidateAzimuths_deg(peakIdx), 360);
end
