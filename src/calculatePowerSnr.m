function snr_dB = calculatePowerSnr(signalPower_Pa2, noisePower_Pa2)
%CALCULATEPOWERSNR Power ratio in dB, with explicit zero-power semantics.
%   Positive/zero is +Inf, zero/positive is -Inf, zero/zero is NaN.
%   Log subtraction avoids overflow/underflow of a positive power ratio.
arguments
    signalPower_Pa2 double {mustBeFinite, mustBeNonnegative}
    noisePower_Pa2 double {mustBeFinite, mustBeNonnegative}
end
if ~isequal(size(signalPower_Pa2), size(noisePower_Pa2))
    error("memsArray:PowerSizeMismatch", "Signal and noise powers must have equal sizes.");
end
snr_dB = 10 * (log10(signalPower_Pa2) - log10(noisePower_Pa2));
end
