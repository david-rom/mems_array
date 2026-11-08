function signal = createWaterOperatingSignals(cfg,identity)
%CREATEWATEROPERATINGSIGNALS Nominal single-burst coefficients and gate atlas.
% No noise or source-level sweep is introduced here. All diagnostics use the
% reference source amplitude; coefficients scale linearly in the sweep.
arguments
    cfg (1,1) struct
    identity table
end
if height(identity)~=1
    error("memsArray:OperatingIdentityRequired","Provide one manifest row.");
end
cfg.source.range_m=identity.range_m;
cfg.observation.offsetAfterCenterArrival_s=identity.gateOffset_s;
cfg.signal.amplitudeRmsAt1m_Pa=cfg.operating.referenceSourceRmsAt1m_Pa;
stage=cfg.operating.conditions(identity.conditionIndex).stage;
stage.burstDuration_s=identity.burstDuration_s;
stage.burstPeriod_s=max(stage.burstPeriod_s,stage.burstDuration_s+1/cfg.sampling.sampleRate_Hz);
g=createWaterRobustnessGeometry(cfg,identity.configurationId);
hardware=createWaterHardwareErrors(g.sensorCount,stage,1);
directions=createDirectionGrid(cfg.operating.azimuths_deg,cfg.operating.elevations_deg);
count=numel(directions.azimuths_deg); clean=zeros(g.sensorCount,count); direct=clean;
rows=cell(count,1); paths=rows;
for d=1:count
    path=createWaterAcousticPaths(cfg,g.sensorPositions_m,directions.azimuths_deg(d),directions.elevations_deg(d),stage);
    clean(:,d)=projectWaterBurst(cfg,path,identity.frequency_Hz,identity.gateDuration_s,stage,hardware);
    directPath=path; directPath.delay_s=path.delay_s(1,:); directPath.amplitudeRms_Pa=path.amplitudeRms_Pa(1,:);
    direct(:,d)=projectWaterBurst(cfg,directPath,identity.frequency_Hz,identity.gateDuration_s,stage,hardware);
    detail=describeWaterBurstGate(cfg,path,identity.frequency_Hz,identity.gateDuration_s,stage,hardware);
    detail.directionIndex=d; detail.trueAzimuth_deg=directions.azimuths_deg(d);
    detail.trueElevation_deg=directions.elevations_deg(d);
    detail.directProjectedPower_Pa2=mean(abs(direct(:,d)).^2)/2;
    detail.reflectedProjectedPower_Pa2=mean(abs(clean(:,d)-direct(:,d)).^2)/2;
    detail.directToReflectedProjectedPower_dB=10*log10(detail.directProjectedPower_Pa2/detail.reflectedProjectedPower_Pa2);
    rows{d}=struct2table(detail); paths{d}=path;
end
signal.cleanCoefficients_Pa=clean; signal.directCoefficients_Pa=direct;
signal.diagnostics=vertcat(rows{:}); signal.paths=paths;
signal.geometry=g; signal.hardware=hardware; signal.stage=stage;
signal.directions=directions; signal.cfg=cfg;
end
