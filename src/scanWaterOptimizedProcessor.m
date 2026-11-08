function [statistic, selected] = scanWaterOptimizedProcessor(coefficients_Pa, processor, batchSize)
%SCANWATEROPTIMIZEDPROCESSOR Bounded-memory scan with declared score scaling.
% Uses sufficient features without allocating every direction/trial response.
arguments
    coefficients_Pa (:,:) double {mustBeFinite,mustBeNonempty}
    processor (1,1) struct
    batchSize (1,1) double {mustBeInteger,mustBePositive} = 256
end
if ~processor.eligible
    error("memsArray:IneligibleOptimizationMethod","Do not scan outside an approximation's declared range.");
end
if size(coefficients_Pa,1)~=size(processor.featureTransform,2)
    error("memsArray:OptimizationChannelMismatch","Recording and processor channels differ.");
end
count=size(coefficients_Pa,2); statistic=zeros(count,1); selected=statistic;
features=processor.featureTransform*coefficients_Pa;
for first=1:batchSize:count
    indices=first:min(count,first+batchSize-1);
    score=abs(features(:,indices).'*processor.featureWeights).^2/2./processor.scoreDivisor;
    [statistic(indices),selected(indices)]=max(score,[],2);
end
end
