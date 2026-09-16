function [time_s, sourcePressureAt1m_Pa] = generateNarrowbandSource( ...
    sampleRate_Hz, frequency_Hz, duration_s, amplitudeAt1m_Pa, phase_rad)
%GENERATENARROWBANDSOURCE Generate a sampled single-frequency sinusoid.
%   [TIME_S, SOURCEPRESSUREAT1M_PA] = GENERATENARROWBANDSOURCE(...)
%   returns column vectors sampled at SAMPLERATE_HZ. The pressure amplitude
%   is interpreted as the ideal free-field pressure at a 1 m reference
%   distance; it is not a microphone specification or calibrated source.
%
%   No noise, harmonics, windowing, or source directivity are included.

arguments
    sampleRate_Hz (1, 1) double {mustBeFinite, mustBePositive}
    frequency_Hz (1, 1) double {mustBeFinite, mustBePositive}
    duration_s (1, 1) double {mustBeFinite, mustBePositive}
    amplitudeAt1m_Pa (1, 1) double {mustBeFinite, mustBeNonnegative} = 1
    phase_rad (1, 1) double {mustBeFinite} = 0
end

if frequency_Hz >= sampleRate_Hz / 2
    error("memsArray:FrequencyAtOrAboveNyquist", ...
        "frequency_Hz must be less than half of sampleRate_Hz.");
end

numSamples = max(1, round(duration_s * sampleRate_Hz));
time_s = (0:(numSamples - 1)).' / sampleRate_Hz;
sourcePressureAt1m_Pa = amplitudeAt1m_Pa * ...
    sin(2 * pi * frequency_Hz * time_s + phase_rad);
end
