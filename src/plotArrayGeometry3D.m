function plotArrayGeometry3D(geometry, outputStem)
%PLOTARRAYGEOMETRY3D Equal-scale 3D coordinates with cylinder/aperture dimensions.
%   Input coordinates are meters; axes/dimension annotations use millimeters.
arguments
    geometry (1,1) struct
    outputStem (1,1) string
end
positions = 1e3*geometry.sensorPositions_m;
metrics = geometry.metrics;
fig = figure(Visible="off",Color="white",Position=[100,100,1050,780]);
cleanup = onCleanup(@() close(fig));
ax = axes(fig,Color="white",XColor="black",YColor="black",ZColor="black", ...
    GridColor=[0.5,0.5,0.5],GridAlpha=0.25); hold(ax,"on"); grid(ax,"on");
if isfield(geometry.layout,"channels")
    rings = geometry.layout.channels.ringIndex;
else
    rings = ones(size(positions,1),1);
end
colors = lines(max(rings));
if max(rings)>=3, colors(3,:)=[0.6,0.4,0]; end % Legible third-ring color on white.
for ring=unique(rings).'
    members = rings==ring;
    scatter3(ax,positions(members,1),positions(members,2),positions(members,3), ...
        48,colors(ring,:),"filled",DisplayName=compose("Ring %d",ring));
end
for k=1:size(positions,1)
    text(ax,positions(k,1),positions(k,2),positions(k,3),compose(" %d",k), ...
        Color="black",FontSize=9);
end
radialDiameter_mm = 1e3*metrics.radialDiameter_m;
height_mm = 1e3*metrics.axialHeight_m;
radius_mm = radialDiameter_mm/2;
zMin = min(positions(:,3)); zMax = max(positions(:,3));
if isfield(geometry.layout,"rings") && radius_mm > 0
    angle = linspace(0,2*pi,181);
    for z=1e3*geometry.layout.rings.z_m.'
        plot3(ax,radius_mm*cos(angle),radius_mm*sin(angle),repmat(z,size(angle)), ...
            "-",Color=[0.65,0.65,0.65],HandleVisibility="off");
    end
end
% Envelope dimensions and a true maximum 3D pair, distinct from radial width.
annotationOffset = max(5,0.2*max([radialDiameter_mm,height_mm]));
yDimension = -radius_mm-annotationOffset;
plot3(ax,[-radius_mm,radius_mm],[yDimension,yDimension],[zMin,zMin], ...
    "k-",LineWidth=1.4,HandleVisibility="off");
text(ax,0,yDimension,zMin,compose("  Radial D = %.3f mm",radialDiameter_mm),Color="black",FontSize=10);
xDimension = radius_mm+annotationOffset;
plot3(ax,[xDimension,xDimension],[0,0],[zMin,zMax],"k-",LineWidth=1.4,HandleVisibility="off");
text(ax,xDimension,0,(zMin+zMax)/2,compose("  Height = %.3f mm",height_mm),Color="black",FontSize=10);
if ~isempty(metrics.pairSpacings)
    [~,row] = max(metrics.pairSpacings.distance_m);
    ends = [metrics.pairSpacings.firstChannel(row),metrics.pairSpacings.secondChannel(row)];
    pair = positions(ends,:);
    plot3(ax,pair(:,1),pair(:,2),pair(:,3),"k--",LineWidth=1.2, ...
        DisplayName=compose("Max pair = %.3f mm",1e3*metrics.maximumPairwiseSeparation_m));
end
axis(ax,"equal"); view(ax,35,24);
xlabel(ax,"x (mm)",Color="black"); ylabel(ax,"y (mm)",Color="black"); zlabel(ax,"z (mm)",Color="black");
arrangement = "planar";
if isfield(geometry.layout,"arrangement"), arrangement = geometry.layout.arrangement; end
title(ax,compose("%s, N=%d, %s; channel numbers shown",geometry.arrayShape,geometry.sensorCount,arrangement), ...
    Color="black",Interpreter="none");
subtitle(ax,"Centroid at origin; azimuth-only processing does not estimate elevation",Color="black");
key=legend(ax,Location="eastoutside",Color="white",TextColor="black",Interpreter="none");
key.EdgeColor=[0.7,0.7,0.7];
exportgraphics(fig,outputStem+".png",Resolution=160);
exportgraphics(fig,outputStem+".pdf",ContentType="vector");
end
