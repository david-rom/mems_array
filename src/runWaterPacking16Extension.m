function study = runWaterPacking16Extension(referenceDirectory, directory)
%RUNWATERPACKING16EXTENSION Add P16 (N32/64) and P32 (N64), retaining P4/P8.
%   Reference is an immutable completed water height study. P16 excludes N=16
%   because a single ring cannot span H>0, and N/2<16 for a double helix.
%   Combined tables retain N=16 P4/P8 as context, with no invented P16 rows.
arguments
    referenceDirectory (1,1) string
    directory (1,1) string
end
root = string(fileparts(fileparts(mfilename("fullpath"))));
referenceDirectory = string(resolveProjectPath(root,referenceDirectory));
directory = string(resolveProjectPath(root,directory));
referenceFile = fullfile(referenceDirectory,"completed_water_height_study.mat");
if ~isfile(referenceFile)
    error("memsArray:MissingWaterReference","Use a completed reference water study.");
end
reference = load(referenceFile,"study");
heights = reference.study.activeHeights_m;
if ~isequal(heights,[.06,.1,.15])
    error("memsArray:UnmatchedWaterReference","This extension requires the approved 60/100/150 mm reference.");
end
main = cell(2*numel(heights),1); stress = main; geometries = main;
index = 0;
for k = 1:numel(heights)
  for packing = [16,32]
    index = index+1;
    folder = fullfile(directory,compose("height_%03dmm",round(1000*heights(k))),compose("packing_%d",packing));
    profiles = {waterHelixStudyConfig("main",packing,heights(k)),waterHelixStudyConfig("stress",packing,heights(k))};
    for groupIndex = 1:2
        cfg = profiles{groupIndex};
        referenceGroup = reference.study.(cfg.screening.group);
        validateReferenceSettings(referenceGroup,cfg);
        cfg.output.writeFigures = false; profiles{groupIndex} = cfg;
    end
    result = runExpandedScreeningStudy(folder,profiles);
    main{index} = result.main; stress{index} = result.stress;
    geometries{index} = readtable(fullfile(folder,"geometry_summary.csv"),TextType="string");
    for id = profiles{1}.comparison.configurations
        for n = profiles{1}.array.sensorCounts
            g = createWaterHelixGeometry(profiles{1},id,n);
            plotWaterHelixGeometry(g,fullfile(folder,"geometry",id+"_N"+n+"_preview"));
        end
    end
  end
end
study.extensionMain = vertcat(main{:}); study.extensionStress = vertcat(stress{:});
study.main = [reference.study.main;study.extensionMain];
study.stress = [reference.study.stress;study.extensionStress];
study.geometry = [reference.study.geometry;vertcat(geometries{:})];
study.referenceDirectory = referenceDirectory;
study.activeHeights_m = heights; study.outputDirectory = directory;
for group = ["main","stress"]
    folder = fullfile(directory,group); if ~isfolder(folder), mkdir(folder); end
    writetable(study.(group),fullfile(folder,"design_sensor_summary.csv"));
    for height_m = heights
        rows = study.(group)(abs(study.(group).axialHeight_m-height_m)<1e-12,:);
        plotWaterHelixComparisons(rows,fullfile(folder,compose("height_%03dmm",round(1000*height_m)),"graphs"));
    end
end
writetable(study.geometry,fullfile(directory,"geometry_summary.csv"));
fid = fopen(fullfile(directory,"START_HERE.md"),"w");
if fid<0, error("memsArray:WaterNotesWrite","Cannot write extension guide."); end
cleanup = onCleanup(@()fclose(fid));
fprintf(fid,"# Water density extension: packing 4, 8, 16 and 32\n\nReference results are loaded unchanged from %s. New P16/P32 calculations have their own source/config snapshots, checkpoints and disjoint seeds. Existing reference outputs are not overwritten.\n\n",referenceDirectory);
fprintf(fid,"P16 uses N=32/64: 2/4 rings for stacks. P32 uses N=64 only: two rings or 32 microphones on each double-helix strand. N=16 at 16/ring is a single plane and cannot match the 60/100/150 mm active height; it is omitted rather than mislabeled as a stack. Double-helix P16 needs at least 16 samples per strand, also requiring N>=32. Thus three-way density comparisons are at total N=32/64; old N=16 rows remain context only.\n\n");
fprintf(fid,"For helices P16/P32 means 16/32 samples per full turn ON EACH STRAND, not per axial layer. Both helix turn count and pitch change with the defined sampling rule. All layouts retain 42.926 mm sensor-position diameter and the stated active height. Packing choices at equal N change horizontal/vertical allocation; they do not isolate a pure density effect independent of geometry.\n\n");
fprintf(fid,"Combined main rows %d; stress rows %d; geometry rows %d. New extension main rows %d; stress rows %d. Main SNR -25/-20/-15/-10/0/+10 dB; stress -35/-30 dB. Frequencies and 28 source directions remain the reference settings, including broad zenith coverage. Rates require both axes within 15 degrees, with joint detection/localization and undefined-pole handling unchanged.\n\n",height(study.main),height(study.stress),height(study.geometry),height(study.extensionMain),height(study.extensionStress));
fprintf(fid,"The reference and extension use different software snapshots because P16/P32 validation/configuration were added. Shared propagation, noise, projection and P4/P8 coordinate definitions are unchanged; preserve both snapshots. 128 sensors were not added: the prototype report specifies 64 channels, and hardware/low-frequency limitations are not resolved by doubling ideal point sensors.\n\nNominal water c=1480 m/s, ideal free field. No membrane, tank reflection, sensor response or actual PCB-fit validation. Separate axis p95 values do not establish a joint success rate; rates are pointwise Wilson estimates, not hardware compliance.\n");
save(fullfile(directory,"completed_water_density_extension.mat"),"study");
end

function validateReferenceSettings(rows,cfg)
% Reject mixing incompatible physical/test settings into the combined table.
if any(rows.mediumName~="water") || any(rows.speedOfSound_mps~=cfg.environment.speedOfSound_mps) || ...
        any(abs(rows.radialDiameter_m-cfg.comparison.radialDiameter_m)>1e-12) || ...
        any(rows.sampleRate_Hz~=cfg.sampling.sampleRate_Hz) || ...
        any(rows.observationDuration_s~=cfg.signal.observationDuration_s) || ...
        ~isequal(sort(unique(rows.frequency_Hz)).',sort(cfg.signal.frequencies_Hz)) || ...
        ~isequal(sort(unique(rows.inputSNR_dB)).',sort(cfg.noise.inputSNR_dB)) || ...
        any(rows.numH1~=2800) || any(rows.numH0~=1000) || any(rows.numCalibrationH0~=1000) || ...
        any(rows.numSourceDirections~=28) || any(rows.axisTolerance_deg~=cfg.analysis.axisTolerance_deg) || ...
        any(rows.sourceRange_m~=cfg.source.range_m) || any(rows.sourceReferenceRms_Pa~=cfg.signal.amplitudeRmsAt1m_Pa)
    error("memsArray:UnmatchedWaterReference","Reference settings do not match the density extension.");
end
end
