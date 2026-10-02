function summary = writeGeometryOutputs(geometries, outputDirectory)
%WRITEGEOMETRYOUTPUTS Save coordinates, constraints and full spacing distributions.
arguments
    geometries (:,1) cell
    outputDirectory (1,1) string
end
if ~isfolder(outputDirectory), mkdir(outputDirectory); end
rows = cell(numel(geometries),1);
file = fopen(fullfile(outputDirectory,"geometry_report.md"),"w");
if file<0, error("memsArray:GeometryReportWriteFailed","Cannot write geometry report."); end
cleanup=onCleanup(@() fclose(file));
fprintf(file,"# Simulated array geometry\n\nCoordinates are meters, sensor-centroid centered. Radial diameter is the envelope about the declared z axis; axial height is the z span; maximum pair is the 3D Euclidean aperture. Legacy maxDiameter_m still bounds maximum pairwise separation. Stacked arrays use explicit separate cylinder limits, plus an optional extra pairwise bound.\n\n");
fprintf(file,"Processing restriction: azimuth-only horizontal scans; adding z coordinates does not establish elevation localization. Nearest-spacing flags remain scalar diagnostics, not complete 3D aliasing criteria.\n\n");
fprintf(file,"| Geometry | N | Radial diameter (mm) | Axial height (mm) | Maximum pair (mm) | Nearest-neighbor min / median / p95 / max (mm) |\n|---|---:|---:|---:|---:|---|\n");
for k=1:numel(geometries)
    g=geometries{k}; m=g.metrics;
    stem="geometry_"+g.arrayShape+"_"+g.sensorCount;
    positionTable=array2table(g.sensorPositions_m,VariableNames=["x_m","y_m","z_m"]);
    if isfield(g.layout,"channels")
        coordinates=[g.layout.channels,positionTable];
        writetable(g.layout.rings,fullfile(outputDirectory,stem+"_rings.csv"));
    else
        coordinates=[table((1:g.sensorCount).',VariableNames="channelIndex"),positionTable];
    end
    writetable(coordinates,fullfile(outputDirectory,stem+"_coordinates.csv"));
    writetable(m.pairSpacings,fullfile(outputDirectory,stem+"_pair_spacings.csv"));
    writetable(m.nearestNeighbors,fullfile(outputDirectory,stem+"_nearest_neighbors.csv"));
    writetable(m.spacingSummary,fullfile(outputDirectory,stem+"_spacing_summary.csv"));
    plotArrayGeometry3D(g,fullfile(outputDirectory,stem));
    radialLimit_m=NaN; axialLimit_m=NaN; pairwiseLimit_m=Inf;
    if isfield(g.constraints,"maxRadialDiameter_m"), radialLimit_m=g.constraints.maxRadialDiameter_m; end
    if isfield(g.constraints,"maxAxialHeight_m"), axialLimit_m=g.constraints.maxAxialHeight_m; end
    if isfield(g.constraints,"maxPairwiseSeparation_m"), pairwiseLimit_m=g.constraints.maxPairwiseSeparation_m; end
    rows{k}=table(g.arrayShape,g.sensorCount,m.radialDiameter_m,m.axialHeight_m, ...
        m.maximumPairwiseSeparation_m,m.maximumProjectedPairwiseSeparation_m, ...
        radialLimit_m,axialLimit_m,pairwiseLimit_m,m.envelopeMidpointZ_m, ...
        g.constraintDefinition,g.processingModel,VariableNames=["arrayShape","sensorCount", ...
        "radialDiameter_m","axialHeight_m","maximumPairwiseSeparation_m", ...
        "maximumProjectedPairwiseSeparation_m","maxRadialDiameter_m","maxAxialHeight_m", ...
        "maxPairwiseSeparation_m","envelopeMidpointZ_m","constraintDefinition","processingModel"]);
    nearest=m.spacingSummary(m.spacingSummary.spacingSet=="nearest-neighbor-per-sensor",:);
    fprintf(file,"| %s | %d | %.6g | %.6g | %.6g | %.6g / %.6g / %.6g / %.6g |\n", ...
        g.arrayShape,g.sensorCount,1e3*m.radialDiameter_m,1e3*m.axialHeight_m, ...
        1e3*m.maximumPairwiseSeparation_m,1e3*nearest.minimum_m,1e3*nearest.median_m, ...
        1e3*nearest.p95_m,1e3*nearest.maximum_m);
end
summary=vertcat(rows{:});
writetable(summary,fullfile(outputDirectory,"geometry_summary.csv"));
fprintf(file,"\nSpacing CSVs report all pairs, one nearest-neighbor distance per sensor, within-ring pairs, between-ring pairs, adjacent-ring pairs, and circumferential neighbors. Empty spacing sets use count zero and NaN statistics. Coordinates and ring tables retain exact channel ordering. Full geometry, bounds and definitions are also saved in the results MAT.\n");
end
