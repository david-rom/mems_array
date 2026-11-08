function processor = createWaterProcessingWeights(cfg, geometry, frequency_Hz, method)
%CREATEWATERPROCESSINGWEIGHTS Fixed processors using NOMINAL coordinates.
% y.'*weights uses nonconjugating transpose, as in existing scans. Every
% column has unity response to its exact nominal plane-wave direction.
% Gradient: ridge-fit p(r)=p0+i*k*r*v, steered first-order (p0+u*v)/2.
% Fourier: per-ring angular modes, matched scan in truncated modal space;
% not a spherical Fourier transform or a guaranteed localization improvement.
arguments
    cfg (1,1) struct
    geometry (1,1) struct
    frequency_Hz (1,1) double {mustBeFinite,mustBePositive}
    method (1,1) string {mustBeMember(method,["delay-and-sum","differential-first-order","ring-fourier"])}
end
p = geometry.sensorPositions_m;
u = cfg.processing.grid.directionVectors;
k = 2*pi*frequency_Hz/cfg.environment.speedOfSound_mps;
manifold = exp(1i*k*p*u);
processor.modeTransform = zeros(0,size(p,1));
processor.modeOrders = zeros(0,1); processor.modeRingIndex = zeros(0,1);
processor.modalSingularValues = zeros(0,1);
processor.gradientMaxPhase_rad = k*max(sqrt(sum(p.^2,2)));
processor.approximationValid = true;
processor.fitConditionNumber = NaN;
switch method
    case "delay-and-sum"
        weights = conj(manifold)/size(p,1);
    case "differential-first-order"
        design = [ones(size(p,1),1),1i*k*p];
        ridge = diag([0,ones(1,3)])*cfg.processing.gradientRidge;
        inverse = (design'*design+ridge)\design';
        weights = inverse.'*[ones(1,size(u,2));u]/2;
        processor.fitConditionNumber = cond(design'*design+ridge);
        processor.approximationValid = processor.gradientMaxPhase_rad<=cfg.processing.gradientMaxPhase_rad;
    case "ring-fourier"
        m = cfg.array.sensorsPerRing; order = cfg.processing.fourierOrder;
        if 2*order+1>m
            error("memsArray:AliasedFourierOrder","Retained ring modes must be distinct: 2*order+1 <= sensors/ring.");
        end
        rings = unique(geometry.ringIndex).'; orders = -order:order;
        transform = zeros(numel(rings)*numel(orders),size(p,1)); row = 0;
        for ring = rings
            channels = find(geometry.ringIndex==ring);
            for mode = orders
                row = row+1;
                transform(row,channels) = exp(-1i*mode*geometry.angle_deg(channels)*pi/180)/numel(channels);
            end
        end
        modes = transform*manifold;
        weights = transform.'*conj(modes)./sum(abs(modes).^2,1);
        processor.modeTransform = transform;
        processor.modeOrders = repmat(orders.',numel(rings),1);
        processor.modeRingIndex = repelem(rings.',numel(orders));
        processor.modalSingularValues = svd(modes);
        processor.fitConditionNumber = cond(modes);
end
response = sum(weights.*manifold,1);
if any(abs(response)<1e-10)
    error("memsArray:DegenerateRobustnessProcessor","Cannot normalize an effectively zero steering response.");
end
processor.weights = weights./response;
processor.whiteNoiseGain_dB = -10*log10(sum(abs(processor.weights).^2,1));
processor.method = method;
end
