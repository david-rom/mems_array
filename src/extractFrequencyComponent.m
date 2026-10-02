function [coefficients_Pa, frequency_Hz, details] = extractFrequencyComponent( ...
    pressure_Pa, sampleRate_Hz, selectionMode, targetFrequency_Hz)
%EXTRACTFREQUENCYCOMPONENT Rectangular-window, mean-removed channel extraction.
%   TARGET returns N-by-1 peak-amplitude phasors in Pa using (2/M)*projection.
%   DOMINANT returns unnormalized FFT coefficients (Pa times sample count)
%   at the strongest aggregate non-DC positive bin, including Nyquist.
%   The distinct scales preserve the existing detector/localizer arithmetic.
%   No overlap, taper or spectral smoothing is used. Time starts at t=0.
arguments
    pressure_Pa (:, :) double {mustBeFinite}
    sampleRate_Hz (1, 1) double {mustBeFinite, mustBePositive}
    selectionMode (1, 1) string {mustBeMember(selectionMode, ["target", "dominant"])}
    targetFrequency_Hz (1, 1) double = NaN
end
numSamples = size(pressure_Pa, 1);
if numSamples < 1 || size(pressure_Pa, 2) < 1
    error("memsArray:EmptyPressureObservation", "A nonempty sample-by-sensor matrix is required.");
end
centeredPressure_Pa = pressure_Pa - mean(pressure_Pa, 1);
details.selectionMode = selectionMode;
details.window = "rectangular";
details.meanRemoved = true;
details.numSamples = numSamples;
details.sampleRate_Hz = sampleRate_Hz;
details.binIndex = NaN;
if selectionMode == "target"
    validateattributes(targetFrequency_Hz, "double", {"scalar", "finite", "positive"});
    if targetFrequency_Hz >= sampleRate_Hz / 2
        error("memsArray:FrequencyAtOrAboveNyquist", "Target frequency must be below Nyquist.");
    end
    time_s = (0:(numSamples - 1)).' / sampleRate_Hz;
    projection = exp(-1i * 2 * pi * targetFrequency_Hz * time_s);
    coefficients_Pa = (2 / numSamples) * (projection.' * centeredPressure_Pa).';
    frequency_Hz = targetFrequency_Hz;
    details.normalization = "2/M peak-amplitude projection; power is abs(coefficient)^2/2";
else
    if numSamples < 4
        error("memsArray:InsufficientSamples", "At least four samples are required.");
    end
    spectrum = fft(centeredPressure_Pa, [], 1);
    positiveBinCount = floor(numSamples / 2) + 1;
    aggregatePower = sum(abs(spectrum(2:positiveBinCount, :)).^2, 2);
    [~, relativeBin] = max(aggregatePower);
    dominantBin = relativeBin + 1;
    frequency_Hz = (dominantBin - 1) * sampleRate_Hz / numSamples;
    coefficients_Pa = spectrum(dominantBin, :).';
    details.binIndex = dominantBin;
    details.normalization = "unnormalized FFT; downstream coherence cancels scale";
end
details.frequency_Hz = frequency_Hz;
end
