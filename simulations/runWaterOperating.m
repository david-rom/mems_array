% Burst/gate atlas and fixed-noise source-level sweep. No prior run overwritten.
projectRoot=fileparts(fileparts(mfilename("fullpath")));
addpath(fullfile(projectRoot,"src"),fullfile(projectRoot,"config"));
cfg=waterOperatingConfig("bounded");
atlasPlan=createWaterOperatingPlan(cfg,"atlas");
sweepPlan=createWaterOperatingPlan(cfg,"sweep");
fprintf("Preview: %d timing cases, %d noise sweep cases, %d levels per case\n", ...
    height(atlasPlan),height(sweepPlan),numel(cfg.operating.sourceReferenceSNRs_dB));
directory=fullfile("results","water_operating", ...
    "bounded_"+string(datetime("now",Format="yyyyMMdd_HHmmss_SSS")));
study=runWaterOperatingStudy(cfg,directory);
plotWaterOperatingStudy(study);
