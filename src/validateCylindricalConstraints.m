function metrics = validateCylindricalConstraints(sensorPositions_m, limits, ringIndex)
%VALIDATECYLINDRICALCONSTRAINTS Independent radial envelope and axial span bounds.
%   Does not reinterpret or modify validateArrayDiameter. Optional finite
%   maxPairwiseSeparation_m adds the old Euclidean aperture constraint.
arguments
    sensorPositions_m (:,3) double {mustBeFinite, mustBeNonempty}
    limits (1,1) struct
    ringIndex (:,1) double = zeros(size(sensorPositions_m,1),1)
end
for name = ["maxRadialDiameter_m","maxAxialHeight_m"]
    if ~isfield(limits,name)
        error("memsArray:MissingCylindricalLimit","Missing cylinder limit: %s.",name);
    end
    validateattributes(limits.(name),"double",{"scalar","finite","nonnegative"});
end
metrics = calculateGeometryMetrics(sensorPositions_m,ringIndex);
tolerance_m = max(1e-12,100*eps(limits.maxRadialDiameter_m));
if metrics.radialDiameter_m > limits.maxRadialDiameter_m+tolerance_m
    error("memsArray:RadialDiameterExceeded","Radial diameter %.9g m exceeds %.9g m.",metrics.radialDiameter_m,limits.maxRadialDiameter_m);
end
tolerance_m = max(1e-12,100*eps(limits.maxAxialHeight_m));
if metrics.axialHeight_m > limits.maxAxialHeight_m+tolerance_m
    error("memsArray:AxialHeightExceeded","Axial height %.9g m exceeds %.9g m.",metrics.axialHeight_m,limits.maxAxialHeight_m);
end
if isfield(limits,"maxPairwiseSeparation_m")
    bound = limits.maxPairwiseSeparation_m;
    validateattributes(bound,"double",{"scalar","nonnegative","nonnan"});
    if isfinite(bound), validateArrayDiameter(sensorPositions_m,bound); end
end
end
