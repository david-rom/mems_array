function summary = summarizePowerAccounting(trials, confidenceLevel)
%SUMMARIZEPOWERACCOUNTING Noise-trial variability with fixed design conditions.
%   Direction rows hold direction fixed; pooled rows use the actual fixed
%   direction mixture, with a stratified normal CI for its mean. Medians and
%   p95 describe finite trial values, not confidence bounds. Nonfinite counts
%   are explicit and disable mean CIs. Extrema retain observation/seed keys.
arguments
    trials table
    confidenceLevel (1, 1) double {mustBeGreaterThan(confidenceLevel, 0), mustBeLessThan(confidenceLevel, 1)} = 0.95
end
keys = ["arrayShape", "sensorCount", "frequency_Hz", "inputSNR_dB", "method", "channelIndex", "referenceMicrophone"];
groups = unique(trials(:, keys), "rows", "stable");
metrics = ["signalPower_Pa2", "noisePower_Pa2", "mixturePower_Pa2", ...
    "crossTerm_Pa2", "reconciliationResidual_Pa2", "snr_dB", ...
    "gainVsReferenceSameBandwidth_dB", "gainVsUnsteeredTarget_dB"];
rows = cell(height(groups) * (numel(unique(trials.trueAzimuth_deg))+1) * numel(metrics), 1);
rowIndex = 0;
for g = 1:height(groups)
    mask = true(height(trials), 1);
    for key = keys
        mask = mask & trials.(key) == groups.(key)(g);
    end
    groupTrials = trials(mask, :);
    directions = unique(groupTrials.trueAzimuth_deg, "stable");
    for direction = [NaN; directions].'
        if isnan(direction)
            selected = groupTrials;
            scope = "fixed-direction-mixture";
        else
            selected = groupTrials(groupTrials.trueAzimuth_deg == direction, :);
            scope = "noise-trials-at-fixed-direction";
        end
        for metric = metrics
            if metric == "gainVsUnsteeredTarget_dB" && groups.method(g) == "received-channel"
                continue % Different bandwidths: this comparison is not defined.
            end
            values = selected.(metric);
            valid = isfinite(values);
            numFinite = sum(valid);
            numUndefined = sum(isnan(values));
            numPositiveInfinity = sum(values == Inf);
            numNegativeInfinity = sum(values == -Inf);
            finiteMean = NaN; finiteMedian = NaN; finiteP95 = NaN; finiteStd = NaN;
            meanCiLower = NaN; meanCiUpper = NaN; standardError = NaN;
            if numFinite > 0
                finiteMean = mean(values(valid));
                finiteMedian = median(values(valid));
                finiteP95 = calculateEmpiricalPercentile(values(valid), 0.95);
                if numFinite > 1, finiteStd = std(values(valid)); end
                if all(valid)
                    % Condition on fixed direction allocation; no new random draws.
                    varianceOfMean = 0;
                    strata = unique(selected.trueAzimuth_deg);
                    for azimuth = strata.'
                        stratum = values(selected.trueAzimuth_deg == azimuth);
                        if numel(stratum) < 2
                            varianceOfMean = NaN;
                            break
                        end
                        weight = numel(stratum) / numel(values);
                        varianceOfMean = varianceOfMean + weight^2 * var(stratum) / numel(stratum);
                    end
                    standardError = sqrt(varianceOfMean);
                    z = sqrt(2) * erfinv(confidenceLevel);
                    meanCiLower = finiteMean - z * standardError;
                    meanCiUpper = finiteMean + z * standardError;
                end
            end
            usable = find(~isnan(values));
            minimum = NaN; maximum = NaN; minimumTies = 0; maximumTies = 0;
            minContext = NaN(1, 4); maxContext = NaN(1, 4);
            if ~isempty(usable)
                [minimum, lo] = min(values(usable));
                [maximum, hi] = max(values(usable));
                minimumTies = sum(values == minimum);
                maximumTies = sum(values == maximum);
                minRow = selected(usable(lo), :); maxRow = selected(usable(hi), :);
                minContext = [minRow.observationIndex, minRow.trialIndex, minRow.randomSeed, minRow.trueAzimuth_deg];
                maxContext = [maxRow.observationIndex, maxRow.trialIndex, maxRow.randomSeed, maxRow.trueAzimuth_deg];
            end
            units = "Pa^2";
            if endsWith(metric, "_dB"), units = "dB"; end
            directionContext = table(direction, scope, metric, units, height(selected), numFinite, ...
                numUndefined, numPositiveInfinity, numNegativeInfinity, finiteMean, finiteMedian, ...
                finiteP95, finiteStd, standardError, meanCiLower, meanCiUpper, confidenceLevel, ...
                minimum, maximum, minimumTies, maximumTies, ...
                VariableNames=["trueAzimuth_deg", "variationScope", "metric", "units", ...
                "numTrials", "numFinite", "numUndefined", "numPositiveInfinity", "numNegativeInfinity", ...
                "finiteMean", "finiteMedian", "finiteP95", "finiteStd", "standardError", ...
                "meanCiLower", "meanCiUpper", "confidenceLevel", "minimum", "maximum", "minimumTies", "maximumTies"]);
            extremeContext = array2table([minContext, maxContext], VariableNames= ...
                ["minimumObservationIndex", "minimumTrialIndex", "minimumRandomSeed", "minimumTrueAzimuth_deg", ...
                "maximumObservationIndex", "maximumTrialIndex", "maximumRandomSeed", "maximumTrueAzimuth_deg"]);
            rowIndex = rowIndex + 1;
            rows{rowIndex} = [groups(g, :), directionContext, extremeContext];
        end
    end
end
summary = vertcat(rows{1:rowIndex});
end
