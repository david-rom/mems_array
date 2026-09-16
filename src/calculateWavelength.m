function wavelength_m = calculateWavelength(frequency_Hz, speedOfSound_mps)
%CALCULATEWAVELENGTH Calculate acoustic wavelength in a homogeneous medium.
%   WAVELENGTH_M = CALCULATEWAVELENGTH(FREQUENCY_HZ, SPEEDOFSOUND_MPS)
%   evaluates wavelength = speed of sound / frequency in SI units.

arguments
    frequency_Hz (1, 1) double {mustBeFinite, mustBePositive}
    speedOfSound_mps (1, 1) double {mustBeFinite, mustBePositive}
end

wavelength_m = speedOfSound_mps / frequency_Hz;
end
