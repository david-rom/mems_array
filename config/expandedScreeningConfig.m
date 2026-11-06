function cfg = expandedScreeningConfig(group)
%EXPANDEDSCREENINGCONFIG Prespecified broad known-tone design screening in air.
arguments
    group (1,1) string {mustBeMember(group,["main","stress"])} = "main"
end
cfg = sensorCountComparisonConfig("full");
cfg.studySize = "expanded-screening-"+group;
cfg.screening.group = group;
cfg.screening.engine = "projected-known-tone-v1";
cfg.comparison.configurations = ["linear","circular","multiple-ring","stacked-aligned","stacked-staggered"];
cfg.signal.frequencies_Hz = [100,1000,5000,10000,20000,40000,60000];
cfg.signal.observationDuration_s = .05;
cfg.detectors.types = "beamformed-target-bin";
cfg.localization.frequencySelection = "target";
cfg.monteCarlo.numCalibrationH0Trials = 1000;
cfg.monteCarlo.numEvaluationH0Trials = 1000;
cfg.monteCarlo.numH1TrialsPerDirection = 100;
cfg.noise.inputSNR_dB = [-25,-20,-15,-10,0,10];
cfg.random.seed = 1200000;
if group=="stress"
    cfg.noise.inputSNR_dB = [-35,-30];
    cfg.random.seed = 101200000;
end
cfg.output.directory = fullfile("results","expanded_screening",group);
cfg.provenance.screening = "Prespecified frequency/count/SNR grid; synthetic screening, not measured operating conditions. Same 50 ms duration and source mixture throughout.";
end
