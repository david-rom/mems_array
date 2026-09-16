function cfg = defaultConfig()
%DEFAULTCONFIG Return baseline parameters for the MEMS array simulation.
%   CFG = DEFAULTCONFIG() returns a structure whose values use SI units.
%   Values are generic simulation assumptions, not measured microphone
%   specifications.

cfg.environment.speedOfSound_mps = 343;
cfg.sampling.sampleRate_Hz = 48e3;

cfg.signal.frequency_Hz = 1e3;
cfg.signal.duration_s = 20e-3;
cfg.signal.amplitudeAt1m_Pa = 1;
cfg.signal.phase_rad = 0;

% Coordinates are [x, y, z] in meters. The array is centered at the
% origin along +x/-x, +y is in front of the array, and +z is upward.
cfg.source.position_m = [0.15, 1.00, 0.20];

cfg.array.numSensors = 8;
cfg.array.spacing_m = 20e-3;

cfg.random.seed = 42;
end
