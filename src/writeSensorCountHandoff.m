function writeSensorCountHandoff(results)
%WRITESENSORCOUNTHANDOFF Export tidy comparison, marginal gains and geometry.
arguments
    results (1,1) struct
end
directory = fullfile(results.outputDirectory,"hardware_handoff");
if ~isfolder(directory), mkdir(directory); end
[summary,marginal] = buildSensorCountHandoff(results);
writetable(summary,fullfile(directory,"design_sensor_summary.csv"));
writetable(marginal,fullfile(directory,"adjacent_sensor_changes.csv"));
cfg = results.configuration; metadata = results.metadata;
exportFiles = ["buildSensorCountHandoff.m","plotSensorCountComparison.m","writeSensorCountHandoff.m"];
exportSourceSnapshot = cell(numel(exportFiles),2);
for k = 1:numel(exportFiles)
    exportSourceSnapshot{k,1} = exportFiles(k);
    exportSourceSnapshot{k,2} = fileread(fullfile(fileparts(mfilename("fullpath")),exportFiles(k)));
end
save(fullfile(directory,"configuration_and_provenance.mat"),"cfg","metadata","exportSourceSnapshot");
geometryKeys = unique(summary(:,["configurationId","sensorCount","ringCount"]),"rows","stable");
geometryRows = cell(height(geometryKeys),1);
for k = 1:height(geometryKeys)
    key = geometryKeys(k,:);
    g = createComparisonGeometry(cfg,key.configurationId,key.sensorCount,key.ringCount);
    stem = key.configurationId+compose("_N%d_K%d",key.sensorCount,key.ringCount);
    positionTable = array2table(g.sensorPositions_m,VariableNames=["x_m","y_m","z_m"]);
    if isfield(g.layout,"channels")
        coordinates = [g.layout.channels,positionTable];
        writetable(g.layout.rings,fullfile(directory,stem+"_rings.csv"));
    else
        coordinates = [table((1:key.sensorCount).',VariableNames="channelIndex"),positionTable];
    end
    writetable(coordinates,fullfile(directory,stem+"_coordinates.csv"));
    writetable(g.metrics.spacingSummary,fullfile(directory,stem+"_spacing.csv"));
    row = key;
    row.radialDiameter_m = g.metrics.radialDiameter_m;
    row.axialHeight_m = g.metrics.axialHeight_m;
    row.maximumPairwiseSeparation_m = g.metrics.maximumPairwiseSeparation_m;
    row.minimumSpacing_m = min(g.metrics.pairSpacings.distance_m);
    geometryRows{k} = row;
end
writetable(vertcat(geometryRows{:}),fullfile(directory,"geometry_summary.csv"));
if cfg.output.writeFigures, plotSensorCountComparison(summary,directory); end
fid = fopen(fullfile(directory,"READ_ME.md"),"w");
if fid<0, error("memsArray:HandoffWriteFailed","Cannot create handoff notes."); end
cleanup = onCleanup(@()fclose(fid));
fprintf(fid,"# Hardware screening: simulated array designs and sensor counts\n\n");
fprintf(fid,"Study: %s. MATLAB %s. Algorithm %s. Seed base %.0f.\n\n",cfg.studySize,metadata.matlabRelease,results.algorithmVersion,cfg.random.seed);
fprintf(fid,"Matched radial envelope %.6g mm; stacked height %.6g mm; planar height zero. This does not hold 3D aperture, spacing, cost or electrical power fixed. Stack rings: %s; sensors are allocated as evenly as possible, remainder to lower rings first. Ring tables give actual populations and phases.\n\n",1e3*cfg.comparison.radialDiameter_m,1e3*cfg.comparison.stackHeight_m,mat2str(cfg.comparison.numRings));
fprintf(fid,"design_sensor_summary.csv has one fixed-direction-mixture row per design/count/ring/frequency/SNR/detector. Keep detectors and conditions separate. All configured conditions, including unfavorable results, are retained. Direction-specific results and original trials are in the parent directory. H0 observations repeat across direction rows: do not sum them.\n\n");
fprintf(fid,"within_* graphs compare sensor counts within each design; across_* graphs compare designs at equal counts. PDF figures are vector exports; PNGs are previews. Pd/Pfa intervals are %.1f%% Wilson intervals; median/p95 localization values are sampled distributions, not confidence bounds. Missing total-angle estimates are counted and excluded from error statistics.\n\n",100*cfg.analysis.confidenceLevel);
fprintf(fid,"adjacent_sensor_changes.csv compares successive tested counts within the same design, ring count, frequency, SNR and detector. Positive detection change and error reduction indicate improvement. Seeds are disjoint: differences are descriptive, unpaired and have no confidence intervals. Do not interpret small deltas as established superiority.\n\n");
fprintf(fid,"Thresholds use independent H0 calibration for each configuration at common nominal Pfa %.4g; observed Pfa is reported. H0 calibration/evaluation observations per block: %d/%d. Expected evaluation false alarms %.3g; required diagnostic minimum %.3g. Smoke is workflow verification, not hardware selection evidence.\n\n",cfg.analysis.falseAlarmProbability,cfg.monteCarlo.numCalibrationH0Trials,cfg.monteCarlo.numEvaluationH0Trials,cfg.monteCarlo.numEvaluationH0Trials*cfg.analysis.falseAlarmProbability,cfg.analysis.minimumExpectedFalseAlarms);
fprintf(fid,"Timing: %s Detector runtime per evaluation excludes shared localization and is not embedded-hardware timing.\n\n",metadata.timingDefinition);
fprintf(fid,"Coordinates are meters about the sensor centroid; +z follows the stack axis. Azimuth runs +x toward +y; elevation is above xy. Channel indices preserve simulation order. Stacked rings include channel-to-ring mapping; planar coordinates preserve generator order. See parent MAT for full geometry, source snapshot, seeds, scan grid, software and toolbox provenance.\n\n");
fprintf(fid,"Model: %s Planar arrays have elevation-sign ambiguity; report physical total angular error rather than replacing it with mirror-equivalent error. Detection uses the known tone. Localization frequency selection is declared in the model above; known-frequency results are not blind-frequency performance.\n\n",metadata.processingModel);
fprintf(fid,"Limitations: hypothetical ideal microphones and independent Gaussian noise; no enclosure, casing, electronics, correlated noise or validated underwater model. Sampling/spacing diagnostics do not establish absence of spatial aliasing. Results screen designs; hardware selection also needs microphone footprint/clearance, routing, channel capacity, power, cost and measured validation. No hardware acceptance criteria are assumed.\n");
fprintf("Hardware handoff written to %s\n",directory);
end
