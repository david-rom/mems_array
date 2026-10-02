function [measurements, selected] = measureObservationPower(observation, ...
    targetFrequency_Hz, speedOfSound_mps, candidateAzimuths_deg, ...
    referenceMicrophone, processing)
%MEASUREOBSERVATIONPOWER Separate known synthetic components using shared weights.
%   Rows are received/target powers per channel and unsteered/beamformed target
%   powers. Units are pressure squared (Pa^2), not watts. Target extraction
%   uses mean removal and a rectangular 2/M peak-phasor projection. The
%   selected noisy-observation weights are applied identically to components.
%   PROCESSING may be the optional output of the actual beamformed detector.
%   Otherwise that same practical estimator is run here; no oracle is used.
arguments
    observation (1, 1) struct
    targetFrequency_Hz (1, 1) double {mustBeFinite, mustBePositive}
    speedOfSound_mps (1, 1) double {mustBeFinite, mustBePositive}
    candidateAzimuths_deg (1, :) double {mustBeFinite, mustBeNonempty}
    referenceMicrophone (1, 1) double {mustBeInteger, mustBePositive} = 1
    processing (1, 1) struct = struct()
end
% Revalidate components and dimensions at this public boundary.
observation = createPressureObservation(observation.cleanPressure_Pa, ...
    observation.noisePressure_Pa, observation.sampleRate_Hz, ...
    observation.sensorPositions_m, observation.provenance);
numChannels = size(observation.pressure_Pa, 2);
if referenceMicrophone > numChannels
    error("memsArray:InvalidReferenceMicrophone", "Reference microphone exceeds channel count.");
end
if ~isfield(processing, "selection")
    [~, processing] = evaluateDetectionStatistic("beamformed-target-bin", ...
        observation.pressure_Pa, observation.sampleRate_Hz, targetFrequency_Hz, ...
        observation.sensorPositions_m, speedOfSound_mps, candidateAzimuths_deg);
end
if processing.detectorType ~= "beamformed-target-bin" || ...
        processing.extraction.frequency_Hz ~= targetFrequency_Hz || ...
        processing.selection.normalization ~= "mean"
    error("memsArray:InvalidPowerProcessing", "Expected the practical target-bin mean beamformer.");
end
selected = processing;
selected.sensorPositions_m = observation.sensorPositions_m;
s = observation.cleanPressure_Pa;
n = observation.noisePressure_Pa;
x = observation.pressure_Pa;
cs = extractFrequencyComponent(s, observation.sampleRate_Hz, "target", targetFrequency_Hz);
cn = extractFrequencyComponent(n, observation.sampleRate_Hz, "target", targetFrequency_Hz);
cx = extractFrequencyComponent(x, observation.sampleRate_Hz, "target", targetFrequency_Hz);
weights = selected.selection.weights;
bs = applySteeringWeights(cs, weights, selected.selection.normalization);
bn = applySteeringWeights(cn, weights, selected.selection.normalization);
bx = applySteeringWeights(cx, weights, selected.selection.normalization);
method = [repmat("received-channel", numChannels, 1); ...
    repmat("target-channel", numChannels, 1); "unsteered-target"; "beamformed-target"];
channelIndex = [(1:numChannels).'; (1:numChannels).'; 0; 0];
signalPower_Pa2 = [mean(s.^2, 1).'; abs(cs).^2/2; mean(abs(cs).^2)/2; abs(bs)^2/2];
noisePower_Pa2 = [mean(n.^2, 1).'; abs(cn).^2/2; mean(abs(cn).^2)/2; abs(bn)^2/2];
mixturePower_Pa2 = [mean(x.^2, 1).'; abs(cx).^2/2; mean(abs(cx).^2)/2; abs(bx)^2/2];
crossTerm_Pa2 = [2*mean(s.*n, 1).'; real(cs.*conj(cn)); ...
    mean(real(cs.*conj(cn))); real(bs*conj(bn))];
reconciliationResidual_Pa2 = mixturePower_Pa2 - signalPower_Pa2 - noisePower_Pa2 - crossTerm_Pa2;
snr_dB = calculatePowerSnr(signalPower_Pa2, noisePower_Pa2);
receivedReferenceSNR_dB = repmat(snr_dB(referenceMicrophone), numel(method), 1);
targetReferenceSNR_dB = repmat(snr_dB(numChannels + referenceMicrophone), numel(method), 1);
unsteeredTargetSNR_dB = repmat(snr_dB(end-1), numel(method), 1);
gainVsReferenceSameBandwidth_dB = snr_dB - targetReferenceSNR_dB;
gainVsReferenceSameBandwidth_dB(1:numChannels) = ...
    snr_dB(1:numChannels) - receivedReferenceSNR_dB(1:numChannels);
gainVsUnsteeredTarget_dB = snr_dB - unsteeredTargetSNR_dB;
gainVsUnsteeredTarget_dB(1:numChannels) = NaN;
measurements = table(method, channelIndex, signalPower_Pa2, noisePower_Pa2, ...
    mixturePower_Pa2, crossTerm_Pa2, reconciliationResidual_Pa2, snr_dB, ...
    receivedReferenceSNR_dB, targetReferenceSNR_dB, unsteeredTargetSNR_dB, ...
    gainVsReferenceSameBandwidth_dB, gainVsUnsteeredTarget_dB);
end
