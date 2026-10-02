function [positions_m, geometry] = generateConfiguredArrayGeometry(array, sensorCount, shape)
%GENERATECONFIGUREDARRAYGEOMETRY Explicit planar vs cylindrical configuration dispatch.
%   Legacy shapes still use maxDiameter_m as MAXIMUM 3D PAIRWISE SEPARATION.
%   Stacked geometry instead requires explicit stackedCircular options and
%   cylindricalConstraints; legacy maxDiameter_m is never used as cylinder width.
arguments
    array (1,1) struct
    sensorCount (1,1) double {mustBeInteger, mustBePositive}
    shape (1,1) string {mustBeMember(shape,["linear","circular","multiple-ring","stacked-circular"])}
end
geometry.arrayShape = shape; geometry.sensorCount = sensorCount;
if shape == "stacked-circular"
    if ~isfield(array,"stackedCircular") || ~isfield(array,"cylindricalConstraints")
        error("memsArray:MissingCylindricalConfiguration","Stacked arrays require explicit geometry options and cylinder limits.");
    end
    [positions_m,layout] = generateStackedCircularArray(sensorCount,array.stackedCircular);
    metrics = validateCylindricalConstraints(positions_m,array.cylindricalConstraints,layout.channels.ringIndex);
    geometry.layout = layout;
    geometry.constraints = array.cylindricalConstraints;
    geometry.constraintDefinition = "independent radial envelope diameter and axial span; optional extra 3D pairwise bound";
else
    positions_m = generateArrayGeometry(shape,sensorCount,array.maxDiameter_m);
    metrics = calculateGeometryMetrics(positions_m);
    geometry.layout = struct();
    geometry.constraints = struct(maxPairwiseSeparation_m=array.maxDiameter_m);
    geometry.constraintDefinition = "legacy maximum 3D pairwise separation, unchanged";
end
geometry.sensorPositions_m = positions_m;
geometry.metrics = metrics;
geometry.processingModel = "azimuth-only horizontal plane-wave scans; no elevation estimator or elevation-localization claim";
end
