function results = runSensorCountComparison(cfg)
%RUNSENSORCOUNTCOMPARISON Run existing 3D engine and export hardware handoff.
%   CFG controls all scientific settings and the output folder. Use a fresh
%   folder when changing settings; compatible checkpoints remain resumable.
arguments
    cfg (1,1) struct = sensorCountComparisonConfig("smoke")
end
preview = previewArrayComparisonStudy(cfg);
fprintf("Sensor-count comparison: %d blocks, %d observations.\n", ...
    preview.numBlocks,preview.numTotalObservations);
results = runArrayComparisonStudy(cfg);
writeSensorCountHandoff(results);
end
