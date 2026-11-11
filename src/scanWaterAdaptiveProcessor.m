function result = scanWaterAdaptiveProcessor(full_Pa, gate_Pa, processor, knownArrivalCount)
%SCANWATERADAPTIVEPROCESSOR One matched record, N x K PEAK phasors.
% MVDR scans mean output power / fitted nuisance variance. Capon uses loaded
% mixture covariance, 1/(a'*Rxx^-1*a)/2 (Pa^2). MUSIC is dimensionless.
% MUSIC->MVDR uses the strongest MUSIC peak, never the true direction.
arguments
    full_Pa (:,:) double {mustBeFinite,mustBeNonempty}
    gate_Pa (:,:) double {mustBeFinite,mustBeNonempty}
    processor (1,1) struct
    knownArrivalCount (1,1) double {mustBeInteger,mustBeNonnegative} = 1
end
clock = tic; method=processor.candidate.method;
if ~isequal(size(full_Pa),size(gate_Pa)) || size(full_Pa,1)~=size(processor.manifold,1)
    error("memsArray:AdaptiveChannels","Full/gated recordings must match the processor dimensions.");
end
result=struct(statistic=NaN,index=NaN,weights=zeros(size(full_Pa,1),1), ...
    hasOutput=false,sourceCount=NaN,peakIndices=zeros(1,0),runtime_s=0);
if ~processor.eligible, result.runtime_s=toc(clock); return; end
x=full_Pa;
if ismember(method,["gated-mvdr","gated-delay-and-sum"]), x=gate_Pa; end
weights=processor.weights;
if method=="capon"
    covariance=estimateWaterSnapshotCovariance(x,processor.candidate.loading);
    weights=waterMvdrWeights(covariance,processor.manifold);
    spectrum=real(sum(conj(weights).*(covariance*weights),1))/2;
elseif ismember(method,["music-known","music-mdl","music-mvdr"])
    mode="known";
    if method=="music-mdl", mode="mdl"; end
    [spectrum,result.sourceCount]=waterMusicSpectrum(x,processor.manifold,processor.noiseCovariance,mode,knownArrivalCount);
    if result.sourceCount==0
        result.statistic=0; result.runtime_s=toc(clock); return;
    end
else
    spectrum=mean(abs(weights'*x).^2,2).'/2;
    if ismember(method,["mvdr","gated-mvdr","fourier-mvdr"])
        spectrum=spectrum./processor.noiseVariance;
    end
end
[result.statistic,result.index]=max(spectrum);
if ismember(method,["music-known","music-mdl","music-mvdr"])
    result.peakIndices=pickPeaks(spectrum,processor.grid.directionVectors, ...
        result.sourceCount,processor.peakSeparation_deg);
    if method=="music-mvdr"
        result.statistic=mean(abs(weights(:,result.index)'*x).^2)/2/processor.noiseVariance(result.index);
    end
end
result.hasOutput=~ismember(method,["music-known","music-mdl"]);
if result.hasOutput, result.weights=weights(:,result.index); end
result.runtime_s=toc(clock);
end

function indices=pickPeaks(spectrum,u,count,separation_deg)
indices=zeros(1,0); remaining=spectrum;
for j=1:count
    [value,index]=max(remaining);
    if ~isfinite(value), break; end
    indices(end+1)=index; %#ok<AGROW>
    angles=acosd(max(-1,min(1,u(:,index)'*u)));
    remaining(angles<separation_deg)=-Inf;
end
end
