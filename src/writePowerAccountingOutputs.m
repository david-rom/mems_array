function writePowerAccountingOutputs(results, outputDirectory)
%WRITEPOWERACCOUNTINGOUTPUTS Export additive component-power tables and figures.
arguments
    results (1, 1) struct
    outputDirectory (1, 1) string
end
if ~isfolder(outputDirectory), mkdir(outputDirectory); end
power = results.powerAccounting;
writetable(power.trials, fullfile(outputDirectory, "power_accounting_trials.csv"));
writetable(power.summary, fullfile(outputDirectory, "power_accounting_summary.csv"));
comparisons = power.summary(startsWith(power.summary.metric, "gainVs") & ...
    ismember(power.summary.method, ["beamformed-target", "unsteered-target"]), :);
writetable(comparisons, fullfile(outputDirectory, "power_accounting_baseline_comparisons.csv"));
% Export observation-selected weights, including channel order/geometry.
rows = cell(numel(power.selectedProcessing), 1);
for k = 1:numel(rows)
    selected = power.selectedProcessing{k};
    context = selected.context;
    positions = selected.sensorPositions_m;
    channelIndex = (1:context.sensorCount).';
    weightReal = real(selected.selection.weights);
    weightImag = imag(selected.selection.weights);
    selectedAzimuth_deg = repmat(selected.selectedAzimuth_deg, context.sensorCount, 1);
    rows{k} = [repmat(context, context.sensorCount, 1), ...
        table(channelIndex, positions(:,1), positions(:,2), positions(:,3), ...
        weightReal, weightImag, selectedAzimuth_deg, VariableNames= ...
        ["channelIndex", "x_m", "y_m", "z_m", "weightReal", "weightImag", "selectedAzimuth_deg"])];
end
writetable(vertcat(rows{:}), fullfile(outputDirectory, "power_accounting_selected_weights.csv"));
timing = table((1:numel(rows)).', power.observationRuntime_s, ...
    VariableNames=["observationIndex", "incrementalAccountingRuntime_s"]);
writetable(timing, fullfile(outputDirectory, "power_accounting_runtime.csv"));
plotPowerAccounting(results, outputDirectory);
file = fopen(fullfile(outputDirectory, "power_accounting_report.md"), "w");
if file < 0, error("memsArray:PowerReportWriteFailed", "Cannot write power report."); end
cleanup = onCleanup(@() fclose(file));
fprintf(file, "# Simulated signal and noise power accounting\n\n");
fprintf(file, "New component-power outputs, version %s. Historical descriptive_detection outputs are separate.\n\n", power.version);
if isfield(results.metadata,"processingModel")
    fprintf(file,"Processing restriction: %s. Vertical coordinates do not establish elevation-localization performance.\n\n",results.metadata.processingModel);
end
fprintf(file, "Reference microphone: channel %d in saved geometry order. Same-bandwidth gains compare received with received, or target with target. Beam vs unsteered uses the arithmetic mean of per-channel target powers. No oracle is included.\n\n", results.configuration.powerAccounting.referenceMicrophone);
fprintf(file, "All H1 observations are included, independent of detection decisions. There are %d independent H1 observations; channel/method rows are repeated measurements of those observations.\n\n", numel(rows));
fprintf(file, "Powers are pressure mean-square in Pa^2, not watts. Received power includes DC. Target projection removes each channel mean and uses a rectangular 2/M peak-phasor projection at the known configured frequency; abs(A)^2/2 is projected tone-equivalent power. No overlap, smoothing or separate favorable component steering.\n\n");
fprintf(file, "Time-domain cross term is 2 mean(s n); target cross term is Re(A_s conj(A_n)). Mixture power is measured independently. Residual records rounding error in mixture = signal + noise + cross term.\n\n");
fprintf(file, "Finite-value means, medians, p95 and standard deviations accompany explicit undefined and infinite counts. Mean confidence intervals are approximate normal intervals over independent noise draws, stratified by the actual fixed direction allocation (%g confidence). They are undefined for nonfinite samples or strata with fewer than two trials. Pooled trial spread also includes direction variation; separate fixed-direction rows isolate noise variation. Frequencies and geometries are never pooled.\n\n", results.configuration.analysis.confidenceLevel);
fprintf(file, "Extrema identify observation, trial, seed and true direction alongside every condition key; ties report counts and the first occurrence. Gain uncertainty is computed from paired per-observation dB differences. Zero/positive SNR is -Inf, positive/zero is +Inf, zero/zero and infinity-minus-infinity gains are NaN. No percentages of dB values are used.\n\n");
fprintf(file, "Configured SNR uses source RMS at 1 m and configured Gaussian noise RMS. Received SNR uses actual propagated samples and finite-record noise. Target-frequency filtering changes noise bandwidth; compare beamforming with target-frequency baselines to isolate array effects. Off-bin/short records can make tone-equivalent power differ from reconstructed-record mean square.\n\n");
fprintf(file, "Total experiment runtime: %.6g s. Incremental component accounting runtime: %.6g s. Export/plotting time is excluded; detector selection reused from the detector is timed in detector runtime.\n\n", results.metadata.totalRuntime_s, results.metadata.powerAccountingRuntime_s);
fprintf(file, "## Fixed-direction-mixture results\n\nMean dB values with approximate mean confidence intervals; trial ranges are distinct from uncertainty. Each geometry/frequency remains separate. Extrema keys are in the summary CSV.\n\n");
fprintf(file, "| Geometry | N | Frequency (Hz) | Input SNR (dB) | Beam SNR mean [CI] (dB) | Beam trial min / max (dB) | Gain vs reference mean [CI] (dB) | Gain vs unsteered mean [CI] (dB) |\n");
fprintf(file, "|---|---:|---:|---:|---:|---:|---:|---:|\n");
summary = power.summary;
pooled = summary(summary.method == "beamformed-target" & ...
    summary.variationScope == "fixed-direction-mixture", :);
snrRows = pooled(pooled.metric == "snr_dB", :);
for k = 1:height(snrRows)
    row = snrRows(k, :);
    same = pooled.arrayShape == row.arrayShape & pooled.sensorCount == row.sensorCount & ...
        pooled.frequency_Hz == row.frequency_Hz & pooled.inputSNR_dB == row.inputSNR_dB;
    reference = pooled(same & pooled.metric == "gainVsReferenceSameBandwidth_dB", :);
    unsteered = pooled(same & pooled.metric == "gainVsUnsteeredTarget_dB", :);
    fprintf(file, "| %s | %d | %.6g | %.6g | %.3f [%.3f, %.3f] | %.3f / %.3f | %.3f [%.3f, %.3f] | %.3f [%.3f, %.3f] |\n", ...
        row.arrayShape, row.sensorCount, row.frequency_Hz, row.inputSNR_dB, ...
        row.finiteMean, row.meanCiLower, row.meanCiUpper, row.minimum, row.maximum, ...
        reference.finiteMean, reference.meanCiLower, reference.meanCiUpper, ...
        unsteered.finiteMean, unsteered.meanCiLower, unsteered.meanCiUpper);
end
fprintf(file, "\n");
fprintf(file, "Saved MAT contains configuration, provenance, seed rule, selected weights and all tables. Selected-weight CSV also includes geometry coordinates. See docs/power_accounting.md for definitions and limitations. These are ideal free-field simulations, not imported recordings.\n");
end
