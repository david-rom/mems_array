%RUNWATERADAPTIVE Independent multisnapshot adaptive beamforming benchmark.
% Run from project root after addpath("src","config"). Research is opt-in.
cfg=waterAdaptiveConfig("bounded");
validateWaterAdaptiveConfig(cfg);
folder=fullfile("results","water_adaptive",string(datetime("now",Format="yyyyMMdd_HHmmss_SSS")));
study=runWaterAdaptiveStudy(cfg,folder);
disp(study.summary);
