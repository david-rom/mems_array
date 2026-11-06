function study = runExpandedScreeningStudy(outputDirectory, profiles)
%RUNEXPANDEDSCREENINGSTUDY Resumable main/stress screening with separate exports.
%   Uses validated known-bin sufficient statistics of the existing Gaussian
%   model. Medium/geometry are explicitly configured; no tank/casing claim.
arguments
    outputDirectory (1,1) string
    profiles (1,2) cell = {expandedScreeningConfig("main"),expandedScreeningConfig("stress")}
end
root = string(fileparts(fileparts(mfilename("fullpath"))));
outputDirectory = string(resolveProjectPath(root,outputDirectory));
for k = 1:2, validateExpandedScreeningConfig(profiles{k}); end
if profiles{1}.screening.group~="main" || profiles{2}.screening.group~="stress" || ...
        ~isequaln(commonSettings(profiles{1}),commonSettings(profiles{2}))
    error("memsArray:UnmatchedScreeningProfiles","Main/stress must share all physical and processing settings.");
end
[sourceSnapshot,sourceHash] = screeningSourceSnapshot(root);
scientificProfiles = {scientificSettings(profiles{1}),scientificSettings(profiles{2})};
manifest = [screeningManifest(profiles{1});screeningManifest(profiles{2})];
if ~isfolder(outputDirectory), mkdir(outputDirectory); end
planFile = fullfile(outputDirectory,"prespecified_plan.mat");
if isfile(planFile)
    previous = load(planFile,"scientificProfiles","sourceHash");
    if ~isequaln(previous.scientificProfiles,scientificProfiles) || previous.sourceHash~=sourceHash
        error("memsArray:IncompatibleScreeningPlan","Use a new folder for changed scientific settings or source.");
    end
else
    metadata = createRunMetadata(root);
    save(planFile,"scientificProfiles","sourceSnapshot","sourceHash","metadata");
end
writetable(manifest,fullfile(outputDirectory,"planned_conditions.csv"));
for group = ["main","stress"]
    folder = fullfile(outputDirectory,group,"checkpoints");
    if ~isfolder(folder), mkdir(folder); end
end
cases = unique(manifest(:,["configurationId","sensorCount","frequency_Hz"]),"rows","stable");
summaryRows = cell(height(manifest),1); directionRows = summaryRows;
geometryRows = cell(height(cases),1); geometryNames = strings(height(cases),1); geometryIndex = 0;
cleanRows = cell(height(cases),1);
completed = 0; invocationTimer = tic;
fprintf("Expanded screening: %d conditions, %d cases; independent main/stress outputs.\n",height(manifest),height(cases));
for caseIndex = 1:height(cases)
    c = cases(caseIndex,:);
    context = prepareScreeningCase(profiles{1},c.configurationId,c.sensorCount,c.frequency_Hz);
    geometryName = c.configurationId+"_N"+c.sensorCount;
    if ~any(geometryNames==geometryName)
        geometryIndex = geometryIndex+1; geometryNames(geometryIndex) = geometryName;
        geometryRows{geometryIndex} = exportGeometry(context.geometry,fullfile(outputDirectory,"geometry"));
    end
    cleanRows{caseIndex} = noiseFreeReference(context,profiles{1});
    selected = find(manifest.configurationId==c.configurationId & manifest.sensorCount==c.sensorCount & manifest.frequency_Hz==c.frequency_Hz);
    for index = selected.'
        identity = manifest(index,:);
        groupIndex = 1; if identity.studyGroup=="stress", groupIndex = 2; end
        cfg = profiles{groupIndex};
        checkpoint = fullfile(outputDirectory,identity.studyGroup,"checkpoints",compose("block_%05d.mat",identity.blockIndex));
        key = struct(configuration=scientificProfiles{groupIndex},identity=identity,sourceHash=sourceHash);
        reused = false;
        if isfile(checkpoint) && cfg.execution.resumeFromCheckpoints
            saved = load(checkpoint,"key","block");
            if ~isfield(saved,"key") || ~isequaln(saved.key,key) || ~isfield(saved,"block")
                error("memsArray:IncompatibleScreeningCheckpoint","Changed or incomplete checkpoint: %s",checkpoint);
            end
            block = saved.block; reused = true;
        else
            block = runProjectedScreeningBlock(cfg,context,identity.inputSNR_dB,identity.calibrationSeed);
            block.identity = identity;
            tempPath = string(tempname(fileparts(checkpoint)))+".mat";
            save(tempPath,"key","block");
            movefile(tempPath,checkpoint,"f");
        end
        summaryRows{index} = block.summary;
        directionRows{index} = [repmat(identity,height(block.directionSummary),1),block.directionSummary];
        completed = completed+1;
        fprintf("Condition %d/%d: %s %s N=%d %g Hz %g dB; reused=%d; elapsed %.1f s\n", ...
            completed,height(manifest),identity.studyGroup,c.configurationId,c.sensorCount,c.frequency_Hz,identity.inputSNR_dB,reused,toc(invocationTimer));
    end
end
writetable(vertcat(geometryRows{1:geometryIndex}),fullfile(outputDirectory,"geometry_summary.csv"));
writetable(vertcat(cleanRows{:}),fullfile(outputDirectory,"noise_free_reference.csv"));
study.outputDirectory = outputDirectory;
study.sourceHash = sourceHash;
study.manifest = manifest;
for k = 1:2
    cfg = profiles{k}; group = cfg.screening.group;
    mask = manifest.studyGroup==group;
    summary = sortrows(vertcat(summaryRows{mask}),["configurationId","sensorCount","frequency_Hz","inputSNR_dB"]);
    directions = vertcat(directionRows{mask});
    folder = fullfile(outputDirectory,group);
    writetable(summary,fullfile(folder,"design_sensor_summary.csv"));
    writetable(directions,fullfile(folder,"direction_summary.csv"));
    marginal = adjacentChanges(summary);
    writetable(marginal,fullfile(folder,"adjacent_sensor_changes.csv"));
    save(fullfile(folder,"screening_summary.mat"),"cfg","summary","directions","marginal","sourceHash");
    if cfg.output.writeFigures, plotExpandedScreening(summary,fullfile(folder,"graphs")); end
    study.(group) = summary;
end
writeNotes(outputDirectory,profiles);
save(fullfile(outputDirectory,"completed_screening_study.mat"),"study");
fprintf("EXPANDED SCREENING COMPLETE: %d main rows; %d stress rows. Output %s\n",height(study.main),height(study.stress),outputDirectory);
end

function common = commonSettings(cfg)
common = scientificSettings(cfg);
common = rmfield(common,["studySize","random"]);
common.screening = rmfield(common.screening,"group");
common.noise = rmfield(common.noise,"inputSNR_dB");
end

function scientific = scientificSettings(cfg)
scientific = rmfield(cfg,["output","execution"]);
end

function manifest = screeningManifest(cfg)
count = numel(cfg.comparison.configurations)*numel(cfg.array.sensorCounts)*numel(cfg.signal.frequencies_Hz)*numel(cfg.noise.inputSNR_dB);
rows = cell(count,1); index = 0;
for id = cfg.comparison.configurations
    for n = cfg.array.sensorCounts
        for f = cfg.signal.frequencies_Hz
            for snr = cfg.noise.inputSNR_dB
                index = index+1;
                rows{index} = table(cfg.screening.group,index,id,n,f,snr,cfg.random.seed+10*(index-1), ...
                    VariableNames=["studyGroup","blockIndex","configurationId","sensorCount","frequency_Hz","inputSNR_dB","calibrationSeed"]);
            end
        end
    end
end
manifest = vertcat(rows{:});
if max(manifest.calibrationSeed)+2>double(intmax("uint32")), error("memsArray:ScreeningSeedRange","Study exceeds seed range."); end
end

function [snapshot,hash] = screeningSourceSnapshot(root)
files = [dir(fullfile(root,"src","*.m"));dir(fullfile(root,"config","*.m"))];
snapshot = cell(numel(files),2);
digest = java.security.MessageDigest.getInstance('SHA-256');
for k = 1:numel(files)
    name = erase(string(fullfile(files(k).folder,files(k).name)),root);
    content = string(fileread(fullfile(files(k).folder,files(k).name)));
    snapshot(k,:) = {name,content};
    bytes = unicode2native(char(name+newline+content+newline),'UTF-8');
    digest.update(typecast(uint8(bytes),'int8'));
end
bytes = typecast(int8(digest.digest()),'uint8');
hash = lower(string(reshape(dec2hex(bytes,2).',1,[])));
end

function row = exportGeometry(g,folder)
if ~isfolder(folder), mkdir(folder); end
stem = g.configurationId+"_N"+g.sensorCount;
positions = array2table(g.sensorPositions_m,VariableNames=["x_m","y_m","z_m"]);
if isfield(g.layout,"channels")
    coordinates = [g.layout.channels,positions];
    writetable(g.layout.rings,fullfile(folder,stem+"_rings.csv"));
else
    coordinates = [table((1:g.sensorCount).',VariableNames="channelIndex"),positions];
end
writetable(coordinates,fullfile(folder,stem+"_coordinates.csv"));
writetable(g.metrics.spacingSummary,fullfile(folder,stem+"_spacing.csv"));
row = table(g.configurationId,g.sensorCount,g.ringCount,g.metrics.radialDiameter_m,g.metrics.axialHeight_m, ...
    g.metrics.maximumPairwiseSeparation_m,min(g.metrics.pairSpacings.distance_m), ...
    VariableNames=["configurationId","sensorCount","ringCount","radialDiameter_m","axialHeight_m","aperture_m","minimumSpacing_m"]);
if isfield(g,"packingCount")
    row.packingCount = g.packingCount; row.sensorsPerRing = g.sensorsPerRing;
    row.strandCount = g.strandCount; row.samplesPerTurnPerStrand = g.samplesPerTurnPerStrand;
    row.turnsPerStrand = g.turnsPerStrand; row.pitch_m = g.pitch_m;
    row.axialLevelSeparation_m = g.axialLevelSeparation_m;
end
end

function rows = noiseFreeReference(context,cfg)
[~,index] = scanKnownToneCoefficients(context.cleanCoefficients_Pa,context.steering);
rows = table(repmat(context.geometry.configurationId,numel(index),1),repmat(context.geometry.sensorCount,numel(index),1), ...
    repmat(context.frequency_Hz,numel(index),1),context.directions.azimuths_deg.',context.directions.elevations_deg.', ...
    cfg.detectors.directionGrid.azimuths_deg(index).',cfg.detectors.directionGrid.elevations_deg(index).', ...
    VariableNames=["configurationId","sensorCount","frequency_Hz","trueAzimuth_deg","trueElevation_deg","estimatedAzimuth_deg","estimatedElevation_deg"]);
rows.totalAngularError_deg = zeros(height(rows),1);
for k = 1:height(rows)
    error = calculateDirectionErrors(rows.estimatedAzimuth_deg(k),rows.estimatedElevation_deg(k),rows.trueAzimuth_deg(k),rows.trueElevation_deg(k));
    rows.totalAngularError_deg(k) = error.totalAngularError_deg;
end
end

function marginal = adjacentChanges(summary)
keys = ["studyGroup","configurationId","frequency_Hz","inputSNR_dB"];
groups = unique(summary(:,keys),"rows","stable"); rows = cell(height(summary),1); index = 0;
for k = 1:height(groups)
    group = groups(k,:);
    selected = sortrows(summary(summary.configurationId==group.configurationId & summary.frequency_Hz==group.frequency_Hz & ...
        summary.inputSNR_dB==group.inputSNR_dB,:),"sensorCount");
    for j = 2:height(selected)
        index = index+1; current = selected(j,:); previous = selected(j-1,:);
        row = current(:,[keys,"sensorCount"]);
        row.previousSensorCount = previous.sensorCount;
        row.additionalSensors = current.sensorCount-previous.sensorCount;
        row.detectionChange_pp = 100*(current.detectionProbability-previous.detectionProbability);
        row.totalAngularMedianReduction_deg = previous.allTotalAngularErrorMedian_deg-current.allTotalAngularErrorMedian_deg;
        row.totalAngularP95Reduction_deg = previous.allTotalAngularErrorP95_deg-current.allTotalAngularErrorP95_deg;
        row.gainChange_dB = current.gainVsReferenceSameBandwidth_dBMedian-previous.gainVsReferenceSameBandwidth_dBMedian;
        row.detectionChangePerAddedSensor_pp = row.detectionChange_pp/row.additionalSensors;
        rows{index} = row;
    end
end
if index==0, marginal = table(); else, marginal = vertcat(rows{1:index}); end
end

function writeNotes(directory,profiles)
cfg = profiles{1};
if isfield(cfg,"geometryStudy")
    writeWaterHelixNotes(directory,profiles);
    return
end
fid = fopen(fullfile(directory,"START_HERE.md"),"w");
if fid<0, error("memsArray:ScreeningReportWrite","Cannot write study notes."); end
cleanup = onCleanup(@()fclose(fid));
fprintf(fid,"# Array design screening: main and separate stress tests\n\n");
fprintf(fid,"Designs: %s. Sensor counts: %s. Frequencies (Hz): %s. Fixed observation %.3g ms; sample rate %.0f Hz.\n\n",join(cfg.comparison.configurations,", "),mat2str(cfg.array.sensorCounts),mat2str(cfg.signal.frequencies_Hz),1000*cfg.signal.observationDuration_s,cfg.sampling.sampleRate_Hz);
fprintf(fid,"Main input SNR (dB): %s. Stress only: %s. Input SNR uses nominal source-reference RMS versus full-band per-channel time-domain Gaussian noise; it is not the narrowband output SNR or a measured operating requirement.\n\n",mat2str(cfg.noise.inputSNR_dB),mat2str(profiles{2}.noise.inputSNR_dB));
fprintf(fid,"Per condition: %d independent calibration H0, %d evaluation H0, %d source directions and %d H1 trials per direction. Nominal Pfa %.3g. Detection and false-alarm bounds are %.1f%% Wilson intervals. Median/p95 direction errors are sample distributions, not confidence limits. Differences between sensor counts are descriptive and unpaired.\n\n",cfg.monteCarlo.numCalibrationH0Trials,cfg.monteCarlo.numEvaluationH0Trials,numel(cfg.source.azimuths_deg)*numel(cfg.source.elevations_deg),cfg.monteCarlo.numH1TrialsPerDirection,cfg.analysis.falseAlarmProbability,100*cfg.analysis.confidenceLevel);
fprintf(fid,"Primary processing is fixed: known-tone delay-and-sum detection and joint azimuth/elevation localization on a %.3g-degree azimuth grid. This compares designs, not competing detector algorithms or unknown-frequency performance. Linear arrays have direction ambiguities; planar layouts have elevation-sign ambiguity. The noise-free reference retains those effects.\n\n",min(diff(cfg.detectors.directionGrid.azimuths_deg(cfg.detectors.directionGrid.elevations_deg==0))));
fprintf(fid,"Physics: existing synthetic spherical free-field clean propagation, same interpolation/crop and target-bin extraction; plane-wave steering. Medium %s, sound speed %.6g m/s. Fixed radial envelope %.6g mm; stacked overall height %.6g mm, %d rings. Spacing/aperture vary with count; cost and electrical power are not fixed or modeled. Coordinates are meters, centroid-centered; channel order is preserved. Linear ringCount=0 means no rings.\n\n",cfg.environment.mediumName,cfg.environment.speedOfSound_mps,1000*cfg.comparison.radialDiameter_m,1000*cfg.comparison.stackHeight_m,cfg.comparison.numRings);
fprintf(fid,"Acceleration: all prescribed tones have an integer number of cycles in the common rectangular record, below Nyquist. Independent real Gaussian time noise projects to independent complex coefficients with real/imag variance 2*sigma_time^2/M. The engine samples that exact sufficient-statistic distribution and uses existing clean-waveform projection and steering. It does not create recorded/noise waveforms or claim equality of individual random time series. Dataset seeds and trial draw indices reproduce projected observations. No change to physical/noise assumptions; no broadband energy detector or blind frequency search is represented. See validation tests and algorithm documentation.\n\n");
fprintf(fid,"Folders main and stress have separate condition tables, direction tables, adjacent-count changes and PDF/PNG graphs. Within-design graphs vary counts across SNR; cross-design graphs compare equal counts. Geometry and noise-free-reference tables are shared. Per-condition checkpoints retain calibration statistics and every evaluation trial. The plan saves full configurations, software metadata and source snapshot/hash. Compatible checkpoints resume; changed scientific settings/source require a new folder. Simulation runtime is not a hardware processing-time estimate.\n\n");
fprintf(fid,"Limitations: ideal omnidirectional sensors and independent Gaussian noise; no casing, enclosure, microphone response/tolerances, electronics, correlated noise or validated water/well model. Scalar spacing/wavelength diagnostics do not establish absence of aliasing. The hydrophone recording did not establish clean/noise SNR or true directions, and was not substituted as either component. Low-frequency aperture limits and high-frequency ambiguities remain visible. No hardware acceptance criteria or winning design are assumed.\n");
end
