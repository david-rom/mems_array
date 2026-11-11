function writeWaterAdaptiveReport(study, folder)
%WRITEWATERADAPTIVEREPORT Reproducible, descriptive customer progress summary.
arguments
    study (1,1) struct
    folder (1,1) string
end
fid=fopen(fullfile(folder,"halliburton_progress.md"),"w");
if fid<0, error("memsArray:AdaptiveReportWrite","Could not open report."); end
cleanup=onCleanup(@()fclose(fid));
fprintf(fid,"# MEMS-array adaptive-processing progress\n\n");
reportTime=study.completedUtc; reportTime.TimeZone=study.configuration.output.reportTimeZone;
fprintf(fid,"Simulated %s study, %s (%s). %d sensors at %g Hz. No measured hardware, tank or well validation.\n\n", ...
    study.configuration.profile,string(reportTime),study.configuration.output.reportTimeZone, ...
    study.configuration.array.sensorCount,study.configuration.signal.frequencies_Hz);
fprintf(fid,"Implemented nuisance-only regularized MVDR, mixture-covariance Capon, noise-whitened MUSIC (declared arrival count and MDL), known-timing gating followed by MVDR, MUSIC-directed MVDR and Fourier-mode MVDR. Legacy results are preserved.\n\n");
fprintf(fid,"Settings were selected using development angular loss only, then saved before held-out data generation. Missing directions receive 180-degree loss. The strongest MUSIC peak selects the output; true source direction is never used to select a peak. Known arrival count is held identical on H0 and H1.\n\n");
fprintf(fid,"## Held-out descriptive results\n\nRates below average matched case rates equally. Different snapshot counts, conditions and devices are not independent identical trials; this table is not an overall hardware rating. Per-case Wilson bounds and paired trial rows are saved separately.\n\n");
fprintf(fid,"| Method | Mean angular loss (deg) | Detection | False alarm | Joint success | Median case output SNR (dB) |\n|---|---:|---:|---:|---:|---:|\n");
t=study.summary; methods=study.configuration.adaptive.methods;
for method=methods
    r=t(t.method==method,:);
    fprintf(fid,"| %s | %.2f | %.3f | %.3f | %.3f | %.2f |\n",method, ...
        mean(r.meanAngularLoss_deg),mean(r.detectionProbability),mean(r.falseAlarmProbability), ...
        mean(r.jointSuccess),median(r.outputSnrMedian_dB,"omitnan"));
end
fprintf(fid,"\n## Benefits and failures by condition\n\nCompared with DAS on exactly matched geometry, snapshot count and device. Negative angular-loss change is better. These are descriptive paired differences, not significance claims.\n\n");
fprintf(fid,"| Condition | Method | Angular-loss change (deg) | Joint-success change (percentage points) |\n|---|---|---:|---:|\n");
for stage=unique(t.stage).'
    base=t(t.stage==stage & t.method=="delay-and-sum",:);
    for method=methods(methods~="delay-and-sum")
        rows=t(t.stage==stage & t.method==method,:);
        [present,match]=ismember(rows.datasetId,base.datasetId);
        if ~all(present), error("memsArray:AdaptivePairing","Missing paired DAS cases."); end
        fprintf(fid,"| %s | %s | %+.2f | %+.1f |\n",stage,method, ...
            mean(rows.meanAngularLoss_deg-base.meanAngularLoss_deg(match)), ...
            100*mean(rows.jointSuccess-base.jointSuccess(match)));
    end
end
fprintf(fid,"\n## Interpretation and next steps\n\n");
fprintf(fid,"Any gains apply only to the tested conditions. Complete Fourier processing is a coordinate change; complete Fourier MVDR must match sensor MVDR at identical loading. Truncation can change performance and noise sensitivity. MVDR nuisance fitting assumes target-free background access. MUSIC MDL can fail with few snapshots or coherent paths; a sharp pseudospectrum is not an output SNR gain. MUSIC standalone SNR fields are NaN.\n\n");
fprintf(fid,"Output SNR is direct-component power divided by independently generated background-plus-independent-interferer power, using the selected mixture-derived weights for both components. Direct-path SINR additionally includes coherent echoes in the denominator. Cross terms are retained within the combined undesired waveform. These are synthetic component diagnostics, not calibrated acoustic limits.\n\n");
fprintf(fid,"Known-timing gates are fixed and may contain echoes or incomplete direct support. No blind arrival detector, source identity tracker or automatic smoothing was used. Geometry-only translated-ring compatibility is recorded in each dataset; taper/staggering must not be treated as a generic ULA.\n\n");
fprintf(fid,"Gated DAS is included as the matched-window control. Compare gated MVDR with gated DAS before attributing any benefit to adaptive weights rather than gate timing.\n\n");
fprintf(fid,"Next: inspect condition-specific failures and paired device variability; expand independent replicates and calibration counts before drawing superiority claims; validate covariance stationarity, automatic timing and measured channel responses. Evaluate spatial smoothing separately with explicit reduced-aperture comparisons.\n\n");
fprintf(fid,"Artifacts: configuration.mat, frozen.mat/csv, candidate_scores.csv, development.csv, summary.csv (per-case intervals and runtime), trials.csv, matched datasets, study.mat and SHA-256 source_manifest.csv.\n");
end
