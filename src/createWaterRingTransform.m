function [transform, orders, ringIndices] = createWaterRingTransform(geometry, order)
%CREATEWATERRINGTRANSFORM Unitary-row angular basis, including even-ring bin.
% Infinite ORDER retains ALL M distinct DFT modes per ring. For M=8 these
% are -4,-3,-2,-1,0,1,2,3: the Nyquist mode is retained once, not omitted.
% Finite order retains symmetric -order:order. Normalization is 1/sqrt(M).
arguments
    geometry (1,1) struct
    order (1,1) double {mustBeNonnegative,mustBeReal,mustBeNonNan}
end
n = size(geometry.sensorPositions_m,1);
rings = unique(geometry.ringIndex).'; blocks = cell(numel(rings),1);
orderRows = blocks; ringRows = blocks;
for k = 1:numel(rings)
    channels = find(geometry.ringIndex==rings(k)); m = numel(channels);
    if isinf(order)
        selected = -floor(m/2):ceil(m/2)-1;
    else
        if order~=fix(order) || 2*order+1>m
            error("memsArray:InvalidOptimizationModes","Use distinct symmetric modes or Inf for the complete basis.");
        end
        selected = -order:order;
    end
    block = zeros(numel(selected),n);
    block(:,channels) = exp(-1i*selected.'*geometry.angle_deg(channels).'*pi/180)/sqrt(m);
    blocks{k} = block; orderRows{k} = selected.';
    ringRows{k} = repmat(rings(k),numel(selected),1);
end
transform = vertcat(blocks{:}); orders = vertcat(orderRows{:}); ringIndices = vertcat(ringRows{:});
if norm(transform*transform'-eye(size(transform,1)),"fro")>1e-10
    error("memsArray:NonuniformOptimizationRing","Angular basis requires uniform distinct sensor angles per ring.");
end
end
