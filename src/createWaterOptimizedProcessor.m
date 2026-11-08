function processor = createWaterOptimizedProcessor(cfg, geometry, frequency_Hz, candidate, noiseFit)
%CREATEWATEROPTIMIZEDPROCESSOR Fixed settings plus independent noise-only fit.
% No source labels, clean signal or hardware truth enter this function.
% Fixed baselines use raw scanned power. Whitened matching uses the GLRT
% score |b^H R^-1 z|^2/(b^H R^-1 b), equivalently output/noise variance.
% A fitted covariance may adapt to current background, but loading/modes/
% gradient ridge/WNG floor are frozen from development before evaluation.
arguments
    cfg (1,1) struct
    geometry (1,1) struct
    frequency_Hz (1,1) double {mustBeFinite,mustBePositive}
    candidate (1,1) struct
    noiseFit (:,:) double {mustBeFinite,mustBeNonempty}
end
p=geometry.sensorPositions_m; n=size(p,1);
if size(noiseFit,1)~=n || size(noiseFit,2)<2
    error("memsArray:InvalidOptimizationNoiseFit","Need matching channels and at least two noise-only records.");
end
validateDirectionGrid(cfg.processing.grid);
k=2*pi*frequency_Hz/cfg.environment.speedOfSound_mps;
u=cfg.processing.grid.directionVectors; a=exp(1i*k*p*u);
processor.candidate=candidate; processor.eligible=true;
processor.status="evaluated"; processor.statisticDefinition="maximum scanned power (Pa^2)";
processor.gradientMaxPhase_rad=k*max(vecnorm(p,2,2));
processor.noiseFitUsed=false; processor.featureCount=n;
processor.minimumWhiteNoiseGain_dB=NaN; processor.maximumWhiteNoiseGain_dB=NaN;
processor.minimumGradientFraction=NaN; processor.maximumGradientFraction=NaN;
processor.maximumWeightDifferenceFromDAS=NaN;
if ismember(candidate.method,["differential-tuned","gradient-likelihood"]) && ...
        processor.gradientMaxPhase_rad>cfg.processing.gradientMaxPhase_rad
    processor.eligible=false; processor.status="outside-small-aperture-range";
    processor.featureTransform=zeros(0,n); processor.featureWeights=zeros(0,size(a,2));
    processor.weights=zeros(n,0); processor.scoreDivisor=zeros(1,0); return;
end
transform=eye(n); weights=conj(a)/n;
covariance=eye(n); noiseNormalized=false;
switch candidate.method
    case "delay-and-sum"
    case "fourier-full"
        transform=createWaterRingTransform(geometry,Inf);
        features=transform*a; weights=conj(features)/n;
    case {"fourier-tuned","sensor-whitened","gradient-likelihood"}
        centered=noiseFit-mean(noiseFit,2);
        covariance=(centered*centered')/size(centered,2);
        if real(trace(covariance))<=realmin
            covariance=eye(n); processor.status="noiseless-control-identity-covariance";
        end
        validateattributes(candidate.covarianceLoading,"double",{"scalar","real","nonnan","positive"});
        scale=real(trace(covariance))/n;
        if isinf(candidate.covarianceLoading)
            covariance=scale*eye(n);
        else
            covariance=(covariance+candidate.covarianceLoading*scale*eye(n))/(1+candidate.covarianceLoading);
        end
        covariance=(covariance+covariance')/2;
        processor.noiseFitUsed=true;
        if candidate.method=="fourier-tuned"
            transform=createWaterRingTransform(geometry,candidate.fourierOrder);
        elseif candidate.method=="gradient-likelihood"
            validateattributes(candidate.gradientRidge,"double",{"scalar","finite","positive"});
            design=[ones(n,1),1i*k*p];
            % GLS affine features: uncertainties are retained in B*R*B'.
            inverseDesign=covariance\design;
            transform=(design'*inverseDesign+candidate.gradientRidge*diag([0,1,1,1]))\inverseDesign';
        end
        features=transform*a; featureCovariance=transform*covariance*transform';
        solution=featureCovariance\features;
        denominator=real(sum(conj(features).*solution,1));
        if any(denominator<=0)
            error("memsArray:DegenerateOptimizationManifold","Nonpositive matched-noise normalization.");
        end
        weights=conj(solution)./denominator;
        noiseNormalized=true;
        processor.statisticDefinition="maximum noise-normalized matched score (dimensionless)";
    case "differential-tuned"
        validateattributes(candidate.gradientRidge,"double",{"scalar","finite","positive"});
        floor_dB=candidate.minimumWhiteNoiseGain_dB;
        validateattributes(floor_dB,"double",{"scalar","finite"});
        if floor_dB>10*log10(n)+1e-10
            error("memsArray:InfeasibleOptimizationWng","WNG floor exceeds the N-sensor unity-response bound.");
        end
        design=[ones(n,1),1i*k*p];
        inverse=(design'*design+candidate.gradientRidge*diag([0,1,1,1]))\design';
        gradient=inverse.'*[ones(1,size(u,2));u]/2;
        gradient=gradient./sum(gradient.*a,1);
        baseline=conj(a)/n; difference=gradient-baseline;
        % Both filters are distortionless. The DAS vector is orthogonal to
        % their difference, so ||w||^2=1/N+alpha^2*||gradient-DAS||^2.
        allowed=max(0,10^(-floor_dB/10)-1/n);
        if floor_dB>=10*log10(n)-1e-10, allowed=0; end
        fraction=min(1,sqrt(allowed./max(sum(abs(difference).^2,1),realmin)));
        weights=baseline+difference.*fraction;
        processor.minimumGradientFraction=min(fraction);
        processor.maximumGradientFraction=max(fraction);
    otherwise
        error("memsArray:UnknownOptimizationMethod","Unknown method.");
end
sensorWeights=transform.'*weights;
response=sum(sensorWeights.*a,1);
if any(abs(response)<1e-12)
    error("memsArray:DegenerateOptimizationManifold","Zero nominal response.");
end
weights=weights./response; sensorWeights=sensorWeights./response;
divisor=ones(1,size(a,2));
if noiseNormalized
    divisor=real(sum(sensorWeights.*(covariance*conj(sensorWeights)),1))/2;
    if any(divisor<=0), error("memsArray:InvalidOptimizationVariance","Nonpositive score variance."); end
end
processor.featureTransform=transform; processor.featureWeights=weights;
processor.weights=sensorWeights; processor.scoreDivisor=divisor;
processor.featureCount=size(transform,1);
gain=-10*log10(sum(abs(sensorWeights).^2,1));
processor.minimumWhiteNoiseGain_dB=min(gain); processor.maximumWhiteNoiseGain_dB=max(gain);
processor.maximumWeightDifferenceFromDAS=max(abs(sensorWeights-conj(a)/n),[],"all");
end
