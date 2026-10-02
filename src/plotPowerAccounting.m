function plotPowerAccounting(results, outputDirectory)
%PLOTPOWERACCOUNTING Fixed-condition simulated SNR and matched gain in dB.
%   Error bars are normal confidence intervals of the mean over noise draws,
%   stratified by fixed direction allocation, not trial-range bands.
arguments
    results (1, 1) struct
    outputDirectory (1, 1) string
end
summary = results.powerAccounting.summary;
summary = summary(summary.variationScope == "fixed-direction-mixture", :);
conditions = unique(summary(:, ["arrayShape", "frequency_Hz"]), "rows", "stable");
for c = 1:height(conditions)
    local = summary(summary.arrayShape == conditions.arrayShape(c) & ...
        summary.frequency_Hz == conditions.frequency_Hz(c), :);
    for xName = ["inputSNR_dB", "sensorCount"]
        if xName == "inputSNR_dB"
            seriesName = "sensorCount"; xLabel = "Configured SNR at 1 m (dB)"; suffix = "input_snr";
            panelValues = NaN;
        else
            seriesName = "inputSNR_dB"; xLabel = "Microphone count"; suffix = "microphone_count";
            panelValues = unique(local.inputSNR_dB, "stable");
        end
        for plotKind = ["output_snr", "snr_gain"]
            fig = figure(Visible="off", Color="white", Position=[100,100,1200,750]);
            cleanup = onCleanup(@() close(fig));
            numColumns = ceil(sqrt(numel(panelValues)));
            layout = tiledlayout(fig, ceil(numel(panelValues)/numColumns), numColumns, ...
                TileSpacing="compact", Padding="compact");
            for panelIndex = 1:numel(panelValues)
                ax = nexttile(layout);
                set(ax, Color="white", XColor="black", YColor="black", ...
                    GridColor=[0.5,0.5,0.5], GridAlpha=0.2, FontSize=10, ColorOrder=lines(6));
                hold(ax, "on"); grid(ax, "on");
                dataPanel = local;
                if ~isnan(panelValues(panelIndex))
                    dataPanel = local(local.inputSNR_dB == panelValues(panelIndex), :);
                end
                seriesValues = unique(dataPanel.(seriesName), "stable");
                for seriesValue = seriesValues.'
                    if plotKind == "output_snr"
                        methods = ["beamformed-target", "unsteered-target", "target-channel"];
                        metrics = repmat("snr_dB", 1, 3); styles = ["-o", "--s", ":d"];
                    else
                        methods = ["beamformed-target", "beamformed-target"];
                        metrics = ["gainVsReferenceSameBandwidth_dB", "gainVsUnsteeredTarget_dB"];
                        styles = ["-o", "--s"];
                    end
                    for m = 1:numel(methods)
                        rows = dataPanel.method == methods(m) & dataPanel.metric == metrics(m) & ...
                            dataPanel.(seriesName) == seriesValue;
                        if methods(m) == "target-channel"
                            rows = rows & dataPanel.channelIndex == dataPanel.referenceMicrophone;
                        end
                        data = sortrows(dataPanel(rows, :), xName);
                        if isempty(data), continue; end
                        if plotKind == "output_snr"
                            label = methods(m);
                            if methods(m) == "target-channel", label = "reference mic (target)"; end
                        elseif m == 1
                            label = "beam vs reference mic (target)";
                        else
                            label = "beam vs unsteered target";
                        end
                        if seriesName == "sensorCount"
                            label = compose("N=%g, %s", seriesValue, label);
                        end
                        errorbar(ax, data.(xName), data.finiteMean, ...
                            data.finiteMean-data.meanCiLower, data.meanCiUpper-data.finiteMean, ...
                            styles(m), DisplayName=label, LineWidth=1.2, MarkerSize=4);
                    end
                end
                xlabel(ax, xLabel, Color="black");
                if plotKind == "output_snr"
                    ylabel(ax, "Target-frequency output SNR (dB)", Color="black");
                else
                    ylabel(ax, "Matched SNR gain (dB)", Color="black");
                end
                if xName == "sensorCount"
                    ax.XTick = unique(dataPanel.sensorCount);
                    title(ax, compose("Input SNR: %g dB", panelValues(panelIndex)), Color="black");
                end
                if panelIndex == 1
                    key = legend(ax, Interpreter="none", Color="white", TextColor="black", EdgeColor=[0.7,0.7,0.7]);
                    key.Layout.Tile = "east";
                end
            end
            title(layout, compose("Simulated %s, %.3g Hz; practical steering; mean and %g%% noise-trial CI", ...
                conditions.arrayShape(c), conditions.frequency_Hz(c), 100*results.configuration.analysis.confidenceLevel), ...
                Color="black", FontSize=12);
            stem = "power_" + plotKind + "_vs_" + suffix;
            if height(conditions) > 1
                stem = stem + "_" + conditions.arrayShape(c) + compose("_%gHz", conditions.frequency_Hz(c));
            end
            exportgraphics(fig, fullfile(outputDirectory, stem + ".png"), Resolution=160);
            exportgraphics(fig, fullfile(outputDirectory, stem + ".pdf"), ContentType="vector");
            clear cleanup
        end
    end
end
end
