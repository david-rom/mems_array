function cfg = arrayComparisonAppConfig(preset)
%ARRAYCOMPARISONAPPCONFIG Bounded small/medium settings; custom starts small.
arguments
    preset (1,1) string {mustBeMember(preset,["small","medium","custom"])} = "small"
end
cfg=arrayComparisonConfig("smoke");
cfg.studySize=preset;
cfg.output.directory=fullfile("results","array_comparison_3d","app_"+preset);
if preset=="medium"
    cfg.array.sensorCounts=[8,16];
    cfg.noise.inputSNR_dB=[-30,-20,-10];
    cfg.monteCarlo.numCalibrationH0Trials=200;
    cfg.monteCarlo.numEvaluationH0Trials=200;
    cfg.monteCarlo.numH1TrialsPerDirection=20;
end
end
