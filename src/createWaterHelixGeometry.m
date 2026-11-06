function geometry = createWaterHelixGeometry(cfg, configurationId, sensorCount)
%CREATEWATERHELIXGEOMETRY Explicit stacked or one/two-strand cylinder geometry.
%   Origin is cylinder axis and axial midpoint; x-y mean is zero for the
%   prescribed complete angular sample sets. +z is up; angles increase CCW
%   viewed from +z. Helix channels: strand first, then increasing z.
%   Per-strand angular increment=360/packingCount degrees; double strands
%   have equal populations, equal z levels and phases 0/180 degrees.
arguments
    cfg (1,1) struct
    configurationId (1,1) string {mustBeMember(configurationId,["stacked-aligned","stacked-staggered","single-helix","double-helix"])}
    sensorCount (1,1) double {mustBeInteger,mustBePositive}
end
m = cfg.geometryStudy.packingCount;
validateattributes(m,"double",{"scalar","finite","integer"});
if ~ismember(m,[4,8,16,32]) || mod(sensorCount,m)~=0 || sensorCount<2*m
    error("memsArray:InvalidWaterPacking","Counts must divide into 4/8/16/32 samples and contain at least two full angular sample sets.");
end
diameter = cfg.comparison.radialDiameter_m; height = cfg.comparison.stackHeight_m;
validateattributes(diameter,"double",{"scalar","finite","positive"});
validateattributes(height,"double",{"scalar","finite","positive"});
if cfg.geometryStudy.helixHandedness~="right"
    error("memsArray:UnsupportedHelixHandedness","This study explicitly uses right-handed helices.");
end
geometry.arrayShape = configurationId;
geometry.configurationId = configurationId; geometry.sensorCount = sensorCount;
geometry.packingCount = m; geometry.strandCount = 0;
geometry.sensorsPerRing = NaN; geometry.samplesPerTurnPerStrand = NaN;
geometry.turnsPerStrand = NaN; geometry.pitch_m = NaN;
geometry.axialLevelSeparation_m = NaN;
if startsWith(configurationId,"stacked")
    rings = sensorCount/m;
    options = struct(numRings=rings,ringRadius_m=diameter/2, ...
        angularOffset_deg=0,arrangement=extractAfter(configurationId,"stacked-"), ...
        axialSeparation_m=[],totalHeight_m=height);
    [positions,layout] = generateStackedCircularArray(sensorCount,options);
    geometry.ringCount = rings; geometry.sensorsPerRing = m;
    geometry.axialLevelSeparation_m = height/(rings-1);
    metrics = calculateGeometryMetrics(positions,layout.channels.ringIndex);
else
    strands = 1 + (configurationId=="double-helix");
    perStrand = sensorCount/strands;
    if mod(perStrand,m)~=0
        error("memsArray:InvalidWaterPacking","Each helix strand must have complete angular sample sets.");
    end
    index = repmat((1:perStrand).',strands,1);
    strand = reshape(repmat(1:strands,perStrand,1),[],1);
    angle = 360*(index-1)/m + (strand-1)*180;
    z = height*((index-1)/(perStrand-1)-.5);
    positions = [diameter/2*cosd(angle),diameter/2*sind(angle),z];
    layout.channels = table((1:sensorCount).',zeros(sensorCount,1),strand,index,mod(angle,360),angle, ...
        VariableNames=["channelIndex","ringIndex","strandIndex","indexInStrand","angle_deg","unwrappedAngle_deg"]);
    layout.rings = table(zeros(0,1),zeros(0,1),zeros(0,1),zeros(0,1), ...
        VariableNames=["ringIndex","sensorCount","z_m","phase_deg"]);
    geometry.ringCount = 0; geometry.strandCount = strands;
    geometry.samplesPerTurnPerStrand = m;
    geometry.turnsPerStrand = (perStrand-1)/m;
    geometry.pitch_m = height/geometry.turnsPerStrand;
    geometry.axialLevelSeparation_m = height/(perStrand-1);
    layout.arrangement = configurationId;
    layout.sensorOrdering = "strand index, then increasing z; strand phases 0/180 deg";
    metrics = calculateGeometryMetrics(positions);
end
if min(metrics.pairSpacings.distance_m)<=1e-12 || ...
        abs(metrics.radialDiameter_m-diameter)>1e-12 || abs(metrics.axialHeight_m-height)>1e-12
    error("memsArray:InvalidWaterGeometry","Geometry has coincident channels or incorrect diameter/height.");
end
geometry.layout = layout; geometry.metrics = metrics;
geometry.sensorPositions_m = positions;
geometry.planarElevationSignAmbiguous = false;
geometry.processingModel = "known-tone joint azimuth/elevation scan in nominal free-field water";
geometry.constraintDefinition = "fixed sensor-position outer diameter and active axial span; hypothetical packaging";
end
