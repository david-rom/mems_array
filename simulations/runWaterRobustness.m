%RUNWATERROBUSTNESS Small opt-in waveform/echo sensitivity experiment.
% Run from project root. New timestamped folder; no legacy output overwritten.
cfg = waterRobustnessConfig("smoke");
preview = validateWaterRobustnessConfig(cfg);
disp(preview);
folder = fullfile("results","water_robustness",string(datetime("now",Format="yyyyMMdd_HHmmss_SSS")));
study = runWaterRobustnessStudy(cfg,folder);
plotWaterRobustnessStudy(study);
