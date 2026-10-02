function [statistic_Pa2, processing] = evaluateDetectionStatistic(detectorType, ...
    pressure_Pa, sampleRate_Hz, targetFrequency_Hz, sensorPositions_m, ...
    speedOfSound_mps, candidateAzimuths_deg)
%EVALUATEDETECTIONSTATISTIC Evaluate an interpretable power statistic.
%   All returned statistics have units Pa^2. Target-bin detectors use the
%   rectangular-window complex projection at TARGETFREQUENCY_HZ. The
%   beamformed detector scans the configured plane-wave azimuth grid and
%   returns the largest normalized delay-and-sum target-bin power.
%   Optional PROCESSING exposes extraction and observation-selected weights
%   for later signal/noise accounting; no oracle source direction is used.

arguments
    detectorType (1, 1) string {mustBeMember(detectorType, ...
        ["multichannel-energy", "beamformed-target-bin", ...
        "target-bin-energy"])}
    pressure_Pa (:, :) double {mustBeFinite}
    sampleRate_Hz (1, 1) double {mustBeFinite, mustBePositive}
    targetFrequency_Hz (1, 1) double {mustBeFinite, mustBePositive}
    sensorPositions_m (:, 3) double {mustBeFinite}
    speedOfSound_mps (1, 1) double {mustBeFinite, mustBePositive}
    candidateAzimuths_deg (1, :) double {mustBeFinite}
end

if size(pressure_Pa, 2) ~= size(sensorPositions_m, 1)
    error("memsArray:SensorChannelMismatch", ...
        "pressure_Pa columns must match sensorPositions_m rows.");
end
if targetFrequency_Hz >= sampleRate_Hz / 2
    error("memsArray:FrequencyAtOrAboveNyquist", ...
        "targetFrequency_Hz must be below Nyquist.");
end

processing = struct(detectorType=detectorType);
if detectorType == "multichannel-energy"
    statistic_Pa2 = energyDetectionStatistic(pressure_Pa);
    return
end

[channelPeakAmplitude_Pa, ~, extraction] = extractFrequencyComponent( ...
    pressure_Pa, sampleRate_Hz, "target", targetFrequency_Hz);
processing.extraction = extraction;

if detectorType == "target-bin-energy"
    statistic_Pa2 = mean(abs(channelPeakAmplitude_Pa).^2) / 2;
    return
end

directions = [cosd(candidateAzimuths_deg); ...
    sind(candidateAzimuths_deg); zeros(size(candidateAzimuths_deg))];
steering = createPlaneWaveSteering(sensorPositions_m, targetFrequency_Hz, ...
    speedOfSound_mps, directions);
beamformedPeakAmplitude_Pa = applySteeringWeights(channelPeakAmplitude_Pa, steering, "mean");
powerResponse_Pa2 = abs(beamformedPeakAmplitude_Pa).^2;
selection = selectSteeringWeights(powerResponse_Pa2, steering, "mean");
statistic_Pa2 = selection.peakResponse / 2;
processing.selection = selection;
processing.selectedAzimuth_deg = candidateAzimuths_deg(selection.index);
end
