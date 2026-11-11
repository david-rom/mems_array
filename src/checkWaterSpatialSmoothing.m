function report = checkWaterSpatialSmoothing(geometry)
%CHECKWATERSPATIALSMOOTHING Check translated ring subarrays in actual layout.
% Aligned constant-radius rings admit axial translated subarrays. Alternating
% staggered rings do so at a two-ring stride. Tapered rings generally do not.
% This checks geometry only; no smoothing or aperture reduction is applied.
arguments
    geometry (1,1) struct
end
rings = unique(geometry.ringIndex).'; count = numel(rings);
p = geometry.sensorPositions_m; compatible = false; stride = NaN;
for step = 1:count-2
    usable = true;
    for r = 1:count-step
        left = p(geometry.ringIndex==rings(r),:);
        right = p(geometry.ringIndex==rings(r+step),:);
        if ~isequal(size(left),size(right)), usable=false; break; end
        delta = right-left;
        if max(abs(delta-mean(delta,1)),[],"all")>1e-10
            usable=false; break;
        end
    end
    if usable, compatible=true; stride=step; break; end
end
report = struct(translatedRingSubarrays=compatible,ringStride=stride, ...
    smoothingApplied=false,reason="No compatible translated ring subarrays; generic ULA smoothing is invalid");
if compatible
    report.reason = "Axially translated ring subarrays exist; a future implementation must verify manifold invariance and reduced aperture";
end
end
