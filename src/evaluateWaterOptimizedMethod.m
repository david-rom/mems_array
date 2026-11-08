function result = evaluateWaterOptimizedMethod(cfg, data, processor, developmentOnly)
%EVALUATEWATEROPTIMIZEDMETHOD Consistent angular and detection metrics.
% No parameter selection occurs here. Invalid methods retain NaN metrics and
% zero evaluated-trial counts; they are not treated as failures or successes.
arguments
    cfg (1,1) struct
    data (1,1) struct
    processor (1,1) struct
    developmentOnly (1,1) logical = false
end
row=struct(method=processor.candidate.method,candidateId=processor.candidate.id, ...
    eligible=processor.eligible,status=processor.status,statisticDefinition=processor.statisticDefinition, ...
    numInputH1=numel(data.truthIndex),numEvaluatedH1=0,numEvaluationH0=0, ...
    meanAngularError_deg=NaN,angularP95_deg=NaN,azimuthP95_deg=NaN,elevationP95_deg=NaN, ...
    bothAxisRate=NaN,bothAxisRateLower95=NaN,bothAxisRateUpper95=NaN, ...
    angularSuccessRate=NaN,angularSuccessRateLower95=NaN,angularSuccessRateUpper95=NaN, ...
    pd=NaN,pdLower95=NaN,pdUpper95=NaN,pfa=NaN,pfaLower95=NaN,pfaUpper95=NaN, ...
    jointRate=NaN,jointRateLower95=NaN,jointRateUpper95=NaN,threshold=NaN, ...
    undefinedAzimuthCount=0,nearAxisCount=0,nearAxisBothRate=NaN, ...
    minimumWhiteNoiseGain_dB=processor.minimumWhiteNoiseGain_dB, ...
    maximumWhiteNoiseGain_dB=processor.maximumWhiteNoiseGain_dB, ...
    minimumGradientFraction=processor.minimumGradientFraction, ...
    maximumGradientFraction=processor.maximumGradientFraction, ...
    maximumWeightDifferenceFromDAS=processor.maximumWeightDifferenceFromDAS, ...
    gradientMaxPhase_rad=processor.gradientMaxPhase_rad,featureCount=processor.featureCount);
row.inputSNR_dB=cfg.noise.inputSNR_dB;
if data.stage.noiseless, row.inputSNR_dB=Inf; end
row.duration_s=cfg.observation.durations_s; row.nominalPfa=cfg.detection.falseAlarmProbability;
result.trials=table; result.directionSummary=table;
result.calibrationStatistics=[]; result.evaluationH0Statistics=[];
if ~processor.eligible, result.summary=struct2table(row); return; end
[statistic,selected]=scanWaterOptimizedProcessor(data.observations_Pa,processor,cfg.comparison.batchSize);
estimate=cfg.processing.grid.directionVectors(:,selected);
truth=data.directions.directionVectors(:,data.truthIndex);
angular=atan2d(vecnorm(cross(estimate,truth,1),2,1),sum(estimate.*truth,1)).';
estimatedAz=cfg.processing.grid.azimuths_deg(selected).';
estimatedEl=cfg.processing.grid.elevations_deg(selected).';
trueAz=data.directions.azimuths_deg(data.truthIndex).';
trueEl=data.directions.elevations_deg(data.truthIndex).';
azimuth=abs(mod(estimatedAz-trueAz+180,360)-180); elevation=abs(estimatedEl-trueEl);
azimuth(abs(estimatedEl)==90 | abs(trueEl)==90)=NaN;
both=isfinite(azimuth) & azimuth<=cfg.analysis.axisTolerance_deg & elevation<=cfg.analysis.axisTolerance_deg;
angularSuccess=angular<=cfg.analysis.angularTolerance_deg;
nearAxis=abs(trueEl)>=cfg.analysis.nearAxisElevation_deg;
row.numEvaluatedH1=numel(angular); row.meanAngularError_deg=mean(angular);
row.angularP95_deg=calculateEmpiricalPercentile(angular,.95);
row.azimuthP95_deg=finitePercentile(azimuth); row.elevationP95_deg=finitePercentile(elevation);
row.bothAxisRate=mean(both);
[row.bothAxisRateLower95,row.bothAxisRateUpper95]=calculateWilsonInterval(sum(both),numel(both));
row.angularSuccessRate=mean(angularSuccess);
[row.angularSuccessRateLower95,row.angularSuccessRateUpper95]=calculateWilsonInterval(sum(angularSuccess),numel(angularSuccess));
row.undefinedAzimuthCount=sum(~isfinite(azimuth)); row.nearAxisCount=sum(nearAxis);
if any(nearAxis), row.nearAxisBothRate=mean(both(nearAxis)); end
detected=false(size(both));
if ~developmentOnly
    if isempty(data.calibrationH0) || isempty(data.evaluationH0)
        error("memsArray:MissingOptimizationH0","Held-out detection requires independent calibration and evaluation H0.");
    end
    calibration=scanWaterOptimizedProcessor(data.calibrationH0,processor,cfg.comparison.batchSize);
    h0=scanWaterOptimizedProcessor(data.evaluationH0,processor,cfg.comparison.batchSize);
    row.threshold=calculateEmpiricalPercentile(calibration,1-cfg.detection.falseAlarmProbability);
    detected=statistic>row.threshold;
    row.pd=mean(detected); row.pfa=mean(h0>row.threshold); row.jointRate=mean(detected & both);
    [row.pdLower95,row.pdUpper95]=calculateWilsonInterval(sum(detected),numel(detected));
    [row.pfaLower95,row.pfaUpper95]=calculateWilsonInterval(sum(h0>row.threshold),numel(h0));
    [row.jointRateLower95,row.jointRateUpper95]=calculateWilsonInterval(sum(detected & both),numel(both));
    row.numEvaluationH0=numel(h0);
    result.calibrationStatistics=calibration; result.evaluationH0Statistics=h0;
end
result.trials=table(data.truthIndex,trueAz,trueEl,estimatedAz,estimatedEl,angular,azimuth,elevation, ...
    both,angularSuccess,nearAxis,statistic,detected,detected & both, ...
    VariableNames=["directionIndex","trueAzimuth_deg","trueElevation_deg", ...
    "estimatedAzimuth_deg","estimatedElevation_deg","totalAngularError_deg", ...
    "azimuthError_deg","elevationError_deg","bothAxisSuccess","angularSuccess", ...
    "nearAxis","statistic","detected","jointSuccess"]);
rows=cell(numel(data.directions.azimuths_deg),1);
for d=1:numel(rows)
    subset=result.trials(result.trials.directionIndex==d,:);
    rate=mean(subset.bothAxisSuccess);
    [lower,upper]=calculateWilsonInterval(sum(subset.bothAxisSuccess),height(subset));
    rows{d}=table(d,data.directions.azimuths_deg(d),data.directions.elevations_deg(d),height(subset), ...
        mean(subset.totalAngularError_deg),calculateEmpiricalPercentile(subset.totalAngularError_deg,.95), ...
        rate,lower,upper,VariableNames=["directionIndex","trueAzimuth_deg","trueElevation_deg", ...
        "numH1","meanAngularError_deg","angularP95_deg","bothAxisRate", ...
        "bothAxisRateLower95","bothAxisRateUpper95"]);
end
result.directionSummary=vertcat(rows{:}); result.summary=struct2table(row);
end

function value=finitePercentile(values)
values=values(isfinite(values)); value=NaN;
if ~isempty(values), value=calculateEmpiricalPercentile(values,.95); end
end
