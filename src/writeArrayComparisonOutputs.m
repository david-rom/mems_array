function writeArrayComparisonOutputs(results)
%WRITEARRAYCOMPARISONOUTPUTS Regenerable MAT, tidy CSV, report and vector plots.
arguments
    results (1,1) struct
end
directory = results.outputDirectory;
if ~isfolder(directory), mkdir(directory); end
save(fullfile(directory,"array_comparison.mat"),"results","-v7.3");
for name=["summary","trials","calibrationTrials","powerTrials","execution"]
    writetable(results.(name),fullfile(directory,name+".csv"));
end
[master,pooled]=buildArrayComparisonTables(results);
writetable(master,fullfile(directory,"master_comparison.csv"));
writetable(pooled,fullfile(directory,"pooled_comparison.csv"));
writeArrayComparisonDashboard(results,fullfile(directory,"dashboard.html"));
fid = fopen(fullfile(directory,"report.md"),"w");
if fid<0, error("memsArray:ComparisonReportOpenFailed","Cannot create report."); end
cleanup = onCleanup(@()fclose(fid));
fprintf(fid,"# Simulated 3D array comparison\n\n");
fprintf(fid,"%s\n\n",results.metadata.processingModel);
fprintf(fid,"%s\n\n",results.metadata.comparisonDefinition);
fprintf(fid,"%s\n\n",results.metadata.h0Definition);
fprintf(fid,"Angles: azimuth +x toward +y; elevation above x-y; zenith = 90 - elevation, measured from +z. At poles azimuth error is undefined.\n\n");
fprintf(fid,"Planar layouts cannot identify elevation sign. The first scan maximum is selected, including ties; scan order is retained in the configuration. Mirror-equivalent error is a diagnostic, never substituted for physical total angular error. Spatial aliasing and narrowband ambiguities can remain in stacked arrays.\n\n");
fprintf(fid,"Detection uses the known target tone. Localization frequency selection is specified in the processing model above. A known-frequency localization benchmark is appropriate only when the tone is independently known. Larger 3D searches are included in independent H0 calibration. No oracle direction is used for power accounting. Identical noisy-selected weights process clean, noise and mixture components.\n\n");
fprintf(fid,"Pd/Pfa bounds are Wilson intervals. Medians/p95 summarize trials, not confidence bounds. Both all-H1 and detection-conditioned localization are retained; missing/nonfinite counts are explicit. Direction rows and fixed-mixture rows overlap and must not be pooled together.\n\n");
fprintf(fid,"SNR/gain medians use all H1 trials. Reference microphone is configured channel %d, not the best channel. Beamformed and unsteered target power use peak-phasor normalization (Pa^2); the multichannel energy statistic uses full-record mean-square pressure. Gain versus reference uses the same bandwidth.\n\n",results.configuration.powerAccounting.referenceMicrophone);
fprintf(fid,"%s\n\n",results.metadata.timingDefinition);
fprintf(fid,"Sampling: %.0f Hz; observation duration is max(configured duration, %.0f cycles/frequency), rounded to samples. Geometry and scalar spacing/wavelength diagnostics are saved; these do not prove absence of 3D aliasing.\n\n",results.configuration.sampling.sampleRate_Hz,results.configuration.signal.minimumCycles);
fprintf(fid,"Model limitations: ideal tone, independent Gaussian noise, ideal microphones; no casing, enclosure, electronics, correlated noise or hardware validation. Smoke counts validate the workflow and have coarse false-alarm resolution. No design acceptance labels.\n\n");
fprintf(fid,"Completed blocks: %d; reused: %d. MATLAB %s. Algorithm %s.\n\n",height(results.execution),sum(results.execution.reusedCheckpoint),results.metadata.matlabRelease,results.algorithmVersion);
fprintf(fid,"## Pooled source-direction comparison\n\n| Configuration | N | Rings | Hz | Input SNR dB | Detector | Pd | Pfa | Vertical median/p95 deg | Total median/p95 deg | Output SNR median dB | Gain vs reference median dB |\n|---|---:|---:|---:|---:|---|---:|---:|---:|---:|---:|---:|\n");
summary = pooled;
for k=1:height(summary)
    r=summary(k,:);
    fprintf(fid,"| %s | %d | %d | %.0f | %.0f | %s | %.3f | %.3f | %.2f / %.2f | %.2f / %.2f | %.2f | %.2f |\n",...
        r.configurationId,r.sensorCount,r.ringCount,r.frequency_Hz,r.inputSNR_dB,r.detectorType,...
        r.detectionProbability,r.falseAlarmProbability,r.allVerticalErrorMedian_deg,r.allVerticalErrorP95_deg,...
        r.allTotalAngularErrorMedian_deg,r.allTotalAngularErrorP95_deg,r.outputSNR_dBMedian,r.gainVsReferenceSameBandwidth_dBMedian);
end
if results.configuration.output.writeFigures
    plotArrayComparisonSummary(results);
    plotArrayRingSweep(results);
end
end
