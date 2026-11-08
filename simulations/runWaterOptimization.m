%RUNWATEROPTIMIZATION Prespecified accuracy tuning and held-out staged study.
% Run from project root after addpath("src","config"). Research is opt-in.
cfg=waterOptimizationConfig("bounded");
disp(validateWaterOptimizationConfig(cfg));
folder=fullfile("results","water_optimization",string(datetime("now",Format="yyyyMMdd_HHmmss_SSS")));
study=runWaterOptimizationStudy(cfg,folder);
plotWaterOptimizationStudy(study);
