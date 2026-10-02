function plotDesignStudyResults(results, outputDirectory)
%PLOTDESIGNSTUDYRESULTS Plot saved design tables and diagnostic scans.
arguments
    results (1, 1) struct
    outputDirectory (1, 1) string
end
cfg = results.configuration;
createMetricGrid(results.summary, cfg, "p95AngularError_deg", ...
    "95th-percentile azimuth error (deg)", ...
    fullfile(outputDirectory, "p95_error_vs_sensor_count.png"), [0, 180]);
createMetricGrid(results.summary, cfg, "detectionProbability", ...
    "Detection probability", ...
    fullfile(outputDirectory, "detection_probability_vs_sensor_count.png"), ...
    [0, 1.05]);
createMetricGrid(results.summary, cfg, "catastrophicErrorRate", ...
    "Fraction with error > 30 deg", ...
    fullfile(outputDirectory, "catastrophic_error_vs_sensor_count.png"), ...
    [0, 1.05]);
createMetricGrid(results.summary, cfg, "medianBeamwidth3dB_deg", ...
    "Median 3 dB beamwidth (deg)", ...
    fullfile(outputDirectory, "beamwidth_vs_sensor_count.png"), [0, 360]);
createErrorHeatmaps(results.summary, cfg, outputDirectory);
createMarginalFigure(results.marginalReturns, cfg, outputDirectory);
createRuntimeFigure(results.summary, cfg, outputDirectory);
createDiagnosticMap(results.summary, cfg, outputDirectory);
createParetoFigure(results.summary, cfg, outputDirectory);
createRepresentativeScans(results.representativeScans, outputDirectory);
end

function createMetricGrid(summary, cfg, variableName, yLabelText, ...
    outputPath, yLimits)
colors = shapeColors();
fig = figure(Visible="off", Color="w", Position=[50, 50, 1400, 900]);
layout = tiledlayout(fig, numel(cfg.signal.frequencies_Hz), ...
    numel(cfg.noise.inputSNR_dB), TileSpacing="compact", Padding="compact");
for frequency = cfg.signal.frequencies_Hz
    for snr = cfg.noise.inputSNR_dB
        ax = nexttile(layout);
        hold(ax, "on");
        for shapeIdx = 1:numel(cfg.array.shapes)
            shape = cfg.array.shapes(shapeIdx);
            rows = summary.arrayShape == shape & ...
                summary.frequency_Hz == frequency & ...
                summary.inputSNR_dB == snr;
            plot(ax, summary.sensorCount(rows), summary.(variableName)(rows), ...
                "o-", Color=colors(shapeIdx, :), LineWidth=1.3, ...
                DisplayName=shape);
        end
        title(ax, sprintf("%.4g Hz, %+.0f dB", frequency, snr));
        ylim(ax, yLimits);
        xticks(ax, cfg.array.sensorCounts);
        styleAxes(ax);
    end
end
xLabelHandle = xlabel(layout, "Sensor count");
yLabelHandle = ylabel(layout, yLabelText);
set([xLabelHandle, yLabelHandle], Color="k");
legendHandle = legend(layout.Children(end), Location="best");
styleLegend(legendHandle);
exportgraphics(fig, outputPath, Resolution=180);
close(fig);
end

function createErrorHeatmaps(summary, cfg, outputDirectory)
fig = figure(Visible="off", Color="w", Position=[50, 50, 1200, 420]);
layout = tiledlayout(fig, 1, numel(cfg.array.shapes), ...
    TileSpacing="compact", Padding="compact");
for shapeIdx = 1:numel(cfg.array.shapes)
    shape = cfg.array.shapes(shapeIdx);
    values = zeros(numel(cfg.signal.frequencies_Hz), ...
        numel(cfg.noise.inputSNR_dB));
    for frequencyIdx = 1:numel(cfg.signal.frequencies_Hz)
        for snrIdx = 1:numel(cfg.noise.inputSNR_dB)
            rows = summary.arrayShape == shape & ...
                summary.frequency_Hz == cfg.signal.frequencies_Hz(frequencyIdx) & ...
                summary.inputSNR_dB == cfg.noise.inputSNR_dB(snrIdx);
            values(frequencyIdx, snrIdx) = min( ...
                summary.p95AngularError_deg(rows));
        end
    end
    ax = nexttile(layout);
    imagesc(ax, values, [0, 180]);
    xticks(ax, 1:numel(cfg.noise.inputSNR_dB));
    xticklabels(ax, string(cfg.noise.inputSNR_dB));
    yticks(ax, 1:numel(cfg.signal.frequencies_Hz));
    yticklabels(ax, string(cfg.signal.frequencies_Hz));
    title(ax, shape);
    xlabel(ax, "Input SNR (dB)");
    ylabel(ax, "Frequency (Hz)");
    styleAxes(ax);
end
colorbarHandle = colorbar(layout.Children(1));
colorbarHandle.Color = "k";
titleHandle = title(layout, ...
    "Best observed 95th-percentile error across sensor counts (deg)");
titleHandle.Color = "k";
exportgraphics(fig, fullfile(outputDirectory, "error_heatmaps.png"), ...
    Resolution=180);
close(fig);
end

function createMarginalFigure(marginal, cfg, outputDirectory)
colors = shapeColors();
fig = figure(Visible="off", Color="w", Position=[50, 50, 1400, 900]);
layout = tiledlayout(fig, numel(cfg.signal.frequencies_Hz), ...
    numel(cfg.noise.inputSNR_dB), TileSpacing="compact", Padding="compact");
for frequency = cfg.signal.frequencies_Hz
    for snr = cfg.noise.inputSNR_dB
        ax = nexttile(layout);
        hold(ax, "on");
        for shapeIdx = 1:numel(cfg.array.shapes)
            shape = cfg.array.shapes(shapeIdx);
            rows = marginal.arrayShape == shape & ...
                marginal.frequency_Hz == frequency & ...
                marginal.inputSNR_dB == snr;
            plot(ax, marginal.toSensorCount(rows), ...
                marginal.p95ErrorReduction_deg(rows), "o-", ...
                Color=colors(shapeIdx, :), LineWidth=1.3, DisplayName=shape);
        end
        yline(ax, 0, "k:", HandleVisibility="off");
        title(ax, sprintf("%.4g Hz, %+.0f dB", frequency, snr));
        xticks(ax, cfg.array.sensorCounts(2:end));
        styleAxes(ax);
    end
end
xLabelHandle = xlabel(layout, "New sensor count");
yLabelHandle = ylabel(layout, ...
    "Reduction in 95th-percentile error (deg)");
set([xLabelHandle, yLabelHandle], Color="k");
legendHandle = legend(layout.Children(end), Location="best");
styleLegend(legendHandle);
exportgraphics(fig, fullfile(outputDirectory, ...
    "marginal_improvement_vs_sensor_count.png"), Resolution=180);
close(fig);
end

function createRuntimeFigure(summary, cfg, outputDirectory)
colors = shapeColors();
fig = figure(Visible="off", Color="w");
ax = axes(fig);
hold(ax, "on");
for shapeIdx = 1:numel(cfg.array.shapes)
    shape = cfg.array.shapes(shapeIdx);
    medianRuntime_s = zeros(size(cfg.array.sensorCounts));
    for countIdx = 1:numel(cfg.array.sensorCounts)
        rows = summary.arrayShape == shape & ...
            summary.sensorCount == cfg.array.sensorCounts(countIdx);
        medianRuntime_s(countIdx) = median(summary.runtimePerTrial_s(rows));
    end
    plot(ax, cfg.array.sensorCounts, medianRuntime_s, "o-", ...
        Color=colors(shapeIdx, :), LineWidth=1.5, DisplayName=shape);
end
xticks(ax, cfg.array.sensorCounts);
xlabel(ax, "Sensor count");
ylabel(ax, "Median runtime per trial (s)");
title(ax, "Computational cost across study conditions");
legendHandle = legend(ax, Location="best");
styleLegend(legendHandle);
styleAxes(ax);
exportgraphics(fig, fullfile(outputDirectory, "runtime_vs_sensor_count.png"), ...
    Resolution=180);
close(fig);
end

function createDiagnosticMap(summary, cfg, outputDirectory)
fig = figure(Visible="off", Color="w", Position=[50, 50, 1200, 420]);
layout = tiledlayout(fig, 1, numel(cfg.array.shapes), ...
    TileSpacing="compact", Padding="compact");
for shapeIdx = 1:numel(cfg.array.shapes)
    shape = cfg.array.shapes(shapeIdx);
    codes = zeros(numel(cfg.array.sensorCounts), ...
        numel(cfg.signal.frequencies_Hz));
    for countIdx = 1:numel(cfg.array.sensorCounts)
        for frequencyIdx = 1:numel(cfg.signal.frequencies_Hz)
            row = find(summary.arrayShape == shape & ...
                summary.sensorCount == cfg.array.sensorCounts(countIdx) & ...
                summary.frequency_Hz == cfg.signal.frequencies_Hz(frequencyIdx), 1);
            codes(countIdx, frequencyIdx) = ...
                summary.insufficientApertureFlag(row) + ...
                2 * summary.spatialAliasingFlag(row);
        end
    end
    ax = nexttile(layout);
    imagesc(ax, codes, [0, 3]);
    colormap(ax, [0.85, 0.85, 0.85; 0.25, 0.55, 0.85; ...
        0.9, 0.4, 0.2; 0.55, 0.2, 0.65]);
    xticks(ax, 1:numel(cfg.signal.frequencies_Hz));
    xticklabels(ax, string(cfg.signal.frequencies_Hz));
    yticks(ax, 1:numel(cfg.array.sensorCounts));
    yticklabels(ax, string(cfg.array.sensorCounts));
    title(ax, shape);
    xlabel(ax, "Frequency (Hz)");
    ylabel(ax, "Sensor count");
    styleAxes(ax);
end
titleHandle = title(layout, ...
    "Physical diagnostic map: 0 clear, 1 aperture, 2 aliasing, 3 both");
titleHandle.Color = "k";
exportgraphics(fig, fullfile(outputDirectory, ...
    "spatial_diagnostic_map.png"), Resolution=180);
close(fig);
end

function createParetoFigure(summary, cfg, outputDirectory)
colors = shapeColors();
fig = figure(Visible="off", Color="w");
ax = axes(fig);
hold(ax, "on");
for shapeIdx = 1:numel(cfg.array.shapes)
    shape = cfg.array.shapes(shapeIdx);
    aggregateP95 = zeros(size(cfg.array.sensorCounts));
    aggregateDetection = zeros(size(cfg.array.sensorCounts));
    for countIdx = 1:numel(cfg.array.sensorCounts)
        rows = summary.arrayShape == shape & ...
            summary.sensorCount == cfg.array.sensorCounts(countIdx);
        aggregateP95(countIdx) = median(summary.p95AngularError_deg(rows));
        aggregateDetection(countIdx) = mean(summary.detectionProbability(rows));
    end
    scatter(ax, cfg.array.sensorCounts, aggregateP95, ...
        45 + 100 * aggregateDetection, colors(shapeIdx, :), "filled", ...
        DisplayName=shape);
    plot(ax, cfg.array.sensorCounts, aggregateP95, ...
        Color=colors(shapeIdx, :), HandleVisibility="off");
end
xlabel(ax, "Sensor count (cost proxy)");
ylabel(ax, "Median of condition-level 95th-percentile errors (deg)");
title(ax, "Design tradeoff; marker area increases with detection probability");
legendHandle = legend(ax, Location="best");
styleLegend(legendHandle);
styleAxes(ax);
exportgraphics(fig, fullfile(outputDirectory, "pareto_design_tradeoff.png"), ...
    Resolution=180);
close(fig);
end

function createRepresentativeScans(scans, outputDirectory)
fig = figure(Visible="off", Color="w", Position=[50, 50, 1200, 720]);
layout = tiledlayout(fig, numel(scans), 1, ...
    TileSpacing="compact", Padding="compact");
for scanIdx = 1:numel(scans)
    scan = scans(scanIdx);
    ax = nexttile(layout);
    plot(ax, scan.candidateAzimuths_deg, scan.scanResponse, ...
        LineWidth=1.4, Color=[0.1, 0.35, 0.7]);
    hold(ax, "on");
    xline(ax, scan.trueAzimuth_deg, "g--", "True", LineWidth=1.2);
    xline(ax, scan.estimatedAzimuth_deg, "r:", "Estimated", LineWidth=1.2);
    xlim(ax, [0, 359]);
    ylabel(ax, "Normalized power");
    title(ax, sprintf("%s: %s, %d sensors, %.4g Hz, %+.0f dB", ...
        scan.label, scan.arrayShape, scan.sensorCount, ...
        scan.frequency_Hz, scan.inputSNR_dB));
    styleAxes(ax);
end
xLabelHandle = xlabel(layout, "Candidate azimuth (deg)");
xLabelHandle.Color = "k";
exportgraphics(fig, fullfile(outputDirectory, ...
    "representative_azimuth_scans.png"), Resolution=180);
close(fig);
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

function colors = shapeColors()
colors = [0.00, 0.45, 0.74; 0.85, 0.33, 0.10; 0.47, 0.67, 0.19];
end
