function study = runWaterHelixHeightStudy(directory, activeHeights_m)
%RUNWATERHELIXHEIGHTSTUDY Matched water layouts at 60/100/150 mm active heights.
%   Each height has independent main/stress checkpoints and geometry. At a
%   given height, all layouts/counts/packing classes use the same envelope.
arguments
    directory (1,1) string
    activeHeights_m (1,:) double {mustBeFinite,mustBePositive} = [.06,.1,.15]
end
if numel(unique(round(activeHeights_m*1000)))~=numel(activeHeights_m)
    error("memsArray:AmbiguousWaterHeight","Heights must have unique millimeter folder labels and seed roots.");
end
root = string(fileparts(fileparts(mfilename("fullpath"))));
directory = string(resolveProjectPath(root,directory));
main = cell(numel(activeHeights_m),1); stress = main; geometry = main;
for i = 1:numel(activeHeights_m)
    folder = fullfile(directory,compose("height_%03dmm",round(1000*activeHeights_m(i))));
    result = runWaterHelixStudy(folder,activeHeights_m(i));
    main{i} = result.main; stress{i} = result.stress; geometry{i} = result.geometry;
end
study.main = vertcat(main{:}); study.stress = vertcat(stress{:});
study.geometry = vertcat(geometry{:}); study.activeHeights_m = activeHeights_m;
study.outputDirectory = directory;
for group = ["main","stress"]
    folder = fullfile(directory,group); if ~isfolder(folder), mkdir(folder); end
    writetable(study.(group),fullfile(folder,"design_sensor_summary.csv"));
end
writetable(study.geometry,fullfile(directory,"geometry_summary.csv"));
fid = fopen(fullfile(directory,"START_HERE.md"),"w");
if fid<0, error("memsArray:WaterNotesWrite","Cannot write height study guide."); end
cleanup = onCleanup(@()fclose(fid));
fprintf(fid,"# Water design comparison across active heights\n\nActive heights mm: %s. The 100 mm case is primary; 60/150 mm test sensitivity to active span. These are hypothetical sensor spans, not verified available housing length. The proposed housing is approximately 203.2 mm long and must also fit electronics/end seals.\n\n",mat2str(activeHeights_m*1000));
fprintf(fid,"Four designs: aligned stack, staggered stack, single helix, double helix. Total sensors 16/32/64. Sensor-position DIAMETER 42.926 mm, radius 21.463 mm. Packing 4/8 is sensors per ring for stacks and samples per full turn PER STRAND for helices. Each double helix divides total count equally across opposite strands. Turn count/pitch change with this sampling definition, so conclusions concern the complete candidates rather than strand count alone.\n\n");
fprintf(fid,"Source elevations -75/-60/-30/0/30/60/75 degrees at four azimuths: 28 directions, 100 trials each. This expands zenith coverage while avoiding true poles. Estimated poles still produce undefined azimuth, retained as failures in all-H1 two-axis/joint rates.\n\n");
fprintf(fid,"Combined tables: %d main, %d stress. Per-height folders contain matched geometry previews, 4/8 comparisons, per-packing trial checkpoints, direction tables, source/configuration snapshots and noise-free references. Main/stress SNR remain separate. No final hardware acceptance or optimized height/strand count is declared.\n\n",height(study.main),height(study.stress));
fprintf(fid,"Nominal water c=1480 m/s; ideal free field and independent Gaussian noise. NO membrane/enclosure/tank-reflection/casing/sensor/electronics response. SNR source reference remains 1 Pa RMS at 1 m, not a validated underwater source or measured operating limit. See docs/water_helix_study.md and each packing folder START_HERE. Existing air results remain unchanged.\n");
save(fullfile(directory,"completed_water_height_study.mat"),"study");
end
