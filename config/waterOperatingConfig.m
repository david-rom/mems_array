function cfg = waterOperatingConfig(profile)
%WATEROPERATINGCONFIG Burst/gate atlas and fixed-noise source-level sweeps.
% All geometry, tank and channel assumptions are inherited explicitly from
% waterRobustnessConfig; this is an opt-in study, not measured hardware.
arguments
    profile (1,1) string {mustBeMember(profile,["bounded","research"])} = "bounded"
end
cfg=waterOptimizationConfig("bounded");
cfg.profile="operating-"+profile;
cfg.signal.frequencies_Hz=1000;
cfg.operating.atlasBurstDurations_s=[.001,.005,.02];
cfg.operating.atlasGateDurations_s=[.0005,.001,.002,.005,.01,.02];
cfg.operating.atlasOffsets_s=[.0001,.002];
cfg.operating.sweepBurstDurations_s=[.005,.02];
cfg.operating.sweepGateDurations_s=[.001,.005,.02];
cfg.operating.sweepOffsets_s=.0001;
cfg.operating.sourceReferenceSNRs_dB=[-45,-35,-25,-15,-5,5,15];
cfg.operating.noiseRms_Pa=10^(15/20); % Fixed broadband time-domain RMS.
cfg.operating.referenceSourceRmsAt1m_Pa=1;
cfg.operating.noiseReplicateIds=[1,2]; % Independent noise, nominal hardware.
cfg.operating.seedBase=720000000;
cfg.operating.targets=struct(pdLower95=.9,jointLower95=.8,pfaUpper95=.1);
cfg.operating.azimuths_deg=[37,127,217,307];
cfg.operating.elevations_deg=[-60,0,60];
cfg.operating.numH1PerDirection=32;
cfg.monteCarlo.numCalibrationH0=512;
cfg.monteCarlo.numEvaluationH0=1024;
% Fields outside this study are not silently interpreted as tuning options.
cfg.comparison.methods="delay-and-sum";
cfg.comparison.numNoiseFit=2; % API placeholder; DAS never fits covariance.
base=cfg.evaluation.scenarios(3); % Nominal point source, no reflection.
conditions=repmat(struct(id="",range_m=1,stage=base),1,5);
conditions(1).id="direct-r1";
conditions(2).id="echo-2ms"; conditions(2).stage.reflectionModel="echo";
conditions(2).stage.echoDelay_s=.002;
conditions(3).id="echo-10ms"; conditions(3).stage.reflectionModel="echo";
conditions(3).stage.echoDelay_s=.01;
conditions(4).id="tank-r0p5"; conditions(4).range_m=.5;
conditions(4).stage.reflectionModel="tank";
conditions(5).id="tank-r1p4"; conditions(5).range_m=1.4;
conditions(5).stage.reflectionModel="tank";
for k=1:numel(conditions), conditions(k).stage.id=conditions(k).id; end
cfg.operating.conditions=conditions;
if profile=="research"
    cfg.operating.atlasOffsets_s=[0,.0001,.0005,.002,.005];
    cfg.operating.sweepOffsets_s=[.0001,.002];
    cfg.operating.sourceReferenceSNRs_dB=-50:5:20;
    cfg.operating.noiseReplicateIds=1:4;
    cfg.operating.numH1PerDirection=100;
    cfg.monteCarlo.numCalibrationH0=2000;
    cfg.monteCarlo.numEvaluationH0=4000;
end
cfg.provenance.operating="Prespecified gate/level sensitivity, fixed noise and source amplitude sweep; nominal channels; known carrier and oracle center-arrival timing";
cfg.provenance.level="Source-reference SNR at 1 m against fixed broadband time-domain noise; not post-projection or received total multipath SNR, not calibrated hardware SPL";
end
