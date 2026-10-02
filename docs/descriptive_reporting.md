# Descriptive reporting

Scientific outputs describe simulated performance without design acceptance labels.
Software correctness tests remain separate internal checks; no detector, source,
noise assumption, operating threshold, tolerance or seed is tuned to improve results.

## Navigation

Run the existing detection entry point. Its default configuration now writes to
`results/descriptive_detection/smoke`. The design entry point writes to
`results/descriptive_design`. Historical detection/design outputs are preserved in the external cleanup archive; see [cleanup record](validation.md#archives-and-restoration).

Each new output directory contains `performance_report.md` and:

- `performance_conditions.csv`: Pd/Pfa with Wilson confidence bounds; all-H1
  and detected-H1 localization min/median/p95/max, valid/missing counts, timing,
  received SNR and nominal false-alarm operating point.
- `performance_byDirection.csv`: noise-trial variation at fixed direction;
  frequency, SNR and geometry are never pooled. H0 has no source direction, so
  direction-specific Pfa is unavailable rather than fabricated.
- `performance_baselineComparisons.csv`: comparisons against the smallest
  available count within each detector/geometry/frequency/SNR condition.
- `performance_marginalComparisons.csv`: adjacent counts sorted numerically.
- `performance_extrema.csv`: exact conditions and all ties for summary extrema;
  within-condition localization extremes include direction, seed and trial.
- `performance_snrResponse.csv`: every SNR point, without target-based selection.
- `descriptive_*.png`: one plot per geometry/frequency, all detectors and counts.

Existing trial, calibration, ROC and summary outputs remain available. Saved MAT
results retain configuration, seeds, platform, Git state and reporting version.

## Arithmetic and interpretation

Detection improvement is both percentage points, 100*(new-old), and relative
percent, 100*(new-old)/old. Localization reduction is old-new, with relative
percent 100*(old-new)/old. A zero, negative or unavailable denominator produces
NaN. Negative improvements are retained. Self-baseline per-added-sensor metrics
are undefined. Differences have no inferential confidence intervals: seed ranges
across counts are unpaired. Wilson intervals apply to each observed probability,
not to differences between probabilities.

All-H1 errors include misses, provided a finite direction estimate exists.
Detected-H1 errors use only detections with finite estimates. Missing estimates
are counted explicitly; error distributions do not turn them into zero errors.
Min/max depend on observation count; p95 and medians accompany them.
Direction-conditioned tables separate direction variation from noise variation.

Received-SNR differences are reported in dB. These are not beamformed output SNR
gain. The detection study now measures component powers through identical
observation-selected weights; see [power accounting](power_accounting.md).
Beamformer coherence and peak-to-sidelobe ratio are not substitutes for SNR.

## Detection and design differences

The detection study retains independent calibration H0, evaluation H0 and H1
streams. Every detector uses the same configured nominal Pfa. Its observed Pfa
may differ; ROC output preserves the threshold tradeoff. Target-frequency
detectors know the configured tone frequency, while localization uses the
strongest non-DC FFT bin. They therefore need not succeed together.

The design study now additionally evaluates an independent noise-only observation
per H1 trial using H1 seed + 3000000. Existing analytical thresholds and H1
processing remain unchanged. H0 uses the same configured sensor-mismatch
realization as its corresponding H1, if enabled. Old checkpoints lacking H0
columns are regenerated. The design study exposes one detector and one nominal
operating point; ROC sweeps remain in the detection study.

Detection runtime per observation is accumulated detector-statistic time divided
by the number of calibration/H0/H1 observations, excluding shared localization.
Design runtime per observation is combined H1/H0 generation/processing time divided
by two; source propagation is excluded. These timing definitions are different
and are recorded in the report. Whole-study wall-clock time excludes output export.
Resumed checkpoints retain original trial timings; they are not new timings.

## Compatibility

Existing function signatures and result fields remain. Detection `minimumSnr`
is retained in memory solely for compatibility; its target-based CSV and figure
are no longer generated. Targets retained in older configurations are not used
by the descriptive report. Existing design summary/Pareto/marginal fields remain
for compatibility; the new report uses numerical differences rather than
heuristic design selection. Run-specific reports replace the former generated
overwrite of `docs/design_study.md`.

The physical model remains an ideal tone in free field plus independent Gaussian
noise. Reporting uncertainty does not establish real leak or hardware performance.

## Component power reporting

New detection runs add `results.powerAccounting` with received/target powers
per microphone, practical beamformed component powers, cross terms, SNR and
paired baseline gains. The optional configuration fixes the reference channel
(default 1); existing detector fields and independent datasets remain intact.
See [power accounting](power_accounting.md) for definitions, uncertainty,
output files and reproducible verification. New smoke outputs are saved under
`results/power_accounting/smoke`, separately from earlier descriptive results.
