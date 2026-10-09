function summary = summarizeArrayComparisonBlock(block, confidenceLevel, nominalPfa)
%SUMMARIZEARRAYCOMPARISONBLOCK Direction and fixed-mixture descriptive rows.
%   H0 rate/count are shared block estimates, not independent per direction.
%   Median/p95 are finite-trial distributions, not confidence intervals.
arguments
    block (1,1) struct
    confidenceLevel (1,1) double {mustBeGreaterThan(confidenceLevel,0), mustBeLessThan(confidenceLevel,1)}
    nominalPfa (1,1) double {mustBeGreaterThan(nominalPfa,0), mustBeLessThan(nominalPfa,1)}
end
detectors = unique(block.trials.detectorType,"stable");
sourceDirections = unique(block.trials(block.trials.hypothesis=="H1",["trueAzimuth_deg","trueElevation_deg"]),"rows","stable");
rows = cell(numel(detectors)*(height(sourceDirections)+1),1); k=0;
for detector = detectors.'
    trials = block.trials(block.trials.detectorType==detector,:);
    h0 = trials(trials.hypothesis=="H0",:);
    allH1 = trials(trials.hypothesis=="H1",:);
    for directionIdx = 0:height(sourceDirections)
        row = block.identity;
        row.detectorType = detector;
        row.scope = "fixed-direction-mixture";
        row.trueAzimuth_deg = NaN; row.trueElevation_deg = NaN;
        h1 = allH1;
        if directionIdx>0
            row.scope = "noise-trials-at-fixed-direction";
            row.trueAzimuth_deg = sourceDirections.trueAzimuth_deg(directionIdx);
            row.trueElevation_deg = sourceDirections.trueElevation_deg(directionIdx);
            h1 = allH1(allH1.trueAzimuth_deg==row.trueAzimuth_deg & allH1.trueElevation_deg==row.trueElevation_deg,:);
        end
        row.trueZenith_deg = 90-row.trueElevation_deg;
        row.numH0 = height(h0); row.numH1 = height(h1);
        row.detectionCount = sum(h1.detected);
        row.falseAlarmCount = sum(h0.detected);
        row.nominalFalseAlarmProbability = nominalPfa;
        row.expectedH0FalseAlarms = height(h0)*nominalPfa;
        [row.falseAlarmProbability,row.falseAlarmLowerBound,row.falseAlarmUpperBound] = calculateBinomialRate(h0.detected,confidenceLevel);
        [row.detectionProbability,row.detectionLowerBound,row.detectionUpperBound] = calculateBinomialRate(h1.detected,confidenceLevel);
        threshold = block.thresholds(block.thresholds.detectorType==detector,:);
        row.threshold_Pa2 = threshold.threshold_Pa2;
        for scope = ["all","detected"]
            eligible = true(height(h1),1);
            if scope=="detected", eligible = h1.detected; end
            for metric = ["azimuthError_deg","verticalError_deg","totalAngularError_deg","mirrorEquivalentError_deg"]
                values = h1.(metric)(eligible);
                prefix = scope+upper(extractBefore(metric,2))+erase(extractAfter(metric,1),"_deg");
                row.(prefix+"Count") = sum(isfinite(values));
                row.(prefix+"MissingCount") = sum(~isfinite(values));
                [row.(prefix+"Median_deg"),row.(prefix+"P95_deg")] = finiteDistribution(values);
            end
        end
        for metric = ["outputSNR_dB","gainVsReferenceSameBandwidth_dB","gainVsUnsteeredTarget_dB"]
            values = h1.(metric);
            row.(metric+"FiniteCount") = sum(isfinite(values));
            row.(metric+"NonfiniteCount") = sum(~isfinite(values));
            [row.(metric+"Median"),row.(metric+"P95")] = finiteDistribution(values);
        end
        row.planarElevationSignAmbiguous = block.geometry.planarElevationSignAmbiguous;
        row.radialDiameter_m = block.geometry.metrics.radialDiameter_m;
        row.axialHeight_m = block.geometry.metrics.axialHeight_m;
        row.aperture_m = block.geometry.metrics.maximumPairwiseSeparation_m;
        row.wavelength_m = block.wavelength_m;
        row.minimumSpacingOverWavelength = block.minimumSpacing_m/block.wavelength_m;
        row.maximumSpacingOverWavelength = row.aperture_m/block.wavelength_m;
        row.blockRuntime_s = block.runtime_s;
        row.detectorRuntimePerEvaluation_s = mean(trials.detectorRuntime_s);
        row.sharedLocalizationRuntime_s = block.localisationRuntime_s;
        row.observationDuration_s = block.observationDuration_s;
        k=k+1; rows{k}=row;
    end
end
summary = vertcat(rows{:});
end

function [middle,p95] = finiteDistribution(values)
values = values(isfinite(values));
middle = NaN; p95 = NaN;
if ~isempty(values)
    middle = median(values); p95 = calculateEmpiricalPercentile(values,0.95);
end
end
