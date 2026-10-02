function report = summarizeDescriptivePerformance(trials, confidenceLevel, timing)
%SUMMARIZEDESCRIPTIVEPERFORMANCE Condition-preserving simulation summaries.
%   TRIALS has detectorType, arrayShape, sensorCount, frequency_Hz,
%   inputSNR_dB, hypothesis, detected, localizationError_deg,
%   trueAzimuth_deg and randomSeed. Optional actualSNR_dB is received SNR,
%   not beamformer gain. No acceptance targets are used. Undefined ratios
%   and unavailable estimates are NaN. Comparisons are descriptive, unpaired.
arguments
    trials table
    confidenceLevel (1, 1) double {mustBeGreaterThan(confidenceLevel, 0), mustBeLessThan(confidenceLevel, 1)} = 0.95
    timing table = table()
end
keys = ["detectorType", "arrayShape", "sensorCount", "frequency_Hz", "inputSNR_dB"];
required = [keys, "hypothesis", "detected", "localizationError_deg", ...
    "trueAzimuth_deg", "randomSeed"];
if ~all(ismember(required, string(trials.Properties.VariableNames)))
    error("memsArray:MissingReportingColumns", "Missing descriptive trial columns.");
end
conditions = unique(trials(:, keys), "rows", "stable");
summary = summarizeGroups(trials, conditions, keys, confidenceLevel);
summary.runtimePerObservation_s = NaN(height(summary), 1);
summary.conditionRuntime_s = NaN(height(summary), 1);
summary.nominalFalseAlarmProbability = NaN(height(summary), 1);
for k = 1:height(summary)
    if ~isempty(timing)
        selected = timing(matchesGroup(timing, summary(k, :), keys), :);
        if height(selected) ~= 1
            error("memsArray:AmbiguousReportingTiming", "Expected one timing row per condition.");
        end
        summary.runtimePerObservation_s(k) = selected.runtimePerObservation_s;
        summary.conditionRuntime_s(k) = selected.conditionRuntime_s;
        if ismember("nominalFalseAlarmProbability", string(selected.Properties.VariableNames))
            summary.nominalFalseAlarmProbability(k) = selected.nominalFalseAlarmProbability;
        end
    end
end
h1 = trials(trials.hypothesis == "H1", :);
directionKeys = [keys, "trueAzimuth_deg"];
directions = unique(h1(:, directionKeys), "rows", "stable");
report.byDirection = summarizeGroups(h1, directions, directionKeys, confidenceLevel);
report.conditions = summary;
report.baselineComparisons = compareCounts(summary, keys, false);
report.marginalComparisons = compareCounts(summary, keys, true);
report.extrema = findExtrema(trials, summary, keys);
% Every SNR response point is retained, without a target-based minimum SNR.
report.snrResponse = sortrows(summary, keys);
report.baselineDefinition = "smallest available sensor count within the same detector, geometry, frequency and input SNR";
report.comparisonMethod = "differences of observed summaries; unpaired seeds; no confidence interval for differences";
end

function summary = summarizeGroups(trials, groups, keys, confidenceLevel)
rows = cell(height(groups), 1);
for k = 1:height(groups)
    selected = trials(matchesGroup(trials, groups(k, :), keys), :);
    h0 = selected(selected.hypothesis == "H0", :);
    h1 = selected(selected.hypothesis == "H1", :);
    row = groups(k, :);
    row.numH0 = height(h0);
    row.numH1 = height(h1);
    [row.falseAlarmProbability, row.falseAlarmLowerBound, row.falseAlarmUpperBound] = calculateBinomialRate(h0.detected, confidenceLevel);
    [row.detectionProbability, row.detectionLowerBound, row.detectionUpperBound] = calculateBinomialRate(h1.detected, confidenceLevel);
    for scope = ["all", "detected"]
        eligible = isfinite(h1.localizationError_deg);
        if scope == "detected"
            eligible = eligible & h1.detected;
        end
        values = h1.localizationError_deg(eligible);
        distribution = summarizeErrorDistribution(values);
        row.(scope + "LocalizationCount") = distribution.numValid;
        row.(scope + "LocalizationMissingCount") = sum(~isfinite(h1.localizationError_deg) & (scope == "all" | h1.detected));
        row.(scope + "MinError_deg") = distribution.minimum;
        row.(scope + "MedianError_deg") = distribution.median;
        row.(scope + "P95Error_deg") = distribution.p95;
        row.(scope + "MaxError_deg") = distribution.maximum;
    end
    row.minThreshold_Pa2 = NaN;
    row.maxThreshold_Pa2 = NaN;
    if ismember("threshold_Pa2", string(selected.Properties.VariableNames))
        row.minThreshold_Pa2 = min(selected.threshold_Pa2);
        row.maxThreshold_Pa2 = max(selected.threshold_Pa2);
    end
    row.medianReceivedSNR_dB = NaN;
    if ismember("actualSNR_dB", string(h1.Properties.VariableNames))
        row.medianReceivedSNR_dB = scalarStatistic(h1.actualSNR_dB(isfinite(h1.actualSNR_dB)), "median");
    end
    rows{k} = row;
end
if isempty(rows)
    summary = groups;
else
    summary = vertcat(rows{:});
end
end

function comparison = compareCounts(summary, keys, adjacent)
rows = cell(height(summary), 1);
for k = 1:height(summary)
    current = summary(k, :);
    matchedKeys = keys(keys ~= "sensorCount");
    group = sortrows(summary(matchesGroup(summary, current, matchedKeys), :), "sensorCount");
    baseline = group(1, :);
    if adjacent
        previous = group(group.sensorCount < current.sensorCount, :);
        if isempty(previous)
            continue
        end
        baseline = previous(end, :);
    end
    row = current(:, keys);
    row.baselineSensorCount = baseline.sensorCount;
    row.additionalSensors = current.sensorCount - baseline.sensorCount;
    row.detectionDifference = current.detectionProbability - baseline.detectionProbability;
    row.detectionImprovement_pp = 100 * row.detectionDifference;
    row.detectionRelativeImprovement_pct = relativeChange(row.detectionDifference, baseline.detectionProbability);
    row.falseAlarmDifference_pp = 100 * (current.falseAlarmProbability - baseline.falseAlarmProbability);
    for scope = ["all", "detected"]
        for stat = ["Median", "P95"]
            name = scope + stat + "Error_deg";
            reduction = baseline.(name) - current.(name);
            row.(scope + stat + "ErrorReduction_deg") = reduction;
            row.(scope + stat + "ErrorReduction_pct") = relativeChange(reduction, baseline.(name));
        end
    end
    row.receivedSNRDifference_dB = current.medianReceivedSNR_dB - baseline.medianReceivedSNR_dB;
    row.runtimeIncrease_s = current.runtimePerObservation_s - baseline.runtimePerObservation_s;
    row.runtimeRelativeIncrease_pct = relativeChange(row.runtimeIncrease_s, baseline.runtimePerObservation_s);
    row.detectionImprovementPerAddedSensor_pp = NaN;
    row.allP95ReductionPerAddedSensor_deg = NaN;
    if row.additionalSensors > 0
        row.detectionImprovementPerAddedSensor_pp = row.detectionImprovement_pp / row.additionalSensors;
        row.allP95ReductionPerAddedSensor_deg = row.allP95ErrorReduction_deg / row.additionalSensors;
    end
    rows{k} = row;
end
rows = rows(~cellfun(@isempty, rows));
if isempty(rows)
    comparison = table();
else
    comparison = vertcat(rows{:});
end
end

function extrema = findExtrema(trials, summary, keys)
rows = {};
for metric = ["detectionProbability", "falseAlarmProbability", ...
        "allMedianError_deg", "allP95Error_deg", "detectedMedianError_deg", "detectedP95Error_deg"]
    values = summary.(metric);
    for extreme = ["min", "max"]
        target = scalarStatistic(values(isfinite(values)), extreme);
        selected = summary(values == target, keys);
        selected.metric = repmat(metric, height(selected), 1);
        selected.scope = repmat("condition summary", height(selected), 1);
        selected.extreme = repmat(extreme, height(selected), 1);
        selected.value = repmat(target, height(selected), 1);
        selected.trueAzimuth_deg = NaN(height(selected), 1);
        selected.randomSeed = NaN(height(selected), 1);
        selected.trialIndex = NaN(height(selected), 1);
        rows{end + 1} = selected; %#ok<AGROW>
    end
end
groups = unique(trials(:, keys), "rows", "stable");
for k = 1:height(groups)
    h1 = trials(matchesGroup(trials, groups(k, :), keys) & trials.hypothesis == "H1", :);
    for scope = ["all", "detected"]
        selected = h1(isfinite(h1.localizationError_deg) & (scope == "all" | h1.detected), :);
        for extreme = ["min", "max"]
            target = scalarStatistic(selected.localizationError_deg, extreme);
            tied = selected(selected.localizationError_deg == target, :);
            row = tied(:, keys);
            row.metric = repmat("localizationError_deg", height(row), 1);
            row.scope = repmat(scope + " H1 trials within condition", height(row), 1);
            row.extreme = repmat(extreme, height(row), 1);
            row.value = tied.localizationError_deg;
            row.trueAzimuth_deg = tied.trueAzimuth_deg;
            row.randomSeed = tied.randomSeed;
            row.trialIndex = NaN(height(row), 1);
            if ismember("trialIndex", string(tied.Properties.VariableNames))
                row.trialIndex = tied.trialIndex;
            end
            rows{end + 1} = row; %#ok<AGROW>
        end
    end
end
extrema = vertcat(rows{:});
end

function mask = matchesGroup(data, group, keys)
mask = true(height(data), 1);
for key = keys
    mask = mask & data.(key) == group.(key);
end
end

function value = scalarStatistic(values, stat)
value = NaN;
if isempty(values)
    return
end
switch stat
    case "min", value = min(values);
    case "median", value = median(values);
    case "max", value = max(values);
    case "p95", value = calculateEmpiricalPercentile(values, 0.95);
end
end

function value = relativeChange(difference, baseline)
value = NaN;
if isfinite(difference) && isfinite(baseline) && baseline > 0
    value = 100 * difference / baseline;
end
end
