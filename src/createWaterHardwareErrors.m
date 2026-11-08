function hardware = createWaterHardwareErrors(sensorCount, scenario, seed)
%CREATEWATERHARDWAREERRORS Fixed hypothetical device errors, private RNG.
% Values are independent Gaussian across channels, fixed across recordings
% of this hardware realization. Position errors affect propagation only.
arguments
    sensorCount (1,1) double {mustBeInteger,mustBePositive}
    scenario (1,1) struct
    seed (1,1) double {mustBeInteger,mustBeNonnegative}
end
stream = RandStream("mt19937ar",Seed=seed);
hardware.gain = 10.^(scenario.gainStd_dB*randn(stream,sensorCount,1)/20);
hardware.phase_rad = scenario.phaseStd_deg*pi/180*randn(stream,sensorCount,1);
hardware.delay_s = scenario.timingStd_s*randn(stream,sensorCount,1);
hardware.positionError_m = scenario.positionStd_m*randn(stream,sensorCount,3);
hardware.seed = seed;
end
