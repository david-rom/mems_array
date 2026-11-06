function block = addWaterLocalizationMetrics(block, cfg, geometry)
%ADDWATERLOCALIZATIONMETRICS Explicit all-H1, joint and detected-only rates.
%   Undefined azimuth at true/estimated poles is counted as failure of the
%   two-axis criterion, never dropped from the all-H1 denominator.
arguments
    block (1,1) struct
    cfg (1,1) struct
    geometry (1,1) struct
end
t = block.trials; h1 = t.hypothesis=="H1";
az = NaN(height(t),1); zenith = az;
for i = find(h1).'
    e = calculateDirectionErrors(t.estimatedAzimuth_deg(i),t.estimatedElevation_deg(i),t.trueAzimuth_deg(i),t.trueElevation_deg(i));
    az(i) = e.azimuthError_deg; zenith(i) = e.verticalError_deg;
end
valid = h1 & isfinite(az) & isfinite(zenith);
success = valid & az<=cfg.analysis.axisTolerance_deg & zenith<=cfg.analysis.axisTolerance_deg;
t.azimuthError_deg = az; t.zenithError_deg = zenith;
t.axisLocalizationDefined = valid; t.withinBothAxisTolerances = success;
row = block.summary;
row.packingCount = geometry.packingCount; row.sensorsPerRing = geometry.sensorsPerRing;
row.strandCount = geometry.strandCount; row.samplesPerTurnPerStrand = geometry.samplesPerTurnPerStrand;
row.turnsPerStrand = geometry.turnsPerStrand; row.pitch_m = geometry.pitch_m;
row.axialLevelSeparation_m = geometry.axialLevelSeparation_m;
row.axisTolerance_deg = cfg.analysis.axisTolerance_deg;
row.axisUndefinedH1Count = sum(h1 & ~valid);
row.withinBothAxisCount = sum(success);
[row.withinBothAxisProbability,row.withinBothAxisLowerBound,row.withinBothAxisUpperBound] = calculateBinomialRate(success(h1),cfg.analysis.confidenceLevel);
joint = success & t.detected;
row.jointDetectionLocalizationCount = sum(joint);
[row.jointDetectionLocalizationProbability,row.jointDetectionLocalizationLowerBound,row.jointDetectionLocalizationUpperBound] = calculateBinomialRate(joint(h1),cfg.analysis.confidenceLevel);
detectedH1 = h1 & t.detected;
row.detectedH1Count = sum(detectedH1);
[row.detectedOnlyWithinBothProbability,row.detectedOnlyWithinBothLowerBound,row.detectedOnlyWithinBothUpperBound] = calculateBinomialRate(success(detectedH1),cfg.analysis.confidenceLevel);
block.summary = row; block.trials = t;
for k = 1:height(block.directionSummary)
    subset = h1 & t.trueAzimuth_deg==block.directionSummary.trueAzimuth_deg(k) & ...
        t.trueElevation_deg==block.directionSummary.trueElevation_deg(k);
    [p,lo,hi] = calculateBinomialRate(success(subset),cfg.analysis.confidenceLevel);
    block.directionSummary.withinBothAxisProbability(k) = p;
    block.directionSummary.withinBothAxisLowerBound(k) = lo;
    block.directionSummary.withinBothAxisUpperBound(k) = hi;
    [p,lo,hi] = calculateBinomialRate(joint(subset),cfg.analysis.confidenceLevel);
    block.directionSummary.jointDetectionLocalizationProbability(k) = p;
    block.directionSummary.jointDetectionLocalizationLowerBound(k) = lo;
    block.directionSummary.jointDetectionLocalizationUpperBound(k) = hi;
end
end
