function geometry = createComparisonGeometry(cfg, configurationId, sensorCount, ringCount)
%CREATECOMPARISONGEOMETRY Match radial envelope, not legacy pairwise bounds.
%   Returns existing geometry metadata plus actual 3D sampling diagnostics.
arguments
    cfg (1,1) struct
    configurationId (1,1) string {mustBeMember(configurationId,["circular","multiple-ring","stacked-aligned","stacked-staggered"])}
    sensorCount (1,1) double {mustBeInteger, mustBeGreaterThanOrEqual(sensorCount,4)}
    ringCount (1,1) double = NaN
end
array.maxDiameter_m = cfg.comparison.radialDiameter_m;
shape = configurationId;
if startsWith(configurationId,"stacked")
    if isnan(ringCount)
        if ~isscalar(cfg.comparison.numRings)
            error("memsArray:RingCountRequired","Specify one ring count for a sweep geometry.");
        end
        ringCount=cfg.comparison.numRings;
    end
    validateattributes(ringCount,"double",{"scalar","finite","integer",">=",2});
    if ~ismember(ringCount,cfg.comparison.numRings)
        error("memsArray:UnknownComparisonRingCount","Ring count must belong to the configured sweep.");
    end
    shape = "stacked-circular";
    array.stackedCircular = struct(numRings=ringCount,...
        ringRadius_m=cfg.comparison.radialDiameter_m/2,axialSeparation_m=[],...
        totalHeight_m=cfg.comparison.stackHeight_m,angularOffset_deg=0,...
        arrangement=extractAfter(configurationId,"stacked-"));
    array.cylindricalConstraints = struct(maxRadialDiameter_m=cfg.comparison.radialDiameter_m,...
        maxAxialHeight_m=cfg.comparison.stackHeight_m,maxPairwiseSeparation_m=Inf);
end
[~,geometry] = generateConfiguredArrayGeometry(array,sensorCount,shape);
geometry.configurationId = configurationId;
geometry.ringCount = 1;
if configurationId=="multiple-ring", geometry.ringCount=2; end
if startsWith(configurationId,"stacked"), geometry.ringCount=ringCount; end
geometry.processingModel = "joint azimuth/elevation plane-wave scan";
geometry.planarElevationSignAmbiguous = geometry.metrics.axialHeight_m<=1e-12;
if abs(geometry.metrics.radialDiameter_m-cfg.comparison.radialDiameter_m)>1e-12
    error("memsArray:UnmatchedComparisonDiameter","Actual radial envelope must match the comparison diameter.");
end
end
