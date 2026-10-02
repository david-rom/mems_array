function plotDetectionStudyResults(results, outputDirectory)
%PLOTDETECTIONSTUDYRESULTS Plot saved detector data without simulation.
arguments
    results (1, 1) struct
    outputDirectory (1, 1) string
end
createPdVsSnrFigure(results, outputDirectory);
createRocFigure(results, outputDirectory);
createPfaFigure(results, outputDirectory);
createLocalizationFigure(results, outputDirectory);
createJointSuccessFigure(results, outputDirectory);
end

function createPdVsSnrFigure(results, outputDirectory)
cfg = results.configuration;
[shape, frequency_Hz] = representativePhysicalCondition(cfg);
fig = figure(Visible="off", Color="w", Position=[50, 50, 1100, 700]);
layout = tiledlayout(fig, numel(cfg.detectors.types), 1, ...
    TileSpacing="compact", Padding="compact");
for detectorType = cfg.detectors.types
    ax = nexttile(layout);
    hold(ax, "on");
    for sensorCount = cfg.array.sensorCounts
        rows = results.summary.detectorType == detectorType & ...
            results.summary.arrayShape == shape & ...
            results.summary.frequency_Hz == frequency_Hz & ...
            results.summary.sensorCount == sensorCount;
        values = sortrows(results.summary(rows, :), "inputSNR_dB");
        errorbar(ax, values.inputSNR_dB, values.detectionProbability, ...
            values.detectionProbability - values.detectionLowerBound, ...
            values.detectionUpperBound - values.detectionProbability, ...
            "-o", DisplayName=sprintf("%d sensors", sensorCount));
    end
    ylim(ax, [0, 1.05]);
    ylabel(ax, "P_d");
    title(ax, detectorType, Interpreter="none");
    styleAxes(ax);
end
xLabelHandle = xlabel(layout, "Input SNR at 1 m reference (dB)");
xLabelHandle.Color = "k";
titleHandle = title(layout, sprintf("Detection probability: %s, %.4g Hz, %.3g s, " + ...
    "%d H1 trials/condition", shape, frequency_Hz, ...
    cfg.signal.observationDuration_s, ...
    cfg.monteCarlo.numH1TrialsPerCondition));
titleHandle.Color = "k";
legendHandle = legend(nexttile(layout, 1), Location="best");
styleLegend(legendHandle);
exportgraphics(fig, fullfile(outputDirectory, "pd_vs_snr.png"), Resolution=180);
close(fig);
end

function createRocFigure(results, outputDirectory)
cfg = results.configuration;
[shape, frequency_Hz] = representativePhysicalCondition(cfg);
sensorCount = cfg.array.sensorCounts(ceil(numel(cfg.array.sensorCounts) / 2));
snrIdx = ceil(numel(cfg.noise.inputSNR_dB) / 2);
inputSNR_dB = cfg.noise.inputSNR_dB(snrIdx);
fig = figure(Visible="off", Color="w");
ax = axes(fig);
hold(ax, "on");
for detectorType = cfg.detectors.types
    rows = results.roc.detectorType == detectorType & ...
        results.roc.arrayShape == shape & ...
        results.roc.sensorCount == sensorCount & ...
        results.roc.frequency_Hz == frequency_Hz & ...
        results.roc.inputSNR_dB == inputSNR_dB;
    values = sortrows(results.roc(rows, :), "falseAlarmProbability");
    plot(ax, values.falseAlarmProbability, values.detectionProbability, ...
        "-o", LineWidth=1.2, DisplayName=detectorType);
end
plot(ax, [0, 1], [0, 1], "k:", HandleVisibility="off");
xlim(ax, [0, 1]);
ylim(ax, [0, 1]);
xlabel(ax, "Observed false-alarm probability");
ylabel(ax, "Observed detection probability");
title(ax, sprintf("Empirical ROC: %s/%d, %.4g Hz, %+.1f dB, %.3g s; " + ...
    "%d H0/%d H1 trials", shape, sensorCount, frequency_Hz, inputSNR_dB, ...
    cfg.signal.observationDuration_s, ...
    cfg.monteCarlo.numEvaluationH0Trials, ...
    cfg.monteCarlo.numH1TrialsPerCondition));
legendHandle = legend(ax, Location="southeast", Interpreter="none");
styleLegend(legendHandle);
styleAxes(ax);
exportgraphics(fig, fullfile(outputDirectory, "roc_curves.png"), Resolution=180);
close(fig);
end

function createPfaFigure(results, outputDirectory)
cfg = results.configuration;
[shape, frequency_Hz] = representativePhysicalCondition(cfg);
sensorCount = cfg.array.sensorCounts(ceil(numel(cfg.array.sensorCounts) / 2));
inputSNR_dB = cfg.noise.inputSNR_dB(ceil(numel(cfg.noise.inputSNR_dB) / 2));
fig = figure(Visible="off", Color="w");
ax = axes(fig);
hold(ax, "on");
for detectorType = cfg.detectors.types
    rows = results.roc.detectorType == detectorType & ...
        results.roc.arrayShape == shape & ...
        results.roc.sensorCount == sensorCount & ...
        results.roc.frequency_Hz == frequency_Hz & ...
        results.roc.inputSNR_dB == inputSNR_dB;
    values = sortrows(results.roc(rows, :), "nominalFalseAlarmProbability");
    plot(ax, values.nominalFalseAlarmProbability, ...
        values.falseAlarmProbability, "-o", DisplayName=detectorType);
end
plot(ax, [0, 1], [0, 1], "k--", DisplayName="Ideal calibration");
xlim(ax, [0, max(cfg.analysis.rocFalseAlarmProbabilities)]);
ylim(ax, [0, max(cfg.analysis.rocFalseAlarmProbabilities)]);
xlabel(ax, "Nominal calibration P_{FA}");
ylabel(ax, "Independent observed P_{FA}");
title(ax, sprintf("False-alarm calibration: %s/%d, %.4g Hz, %.3g s; " + ...
    "%d calibration/%d evaluation H0 trials", shape, sensorCount, ...
    frequency_Hz, cfg.signal.observationDuration_s, ...
    cfg.monteCarlo.numCalibrationH0Trials, ...
    cfg.monteCarlo.numEvaluationH0Trials));
legendHandle = legend(ax, Location="best", Interpreter="none");
styleLegend(legendHandle);
styleAxes(ax);
exportgraphics(fig, fullfile(outputDirectory, ...
    "false_alarm_calibration.png"), Resolution=180);
close(fig);
end

function createLocalizationFigure(results, outputDirectory)
createLocalizationMetricFigure(results, outputDirectory, ...
    "fractionDetectedWithinTolerance", ...
    "Conditional localization success", ...
    "conditional_localization_success.png");
end

function createJointSuccessFigure(results, outputDirectory)
createLocalizationMetricFigure(results, outputDirectory, ...
    "jointDetectionLocalizationProbability", ...
    "Joint success probability", ...
    "joint_detection_localization_success.png");
end

function createLocalizationMetricFigure(results, outputDirectory, ...
    variableName, yLabelText, fileName)
cfg = results.configuration;
[shape, frequency_Hz] = representativePhysicalCondition(cfg);
fig = figure(Visible="off", Color="w", Position=[50, 50, 1100, 700]);
layout = tiledlayout(fig, numel(cfg.detectors.types), 1, ...
    TileSpacing="compact", Padding="compact");
for detectorType = cfg.detectors.types
    ax = nexttile(layout);
    hold(ax, "on");
    for sensorCount = cfg.array.sensorCounts
        rows = results.summary.detectorType == detectorType & ...
            results.summary.arrayShape == shape & ...
            results.summary.frequency_Hz == frequency_Hz & ...
            results.summary.sensorCount == sensorCount;
        values = sortrows(results.summary(rows, :), "inputSNR_dB");
        plot(ax, values.inputSNR_dB, values.(variableName), ...
            "-o", DisplayName=sprintf("%d sensors", sensorCount));
    end
    ylim(ax, [0, 1.05]);
    title(ax, detectorType, Interpreter="none");
    styleAxes(ax);
end
xLabelHandle = xlabel(layout, "Input SNR at 1 m reference (dB)");
xLabelHandle.Color = "k";
yLabelHandle = ylabel(layout, yLabelText);
yLabelHandle.Color = "k";
titleHandle = title(layout, sprintf("%s, %s, %.4g Hz, %.3g s, %d H1 trials; " + ...
    "tolerance %.1f deg", yLabelText, shape, frequency_Hz, ...
    cfg.signal.observationDuration_s, ...
    cfg.monteCarlo.numH1TrialsPerCondition, ...
    cfg.analysis.localizationTolerance_deg));
titleHandle.Color = "k";
legendHandle = legend(nexttile(layout, 1), Location="best");
styleLegend(legendHandle);
exportgraphics(fig, fullfile(outputDirectory, fileName), Resolution=180);
close(fig);
end

function [shape, frequency_Hz] = representativePhysicalCondition(cfg)
shape = cfg.array.shapes(1);
frequency_Hz = cfg.signal.frequencies_Hz(1);
end

function styleAxes(ax)
grid(ax, "on");
set(ax, Color="w", XColor="k", YColor="k", ...
    GridColor=[0.75, 0.75, 0.75], FontSize=9);
ax.Title.Color = "k";
ax.XLabel.Color = "k";
ax.YLabel.Color = "k";
end

function styleLegend(legendHandle)
set(legendHandle, Color="w", TextColor="k", ...
    EdgeColor=[0.3, 0.3, 0.3]);
end
