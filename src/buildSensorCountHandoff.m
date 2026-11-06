function [summary, marginal] = buildSensorCountHandoff(results)
%BUILDSENSORCOUNTHANDOFF Preserve matched conditions and adjacent-count deltas.
%   Differences are descriptive, unpaired; no confidence bounds on deltas.
arguments
    results (1,1) struct
end
[~,summary] = buildArrayComparisonTables(results);
cfg = results.configuration;
summary.sampleRate_Hz = repmat(cfg.sampling.sampleRate_Hz,height(summary),1);
summary.speedOfSound_mps = repmat(cfg.environment.speedOfSound_mps,height(summary),1);
summary.numSourceDirections = repmat(numel(results.sourceDirections.azimuths_deg),height(summary),1);
summary.confidenceLevel = repmat(cfg.analysis.confidenceLevel,height(summary),1);
summary.localizationMissingRate = summary.allTotalAngularErrorMissingCount ./ summary.numH1;
summary.minimumSpacing_m = summary.minimumSpacingOverWavelength .* summary.wavelength_m;
summary.randomSeedBase = repmat(cfg.random.seed,height(summary),1);
keys = ["configurationId","ringCount","frequency_Hz","inputSNR_dB","detectorType"];
groups = unique(summary(:,keys),"rows","stable");
rows = cell(height(summary),1); index = 0;
for k = 1:height(groups)
    match = true(height(summary),1);
    for key = keys
        match = match & summary.(key)==groups.(key)(k);
    end
    selected = sortrows(summary(match,:),"sensorCount");
    for j = 2:height(selected)
        previous = selected(j-1,:); current = selected(j,:);
        row = current(:,[keys,"sensorCount"]);
        row.previousSensorCount = previous.sensorCount;
        row.additionalSensors = current.sensorCount-previous.sensorCount;
        row.detectionChange_pp = 100*(current.detectionProbability-previous.detectionProbability);
        row.falseAlarmChange_pp = 100*(current.falseAlarmProbability-previous.falseAlarmProbability);
        row.totalAngularMedianReduction_deg = previous.allTotalAngularErrorMedian_deg-current.allTotalAngularErrorMedian_deg;
        row.totalAngularP95Reduction_deg = previous.allTotalAngularErrorP95_deg-current.allTotalAngularErrorP95_deg;
        row.gainChange_dB = current.gainVsReferenceSameBandwidth_dBMedian-previous.gainVsReferenceSameBandwidth_dBMedian;
        row.detectorRuntimeChange_s = current.detectorRuntimePerEvaluation_s-previous.detectorRuntimePerEvaluation_s;
        row.detectionChangePerAddedSensor_pp = row.detectionChange_pp/row.additionalSensors;
        row.totalAngularP95ReductionPerAddedSensor_deg = row.totalAngularP95Reduction_deg/row.additionalSensors;
        index = index+1; rows{index} = row;
    end
end
if index == 0
    marginal = table();
else
    marginal = vertcat(rows{1:index});
end
end
