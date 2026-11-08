function [coefficients_Pa, details, pressure_Pa] = projectWaterBurst(cfg, paths, frequency_Hz, duration_s, scenario, hardware)
%PROJECTWATERBURST Explicit gated-carrier waveforms and existing tone extractor.
% Time zero is source emission. Window starts relative to direct center
% arrival. Positive channel delay means a later received waveform. Carrier
% remains phase-continuous across bursts; no higher bins aid localization.
arguments
    cfg (1,1) struct
    paths (1,1) struct
    frequency_Hz (1,1) double {mustBeFinite,mustBePositive}
    duration_s (1,1) double {mustBeFinite,mustBePositive}
    scenario (1,1) struct
    hardware (1,1) struct
end
fs = cfg.sampling.sampleRate_Hz;
m = round(duration_s*fs);
if m<4, error("memsArray:InsufficientSamples","At least four samples are needed."); end
time_s = (0:m-1).'/fs+paths.centerArrival_s+cfg.observation.offsetAfterCenterArrival_s;
n = size(paths.delay_s,2); pressure_Pa = zeros(m,n);
actualFrequency_Hz = frequency_Hz+scenario.frequencyOffset_Hz;
if actualFrequency_Hz<=0 || actualFrequency_Hz>=fs/2
    error("memsArray:InvalidRobustnessFrequency","Actual carrier must be inside (0, Nyquist).");
end
for k = 1:size(paths.delay_s,1)
    tau = time_s-paths.delay_s(k,:)-hardware.delay_s.';
    if isinf(scenario.burstDuration_s)
        active = tau>=0;
    else
        pulseIndex = floor(tau/scenario.burstPeriod_s);
        active = tau>=0 & pulseIndex<scenario.numBursts & ...
            mod(tau,scenario.burstPeriod_s)<scenario.burstDuration_s;
    end
    pressure_Pa = pressure_Pa+sqrt(2)*paths.amplitudeRms_Pa(k,:).*hardware.gain.' ...
        .*cos(2*pi*actualFrequency_Hz*tau+cfg.signal.phase_rad+hardware.phase_rad.').*active;
end
coefficients_Pa = extractFrequencyComponent(pressure_Pa,fs,"target",frequency_Hz);
details.numSamples = m;
details.windowStart_s = time_s(1);
details.windowEndExclusive_s = time_s(1)+m/fs;
details.firstReflectionArrival_s = Inf;
details.cleanInterval_s = Inf;
if size(paths.delay_s,1)>1
    % Includes channel timing offsets: earliest reflected arrival at any sensor.
    details.firstReflectionArrival_s = min(paths.delay_s(2:end,:)+hardware.delay_s.',[],"all");
    details.cleanInterval_s = max(0,details.firstReflectionArrival_s-time_s(1));
end
details.windowBeforeFirstReflection = details.windowEndExclusive_s<=details.firstReflectionArrival_s;
details.actualFrequency_Hz = actualFrequency_Hz;
end
