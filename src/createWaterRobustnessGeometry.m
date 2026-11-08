function geometry = createWaterRobustnessGeometry(cfg, configurationId)
%CREATEWATERROBUSTNESSGEOMETRY Matched-count cylindrical and tapered rings.
% Origin: axial midpoint, +z up. Channels: increasing z then CCW angle.
% Cosine taper retains max diameter for even ring counts by normalization.
arguments
    cfg (1,1) struct
    configurationId (1,1) string {mustBeMember(configurationId,["stacked-aligned","stacked-staggered","tapered-staggered"])}
end
n = cfg.array.sensorCount; m = cfg.array.sensorsPerRing;
validateattributes(n,"double",{"scalar","finite","integer","positive"});
validateattributes(m,"double",{"scalar","finite","integer",">=",3});
if mod(n,m)~=0 || n/m<2
    error("memsArray:InvalidRobustnessGeometry","Require at least two equal rings.");
end
validateattributes(cfg.array.diameter_m,"double",{"scalar","finite","positive"});
validateattributes(cfg.array.height_m,"double",{"scalar","finite","positive"});
validateattributes(cfg.array.taperEndRadiusFraction,"double",{"scalar",">",0,"<=",1});
rings = n/m;
if configurationId == "tapered-staggered" && rings<3
    error("memsArray:InvalidRobustnessGeometry","A tapered candidate requires at least three rings.");
end
z = linspace(-cfg.array.height_m/2,cfg.array.height_m/2,rings).';
shape = cos(pi*z/cfg.array.height_m); shape = shape/max(shape);
radius = repmat(cfg.array.diameter_m/2,rings,1);
if configurationId == "tapered-staggered"
    radius = radius.*(cfg.array.taperEndRadiusFraction+(1-cfg.array.taperEndRadiusFraction)*shape);
end
ringIndex = repelem((1:rings).',m);
phase = zeros(rings,1);
if configurationId ~= "stacked-aligned", phase = mod((0:rings-1).',2)*180/m; end
theta = repmat((0:m-1).'*360/m,rings,1)+repelem(phase,m);
positions = [repelem(radius,m).*cosd(theta),repelem(radius,m).*sind(theta),repelem(z,m)];
geometry.configurationId = configurationId;
geometry.sensorPositions_m = positions;
geometry.ringIndex = ringIndex;
geometry.angle_deg = theta;
geometry.rings = table((1:rings).',z,radius,phase, ...
    VariableNames=["ringIndex","z_m","radius_m","phase_deg"]);
geometry.sensorCount = n;
geometry.diameter_m = cfg.array.diameter_m;
geometry.height_m = cfg.array.height_m;
end
