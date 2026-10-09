function preview = previewArrayComparisonStudy(cfg)
%PREVIEWARRAYCOMPARISONSTUDY Validated block manifest and workload, no files/run.
arguments
    cfg (1,1) struct
end
directions=validateArrayComparisonConfig(cfg);
numBlocks=numel(cfg.comparison.configurations)*numel(cfg.array.sensorCounts)*numel(cfg.signal.frequencies_Hz)*numel(cfg.noise.inputSNR_dB);
rows=cell(numBlocks,1); k=0;
for id=cfg.comparison.configurations
    for n=cfg.array.sensorCounts
        geometry=createComparisonGeometry(cfg,id,n);
        for f=cfg.signal.frequencies_Hz
            for snr=cfg.noise.inputSNR_dB
                k=k+1;
                duration=max(cfg.signal.observationDuration_s,cfg.signal.minimumCycles/f);
                rows{k}=table(k,id,n,f,snr,geometry.metrics.radialDiameter_m,...
                    geometry.metrics.axialHeight_m,geometry.metrics.maximumPairwiseSeparation_m,duration,...
                    VariableNames=["blockIndex","configurationId","sensorCount","frequency_Hz","inputSNR_dB","radialDiameter_m","axialHeight_m","aperture_m","observationDuration_s"]);
            end
        end
    end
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
