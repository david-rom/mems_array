function geometry = createComparisonGeometry(cfg, configurationId, sensorCount)
%CREATECOMPARISONGEOMETRY Match radial envelope, not legacy pairwise bounds.
%   Returns existing geometry metadata plus actual 3D sampling diagnostics.
arguments
    cfg (1,1) struct
    configurationId (1,1) string {mustBeMember(configurationId,["circular","multiple-ring","stacked-aligned","stacked-staggered"])}
    sensorCount (1,1) double {mustBeInteger, mustBeGreaterThanOrEqual(sensorCount,4)}
end
array.maxDiameter_m = cfg.comparison.radialDiameter_m;
shape = configurationId;
if startsWith(configurationId,"stacked")
    shape = "stacked-circular";
    array.stackedCircular = struct(numRings=cfg.comparison.numRings,...
        ringRadius_m=cfg.comparison.radialDiameter_m/2,axialSeparation_m=[],...
        totalHeight_m=cfg.comparison.stackHeight_m,angularOffset_deg=0,...
        arrangement=extractAfter(configurationId,"stacked-"));
    array.cylindricalConstraints = struct(maxRadialDiameter_m=cfg.comparison.radialDiameter_m,...
        maxAxialHeight_m=cfg.comparison.stackHeight_m,maxPairwiseSeparation_m=Inf);
end
[~,geometry] = generateConfiguredArrayGeometry(array,sensorCount,shape);
geometry.configurationId = configurationId;
geometry.processingModel = "joint azimuth/elevation plane-wave scan";
geometry.planarElevationSignAmbiguous = geometry.metrics.axialHeight_m<=1e-12;
if abs(geometry.metrics.radialDiameter_m-cfg.comparison.radialDiameter_m)>1e-12
    error("memsArray:UnmatchedComparisonDiameter","Actual radial envelope must match the comparison diameter.");
end
end
