function cfg = arrayComparisonConfig(studySize)
%ARRAYCOMPARISONCONFIG Hypothetical matched free-field 3D comparison matrix.
%   Smoke is workflow validation, not statistically resolved performance.
arguments
    studySize (1,1) string {mustBeMember(studySize,["smoke","full"])} = "smoke"
end
cfg = detectionStudyConfig("smoke");
cfg.studySize = studySize;
cfg.comparison.configurations = ["circular","multiple-ring","stacked-aligned","stacked-staggered"];
cfg.comparison.radialDiameter_m = 42.926e-3;
cfg.comparison.stackHeight_m = 30e-3;
cfg.comparison.numRings = 2;
cfg.array.sensorCounts = 8;
cfg.signal.frequencies_Hz = [1e3,10e3];
cfg.signal.minimumCycles = 5;
cfg.noise.inputSNR_dB = [-30,-15];
cfg.source.azimuths_deg = [37,127];
cfg.source.elevations_deg = [-30,30];
cfg.detectors.directionGrid = createDirectionGrid(0:15:345,-90:15:90);
cfg.monteCarlo.numCalibrationH0Trials = 40;
cfg.monteCarlo.numEvaluationH0Trials = 40;
cfg.monteCarlo.numH1TrialsPerDirection = 4;
cfg.execution.resumeFromCheckpoints = true;
cfg.output.directory = fullfile("results","array_comparison_3d",studySize);
cfg.output.writeFigures = true;
cfg.random.seed = 91000;
cfg.provenance.comparison = "Matched count and radial envelope; height and 3D aperture vary. Hypothetical stacks, not optimized hardware.";
if studySize=="full"
    cfg.array.sensorCounts = [8,16,32,64];
    cfg.signal.frequencies_Hz = [100,1e3,10e3,60e3];
    cfg.noise.inputSNR_dB = -40:5:0;
    cfg.source.azimuths_deg = [37,127,217,307];
    cfg.source.elevations_deg = [-60,-30,0,30,60];
    cfg.detectors.directionGrid = createDirectionGrid(0:5:355,-90:5:90);
    cfg.monteCarlo.numCalibrationH0Trials = 500;
    cfg.monteCarlo.numEvaluationH0Trials = 500;
    cfg.monteCarlo.numH1TrialsPerDirection = 100;
end
end
