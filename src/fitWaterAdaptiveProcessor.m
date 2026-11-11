function processor = fitWaterAdaptiveProcessor(cfg, geometry, candidate, noiseFull, noiseGate)
%FITWATERADAPTIVEPROCESSOR Fit nuisance-only data; no labels or clean signals.
arguments
    cfg (1,1) struct
    geometry (1,1) struct
    candidate (1,1) struct
    noiseFull (:,:) double {mustBeFinite,mustBeNonempty}
    noiseGate (:,:) double {mustBeFinite,mustBeNonempty}
end
n = geometry.sensorCount;
if size(noiseFull,1)~=n || size(noiseGate,1)~=n
    error("memsArray:AdaptiveChannels","Training channel count differs from geometry.");
end
a = exp(1i*2*pi*cfg.signal.frequencies_Hz/cfg.environment.speedOfSound_mps ...
    *geometry.sensorPositions_m*cfg.processing.grid.directionVectors);
processor.candidate=candidate; processor.manifold=a;
processor.noiseCovariance=estimateWaterSnapshotCovariance(noiseFull,candidate.loading);
processor.gateCovariance=estimateWaterSnapshotCovariance(noiseGate,candidate.loading);
processor.transform=eye(n); processor.eligible=true;
switch candidate.method
    case {"delay-and-sum","gated-delay-and-sum"}
        processor.weights=a/n;
    case "fourier-full"
        t=createWaterRingTransform(geometry,Inf); b=t*a;
        processor.weights=t'*b./sum(abs(b).^2,1);
    case "differential"
        c=struct(id="adaptive-differential",method="differential-tuned", ...
            fourierOrder=Inf,covarianceLoading=candidate.loading,gradientRidge=cfg.processing.gradientRidge, ...
            minimumWhiteNoiseGain_dB=12);
        legacy=createWaterOptimizedProcessor(cfg,geometry,cfg.signal.frequencies_Hz,c,noiseFull);
        processor.weights=conj(legacy.weights); processor.eligible=legacy.eligible;
    case "gated-mvdr"
        processor.weights=waterMvdrWeights(processor.gateCovariance,a);
    case "fourier-mvdr"
        t=createWaterRingTransform(geometry,candidate.fourierOrder);
        % Loading is applied in sensor space before projection. This makes
        % complete unitary beamspace exactly equivalent to sensor MVDR.
        processor.weights=t'*waterMvdrWeights(t*processor.noiseCovariance*t',t*a);
        processor.transform=t;
    otherwise
        if ~ismember(candidate.method,["mvdr","capon","music-known","music-mdl","music-mvdr"])
            error("memsArray:AdaptiveMethods","Unsupported adaptive method.");
        end
        processor.weights=waterMvdrWeights(processor.noiseCovariance,a);
end
processor.noiseVariance=real(sum(conj(processor.weights).*(processor.noiseCovariance*processor.weights),1))/2;
if ismember(candidate.method,["gated-mvdr","gated-delay-and-sum"])
    processor.noiseVariance=real(sum(conj(processor.weights).*(processor.gateCovariance*processor.weights),1))/2;
end
processor.grid=cfg.processing.grid;
processor.peakSeparation_deg=cfg.adaptive.peakSeparation_deg;
end
