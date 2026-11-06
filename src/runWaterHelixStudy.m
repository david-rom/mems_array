function study = runWaterHelixStudy(directory, activeHeight_m)
%RUNWATERHELIXSTUDY Four designs, 16/32/64 total sensors, 4/8 packing classes.
%   Existing air outputs/configuration remain unchanged. Each packing study
%   retains its own resumable checkpoints, source/configuration and seeds.
arguments
    directory (1,1) string
    activeHeight_m (1,1) double {mustBeFinite,mustBePositive} = .1
end
root = string(fileparts(fileparts(mfilename("fullpath"))));
directory = string(resolveProjectPath(root,directory));
main = cell(2,1); stress = main; geometryTables = main;
for i = 1:2
    packing = 4*i;
    profiles = {waterHelixStudyConfig("main",packing,activeHeight_m),waterHelixStudyConfig("stress",packing,activeHeight_m)};
    folder = fullfile(directory,compose("packing_%d",packing));
    % Combined six-panel figures below avoid duplicating per-packing graphs.
    profiles{1}.output.writeFigures = false; profiles{2}.output.writeFigures = false;
    result = runExpandedScreeningStudy(folder,profiles);
    main{i} = result.main; stress{i} = result.stress;
    geometryTables{i} = readtable(fullfile(folder,"geometry_summary.csv"),TextType="string");
    for id = profiles{1}.comparison.configurations
        for n = profiles{1}.array.sensorCounts
            g = createWaterHelixGeometry(profiles{1},id,n);
            plotWaterHelixGeometry(g,fullfile(folder,"geometry",id+"_N"+n+"_preview"));
        end
    end
end
study.main = vertcat(main{:}); study.stress = vertcat(stress{:});
study.geometry = vertcat(geometryTables{:}); study.outputDirectory = directory;
writetable(study.geometry,fullfile(directory,"geometry_summary.csv"));
for group = ["main","stress"]
    folder = fullfile(directory,group); if ~isfolder(folder), mkdir(folder); end
    writetable(study.(group),fullfile(folder,"design_sensor_summary.csv"));
    plotWaterHelixComparisons(study.(group),fullfile(folder,"axis_graphs"));
end
writeWaterHelixNotes(directory,{waterHelixStudyConfig("main",4,activeHeight_m),waterHelixStudyConfig("stress",4,activeHeight_m)});
fid = fopen(fullfile(directory,"PACKING_GUIDE.md"),"w");
if fid<0, error("memsArray:WaterNotesWrite","Cannot write packing guide."); end
cleanup = onCleanup(@()fclose(fid));
fprintf(fid,"# Combined 4/8 packing comparison\n\nThis root includes BOTH packing_4 and packing_8. START_HERE describes packing_4; packing_8/START_HERE gives its own settings. Combined main and stress CSV/axis graphs preserve packingCount.\n\nFor stacks: 4/8 is microphones per ring. For single/double helices: 4/8 is microphones per revolution ON EACH STRAND. Therefore turn count/pitch change with N and strand count. These are combined layout-and-pitch candidates, not evidence isolating the causal effect of strand count alone. Use exported turn/pitch values.\n\nAll candidates retain 42.926 mm sensor diameter and the explicitly configured active height. At 64 sensors/4 per ring, there are 16 rings with axial separation height/15; physical fit still requires CAD. Helix samples can repeat azimuth at different heights. No layout optimization or underwater sensor calibration was inferred.\n");
save(fullfile(directory,"completed_water_helix_study.mat"),"study");
end
