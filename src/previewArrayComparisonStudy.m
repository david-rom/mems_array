function preview = previewArrayComparisonStudy(cfg)
%PREVIEWARRAYCOMPARISONSTUDY Validated block manifest and workload, no files/run.
arguments
    cfg (1,1) struct
end
directions=validateArrayComparisonConfig(cfg);
identities=createArrayComparisonBlockIdentities(cfg);
numBlocks=height(identities);
rows=cell(numBlocks,1);
for k=1:numBlocks
    identity=identities(k,:);
    geometry=createComparisonGeometry(cfg,identity.configurationId,identity.sensorCount,identity.ringCount);
    duration=max(cfg.signal.observationDuration_s,cfg.signal.minimumCycles/identity.frequency_Hz);
    row=identity;
    row.radialDiameter_m=geometry.metrics.radialDiameter_m;
    row.axialHeight_m=geometry.metrics.axialHeight_m;
    row.aperture_m=geometry.metrics.maximumPairwiseSeparation_m;
    row.observationDuration_s=duration;
    rows{k}=row;
end
preview.blocks=vertcat(rows{:});
preview.numBlocks=numBlocks;
preview.numDirections=numel(directions.azimuths_deg);
preview.numScanDirections=numel(cfg.detectors.directionGrid.azimuths_deg);
preview.numCalibrationObservations=numBlocks*cfg.monteCarlo.numCalibrationH0Trials;
preview.numH0Observations=numBlocks*cfg.monteCarlo.numEvaluationH0Trials;
preview.numH1Observations=numBlocks*preview.numDirections*cfg.monteCarlo.numH1TrialsPerDirection;
preview.numTotalObservations=preview.numCalibrationObservations+preview.numH0Observations+preview.numH1Observations;
preview.numDirectionRows=numBlocks*preview.numDirections*numel(cfg.detectors.types);
stride=max([cfg.monteCarlo.numCalibrationH0Trials,cfg.monteCarlo.numEvaluationH0Trials,preview.numDirections*cfg.monteCarlo.numH1TrialsPerDirection])+1;
if cfg.random.seed+3*stride*numBlocks>double(intmax("uint32"))
    error("memsArray:ComparisonSeedRangeExceeded","Matrix exceeds the uint32 seed range.");
end
end
