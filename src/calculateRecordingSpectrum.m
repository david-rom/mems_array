function [frequencies_Hz, density, numSegments] = calculateRecordingSpectrum(records, sampleRate_Hz, fftLength)
%CALCULATERECORDINGSPECTRUM Mean one-sided Hann periodogram of complete segments.
%   Rows are acquisitions, columns samples; no overlap or toolbox dependency.
%   Per-segment mean removal; density in stored-unit^2/Hz. Nonfinite rows
%   excluded, trailing incomplete segments discarded, exclusions explicit.
arguments
    records (:,:) double
    sampleRate_Hz (1,1) double {mustBeFinite,mustBePositive}
    fftLength (1,1) double {mustBeInteger,mustBeGreaterThanOrEqual(fftLength,4)} = 8192
end
if mod(fftLength,2)~=0, error("memsArray:OddRecordingFFT","FFT length must be even."); end
records = records(all(isfinite(records),2),:);
segmentsPerRecord = floor(size(records,2)/fftLength);
numSegments = size(records,1)*segmentsPerRecord;
frequencies_Hz = (0:fftLength/2).'*sampleRate_Hz/fftLength;
density = NaN(size(frequencies_Hz));
if numSegments==0, return; end
window = .5-.5*cos(2*pi*(0:fftLength-1)/fftLength);
total = zeros(1,fftLength/2+1);
for segment = 1:segmentsPerRecord
    values = records(:,(segment-1)*fftLength+(1:fftLength));
    values = (values-mean(values,2)).*window;
    transformed = fft(values,fftLength,2);
    power = abs(transformed(:,1:fftLength/2+1)).^2/(sampleRate_Hz*sum(window.^2));
    power(:,2:end-1) = 2*power(:,2:end-1);
    total = total+sum(power,1);
end
density = total.'/numSegments;
end
