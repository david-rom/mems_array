function covariance = waterProjectionCovariance(numSamples, sampleRate_Hz, frequency_Hz)
%WATERPROJECTIONCOVARIANCE Exact Re/Im covariance for real white time noise.
% The (2/M) projection includes the existing channel-mean subtraction.
% Handles short and noninteger-cycle windows; no circular-noise shortcut.
arguments
    numSamples (1,1) double {mustBeInteger,mustBeGreaterThanOrEqual(numSamples,4)}
    sampleRate_Hz (1,1) double {mustBeFinite,mustBePositive}
    frequency_Hz (1,1) double {mustBeFinite,mustBePositive}
end
if frequency_Hz>=sampleRate_Hz/2, error("memsArray:FrequencyAtOrAboveNyquist","Frequency must be below Nyquist."); end
q = exp(-1i*2*pi*frequency_Hz*(0:numSamples-1)/sampleRate_Hz);
q = (2/numSamples)*(q-mean(q));
v = [real(q);imag(q)]; covariance = v*v.';
end
