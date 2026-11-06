function cfg = sensorCountComparisonConfig(studySize)
%SENSORCOUNTCOMPARISONCONFIG Matched designs and counts for hardware screening.
%   Smoke verifies the workflow; full provides a bounded screening study.
arguments
    studySize (1,1) string {mustBeMember(studySize,["smoke","full"])} = "smoke"
end
cfg = arrayComparisonConfig("smoke");
cfg.studySize = "sensor-count-"+studySize;
cfg.array.sensorCounts = [8,16];
cfg.comparison.numRings = 2;
cfg.signal.frequencies_Hz = 10e3;
cfg.localization.frequencySelection = "target"; % Explicitly known-tone benchmark.
cfg.noise.inputSNR_dB = [-30,-15];
cfg.provenance.sensorCountComparison = "Hypothetical fixed radial envelope; fixed two-ring stack height. Counts change spacing, not envelope. No fixed cost or power assumption.";
cfg.output.directory = fullfile("results","sensor_count_comparison",studySize);
if studySize == "full"
    cfg.array.sensorCounts = [8,16,32,64];
    cfg.noise.inputSNR_dB = [-35,-25,-15];
    cfg.source.azimuths_deg = [37,127,217,307];
    cfg.source.elevations_deg = [-30,0,30];
    cfg.detectors.directionGrid = createDirectionGrid(0:5:355,-90:5:90);
    cfg.monteCarlo.numCalibrationH0Trials = 500;
    cfg.monteCarlo.numEvaluationH0Trials = 500;
    cfg.monteCarlo.numH1TrialsPerDirection = 50;
end
end
