%RUNARRAYRINGSWEEP Total microphone count and ring count at fixed stack envelope.
% Small preliminary study: increase directions/trials before design conclusions.
projectRoot = fileparts(fileparts(mfilename("fullpath")));
addpath(fullfile(projectRoot,"config"),fullfile(projectRoot,"src"));
cfg = arrayComparisonAppConfig("ring-sweep");
runStamp = string(datetime("now",TimeZone="UTC",Format="yyyyMMdd_HHmmss_SSS"));
cfg.output.directory = fullfile("results","array_comparison_3d","ring_sweep_"+runStamp);
results = runArrayComparisonStudy(cfg);
