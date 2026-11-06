function [master, pooled] = buildArrayComparisonTables(results)
%BUILDARRAYCOMPARISONTABLES Lossless separate direction and fixed-mixture views.
%   Original summary columns remain in SI units and full precision. Added
%   geometry/calibration fields are descriptive; repeated H0 is block-shared.
arguments
    results (1,1) struct
end
if ~isfield(results,"summary") || ~istable(results.summary) || ~isfield(results,"configuration")
    error("memsArray:InvalidComparisonResults","Expected comparison summary table and configuration.");
end
required=["configurationId","sensorCount","frequency_Hz","inputSNR_dB","detectorType","scope","trueAzimuth_deg","trueElevation_deg","blockIndex"];
if ~all(ismember(required,string(results.summary.Properties.VariableNames)))
    error("memsArray:InvalidComparisonResults","Missing master table keys.");
end
source=results.summary;
if any(~ismember(source.scope,["noise-trials-at-fixed-direction","fixed-direction-mixture"]))
    error("memsArray:InvalidComparisonResults","Unknown summary scope.");
end
cfg=results.configuration;
source.numCalibrationH0Trials=repmat(cfg.monteCarlo.numCalibrationH0Trials,height(source),1);
source.referenceMicrophone=repmat(cfg.powerAccounting.referenceMicrophone,height(source),1);
source.sourceRange_m=repmat(cfg.source.range_m,height(source),1);
source.numScanDirections=repmat(numel(cfg.detectors.directionGrid.azimuths_deg),height(source),1);
if ~ismember("ringCount",string(source.Properties.VariableNames))
    if ~isscalar(cfg.comparison.numRings)
        error("memsArray:MissingComparisonRingCount","Sweep results must retain ringCount per block.");
    end
    source.ringCount=ones(height(source),1);
    source.ringCount(source.configurationId=="multiple-ring")=2;
    source.ringCount(startsWith(source.configurationId,"stacked"))=cfg.comparison.numRings;
end
source.h0SharedAcrossDirections=true(height(source),1);
leading=["configurationId","sensorCount","ringCount","frequency_Hz","inputSNR_dB","trueAzimuth_deg","trueElevation_deg","detectorType",...
    "detectionProbability","falseAlarmProbability","allVerticalErrorMedian_deg","allVerticalErrorP95_deg",...
    "allTotalAngularErrorMedian_deg","allTotalAngularErrorP95_deg","outputSNR_dBMedian",...
    "gainVsReferenceSameBandwidth_dBMedian","planarElevationSignAmbiguous"];
leading=leading(ismember(leading,string(source.Properties.VariableNames)));
source=movevars(source,cellstr(leading),Before=1);
master=source(source.scope=="noise-trials-at-fixed-direction",:);
pooled=source(source.scope=="fixed-direction-mixture",:);
keys=["configurationId","sensorCount","frequency_Hz","inputSNR_dB","trueAzimuth_deg","trueElevation_deg","detectorType","ringCount"];
if height(unique(master(:,keys),"rows"))~=height(master)
    error("memsArray:DuplicateMasterRows","Master table must have exactly one row per configuration/test/direction/detector.");
end
if height(unique(pooled(:,keys([1:4,7,8])),"rows"))~=height(pooled)
    error("memsArray:DuplicatePooledRows","Pooled table must have one row per configuration/test/detector.");
end
master=sortrows(master,keys);
pooled=sortrows(pooled,keys([1:4,7,8]));
master.Properties.Description="Direction-specific simulated comparison; H0 counts/rates repeat within each block. Do not sum repeated H0 counts.";
pooled.Properties.Description="Fixed source-direction mixture; do not combine with direction-specific rows.";
end
