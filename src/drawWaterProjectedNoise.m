function [noise_Pa, channelCovariance] = drawWaterProjectedNoise(cfg, positions_m, frequency_Hz, duration_s, scenario, hardware, noiseRms_Pa, trialCount, seed)
%DRAWWATERPROJECTEDNOISE Exact projected white noise plus spectral sensitivity.
% Ambient covariance is (1-rho)I+rho*J or isotropic sinc(k*d). Independent
% self-noise is added after the channel response. Gain/phase/delay response
% for ambient noise is a target-frequency model, not a full broadband filter.
arguments
    cfg (1,1) struct
    positions_m (:,3) double {mustBeFinite,mustBeNonempty}
    frequency_Hz (1,1) double {mustBeFinite,mustBePositive}
    duration_s (1,1) double {mustBeFinite,mustBePositive}
    scenario (1,1) struct
    hardware (1,1) struct
    noiseRms_Pa (1,1) double {mustBeFinite,mustBeNonnegative}
    trialCount (1,1) double {mustBeInteger,mustBePositive}
    seed (1,1) double {mustBeInteger,mustBeNonnegative}
end
n = size(positions_m,1); rho = scenario.noiseCorrelationFraction;
spatial = ones(n);
if scenario.noiseCorrelationModel == "diffuse"
    d = sqrt(sum((reshape(positions_m,n,1,3)-reshape(positions_m,1,n,3)).^2,3));
    kd = 2*pi*frequency_Hz/cfg.environment.speedOfSound_mps*d;
    spatial = ones(n); mask = kd~=0; spatial(mask) = sin(kd(mask))./kd(mask);
end
channelCovariance = (1-rho)*eye(n)+rho*spatial;
spatialRoot = psdRoot(channelCovariance);
temporalRoot = psdRoot(waterProjectionCovariance(round(duration_s*cfg.sampling.sampleRate_Hz),cfg.sampling.sampleRate_Hz,frequency_Hz));
stream = RandStream("mt19937ar",Seed=seed);
ambient = draw(temporalRoot,stream,n,trialCount);
self = draw(temporalRoot,stream,n,trialCount);
response = hardware.gain.*exp(1i*hardware.phase_rad-1i*2*pi*frequency_Hz*hardware.delay_s);
fraction = cfg.noise.selfNoiseFraction;
noise_Pa = noiseRms_Pa*(sqrt(1-fraction)*response.*(spatialRoot*ambient)+sqrt(fraction)*self);
end

function root = psdRoot(matrix)
[vectors,values] = eig((matrix+matrix')/2,"vector");
if min(real(values)) < -1e-10*max(1,max(real(values)))
    error("memsArray:InvalidNoiseCovariance","Noise covariance is not positive semidefinite.");
end
root = vectors*diag(sqrt(max(0,real(values))));
end

function samples = draw(root,stream,n,count)
a = randn(stream,n,count); b = randn(stream,n,count);
samples = root(1,1)*a+root(1,2)*b+1i*(root(2,1)*a+root(2,2)*b);
end
