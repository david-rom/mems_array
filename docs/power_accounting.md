# Signal and noise power accounting

The detection study now measures known **simulated** pressure components on every H1 observation. No imported recordings or inferred clean/noise separation are involved. Existing detector decisions, thresholds, independent calibration/evaluation seed ranges, source propagation and noise assumptions are unchanged. No oracle is included.

## Navigate and reproduce

- `config/detectionStudyConfig.m`: canonical study settings; `powerAccounting.referenceMicrophone` declares a fixed channel, default 1. Older configurations without this group receive that default.
- `src/runDetectionStudy.m`: retains clean/noise pressure during H1 processing and gathers one accounting observation per H1 trial, independent of detection.
- `src/measureObservationPower.m`: component powers, cross terms and paired gains; accepts weights exposed by the actual noisy-observation detector.
- `src/summarizePowerAccounting.m`: fixed-condition distributions and uncertainty.
- `src/writePowerAccountingOutputs.m` and `src/plotPowerAccounting.m`: saved tables and plots, separate from calculation.
- `simulations/runPowerAccountingVerification.m`: full internal correctness suite, Code Analyzer, smoke experiment, equality comparison against the earlier refactor reference, and repeated small-run reproducibility.

Run from the project root in MATLAB:

```matlab
addpath("simulations");
runPowerAccountingVerification
```

For a study without regression checks:

```matlab
addpath("src", "config");
cfg = detectionStudyConfig("smoke");
cfg.output.directory = fullfile("results", "power_accounting", "my_run");
results = runDetectionStudy(cfg);
writeDetectionStudyOutputs(results, string(pwd));
```

The verification run writes **new** outputs to `results/power_accounting/smoke` and new audit files to `results/power_accounting_validation`. Older audit records are in the [verification archive](validation.md#archives-and-restoration). Earlier `results/descriptive_detection` and `results/refactor_validation` datasets are preserved. The usual study entry point retains its existing output-directory default; set a distinct directory when retaining historical runs.

## Definitions and units

For M samples and N microphones, clean signal `s`, independently generated noise `n`, and mixture `x=s+n` are M-by-N pascal arrays. Received powers are `mean(s.^2)` and `mean(n.^2)` per channel, including DC; these are mean squared pressure in PaÂ², not acoustic watts. Received SNR is `10 log10(Ps/Pn)`. Configured input SNR defines Gaussian noise RMS relative to source RMS **at 1 m**. It is not the actual received SNR: propagation, source-to-microphone range, interpolation, cropping and finite noise records affect received power.

Known-frequency processing removes each channel's sample mean and uses the rectangular projection `A = (2/M) sum(x_centered exp(-i 2 pi f t))`, with sample times `(0:M-1)/fs`. Coefficients are peak-amplitude phasors in Pa. Projected tone-equivalent power is `abs(A)^2/2`. There is no overlap, averaging across records, smoothing, spectral-density estimate, or full-spectrum integration. It equals the tone's RMS power for an integer-cycle sinusoid below Nyquist; for short/off-bin records or near DC/Nyquist, it is a projection statistic and need not equal reconstructed-record mean-square power. Each trial's actual M and fs can be reconstructed from the saved configuration and extraction metadata.

The unsteered target method is the **arithmetic mean of channel target powers**, matching `target-bin-energy`; it is not a coherent unsteered sum. The practical beamformer scans the configured horizontal plane-wave azimuth grid on the noisy target phasors, selecting the first maximum. The same complex weights and `1/N` channel normalization are applied to clean, noise and mixture phasors. The beamformed power is a known-frequency output statistic, not broadband time-domain beamformer power. The strongest-bin localization estimator remains distinct.

Reference gains use the configured channel in saved geometry order, never the best-looking channel. Received-channel gain uses the received reference; target-channel, unsteered and beamformed gain use the target-frequency reference. Beam vs unsteered gain is a paired target-frequency comparison. All gains are **dB differences**, not percentage changes in dB. Fullband-to-target differences include bandwidth selection and should not be called array gain. Noise-selected steering can amplify a favorable finite-record noise peak; accounting reports that selected practical behavior without separately optimizing signal or noise directions.

## Finite-record cross terms

Time-domain mixture power satisfies `Px = Ps + Pn + 2 mean(s*n)`. Projected power satisfies `Px = Ps + Pn + Re(As conj(An))`; the beamformed relation uses component phasors after the identical selected weights. Independent simulated noise does not make an individual record's cross term zero. All methods save measured mixture power, signed cross term and reconciliation residual. The residual should contain only floating-point rounding error; it is not an omitted interference component.

## Saved outputs and uncertainty

`detection_study_results.mat` retains the configuration, execution/Git metadata, all tables and selected processing/weights. Accounting is additive under `results.powerAccounting`; existing public fields remain available. Older saved descriptive MAT files still export without power tables because the writer checks for this optional field. Raw sample arrays are transient to avoid retaining every large Monte Carlo record; seeds, configuration and selected weights support reproduction.

| Output | Contents |
|---|---|
| `power_accounting_trials.csv` | Received/target rows for each channel; one unsteered and beamformed row per H1 observation; powers, cross terms, measured mixture, residual, SNR and matched gains |
| `power_accounting_selected_weights.csv` | Actual selected complex weights, azimuth and N-by-3 geometry with observation/seed keys; divide weighted sum by N |
| `power_accounting_summary.csv` | Every metric by fixed geometry/count/frequency/input-SNR/method/channel, with separate direction and fixed-direction-mixture summaries |
| `power_accounting_baseline_comparisons.csv` | Paired gain summaries for beamformed/unsteered methods against declared target-frequency baselines |
| `power_accounting_runtime.csv` | Incremental accounting time per H1 observation; reused detector steering time belongs to detector runtime |
| `power_*_vs_input_snr.*`, `power_*_vs_microphone_count.*` | Output SNR and gains vs input SNR/count, with mean confidence bars; PNG and vector PDF |

Finite-value means, medians, p95 and standard deviations describe trial data. Mean SNR is the mean of trial SNR values in dB, not the SNR of averaged powers; the separate power summaries allow that alternative to be computed explicitly. Approximate normal confidence intervals of the mean use `z = sqrt(2)*erfinv(confidenceLevel)` and independent noise draws. At fixed direction, standard error is sample standard deviation divided by sqrt(n). For the fixed direction mixture it is `sqrt(sum(w_d^2 var_d/n_d))`, using actual allocation weights. These intervals condition on the chosen directions, physical model, geometry and settings; they do not quantify model uncertainty or random-direction population uncertainty. Small samples or skewed dB noise distributions limit the normal approximation. They are not confidence intervals for medians or extrema.

Direction-specific trial spread isolates noise variation. Pooled spread contains both direction differences and noise variation; no frequencies or geometries are silently pooled. Min/max columns retain observation index, trial index, random seed and actual source direction alongside all condition keys. Ties report counts and the first matching observation. Each metric may have a different extremal trial. Gain confidence intervals summarize the **paired trial gain**, not differences of unrelated confidence bounds. Microphone-count curves compare separate condition seed ranges; they are not paired noise experiments across counts.

Zero signal with positive noise gives -Inf SNR; positive signal with zero noise gives +Inf; both zero gives NaN. Infinity-minus-infinity gains are undefined. Summaries expose finite, undefined, positive-infinity and negative-infinity counts. Mean confidence intervals are undefined if any value is nonfinite or a direction stratum has fewer than two trials. Finite-only descriptive statistics are explicitly named `finite*`; extrema include infinities and exclude only NaN. Inapplicable fullband vs unsteered-target gain stays NaN in trials and is omitted from summary comparisons.

## Scope

This remains an ideal narrowband spherical free-field source with independent Gaussian pressure noise, horizontal practical plane-wave steering and no microphone/electronics/enclosure/casing effects. It does not validate measured array performance. All configured directions and SNR values, favorable or unfavorable, are saved. Conditions, thresholds, tolerances and physical models are not adjusted to obtain favorable results.

The separate [3D comparison study](array_comparison_3d.md) supplies its practical
joint azimuth/elevation detector selection to the same component-power function.
Its identical selected weights and normalization process clean, noise and mixture
phasors. Historical detection studies retain the horizontal scan described here.
