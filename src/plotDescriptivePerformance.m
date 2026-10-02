function plotDescriptivePerformance(report, outputDirectory)
%PLOTDESCRIPTIVEPERFORMANCE Plot descriptive data without regenerating trials.
arguments
    report (1, 1) struct
    outputDirectory (1, 1) string
end
createOverview(report.conditions, outputDirectory, "detectionProbability", ...
    "Detection probability", "descriptive_detection");
createOverview(report.conditions, outputDirectory, "allP95Error_deg", ...
    "All H1: 95th-percentile error (deg)", "descriptive_localization");
createOverview(report.conditions, outputDirectory, "runtimePerObservation_s", ...
    "Runtime per observation (s)", "descriptive_runtime");
if ~isempty(report.marginalComparisons)
    createOverview(report.marginalComparisons, outputDirectory, "detectionImprovement_pp", ...
        "Detection change (percentage points)", "descriptive_marginal_detection");
    createOverview(report.marginalComparisons, outputDirectory, "allP95ErrorReduction_deg", ...
        "p95 error reduction (deg)", "descriptive_marginal_localization");
end
end

function createOverview(summary, outputDirectory, metric, label, stem)
physical = unique(summary(:, ["arrayShape", "frequency_Hz"]), "rows", "stable");
for k = 1:height(physical)
    selected = summary(summary.arrayShape == physical.arrayShape(k) & ...
        summary.frequency_Hz == physical.frequency_Hz(k), :);
    detectors = unique(selected.detectorType, "stable");
    fig = figure(Visible="off", Color="w", Position=[50, 50, 1050, 280*numel(detectors)]);
    cleanup = onCleanup(@() close(fig));
    layout = tiledlayout(fig, numel(detectors), 1, TileSpacing="compact", Padding="compact");
    for detector = detectors.'
        ax = nexttile(layout);
        hold(ax, "on");
        for count = unique(selected.sensorCount).'
            values = sortrows(selected(selected.detectorType == detector & ...
                selected.sensorCount == count, :), "inputSNR_dB");
            seriesLabel = sprintf("%d sensors", count);
            if ismember("baselineSensorCount", string(values.Properties.VariableNames))
                seriesLabel = sprintf("%d -> %d sensors", values.baselineSensorCount(1), count);
            end
            if metric == "detectionProbability"
                errorbar(ax, values.inputSNR_dB, values.(metric), ...
                    values.(metric)-values.detectionLowerBound, ...
                    values.detectionUpperBound-values.(metric), "-o", ...
                    DisplayName=seriesLabel);
                ylim(ax, [0, 1.05]);
            else
                plot(ax, values.inputSNR_dB, values.(metric), "-o", ...
                    DisplayName=seriesLabel);
            end
        end
        if ismember("baselineSensorCount", string(selected.Properties.VariableNames))
            yline(ax, 0, "k:", HandleVisibility="off");
        end
        xlabel(ax, "Configured input SNR (dB)");
        ylabel(ax, label);
        title(ax, detector, Interpreter="none");
        grid(ax, "on");
        set(ax, Color="w", XColor="k", YColor="k", GridColor=[0.75, 0.75, 0.75]);
        ax.Title.Color = "k";
        ax.XLabel.Color = "k";
        ax.YLabel.Color = "k";
        legend(ax, Location="best", TextColor="k", Color="w", Interpreter="none");
    end
    title(layout, sprintf("Synthetic free field: %s, %.4g Hz", ...
        physical.arrayShape(k), physical.frequency_Hz(k)), Color="k");
    path = fullfile(outputDirectory, sprintf("%s_%s_%gHz.png", ...
        stem, physical.arrayShape(k), physical.frequency_Hz(k)));
    exportgraphics(fig, path, Resolution=160);
    clear cleanup
end
end

