# Array design and sensor-count comparison

Run from the MATLAB project root:

```matlab
addpath("config","src");
cfg = sensorCountComparisonConfig("smoke");
cfg.output.directory = fullfile("results","sensor_count_comparison", ...
    "smoke_" + string(datetime("now","Format","yyyyMMdd_HHmmss_SSS")));
results = runSensorCountComparison(cfg);
```

Smoke compares circular, planar multiple-ring, stacked aligned and stacked
staggered designs at 8 and 16 sensors, 10 kHz and two SNR levels. It verifies
the workflow with coarse false-alarm estimates; it cannot justify a hardware
selection. The `"full"` preset uses 8/16/32/64 sensors, three SNR levels,
12 source directions, 500 independent calibration H0, 500 evaluation H0 and
50 H1 trials per source direction per block. Preview workload before running:

```matlab
cfg = sensorCountComparisonConfig("full");
preview = previewArrayComparisonStudy(cfg);
disp(preview);
cfg.output.directory = fullfile("results","sensor_count_comparison", ...
    "full_" + string(datetime("now","Format","yyyyMMdd_HHmmss_SSS")));
results = runSensorCountComparison(cfg);
```

Customize the existing comparison configuration before running. Invalid
geometry combinations fail validation before files are written; they are not
silently skipped or changed. Frequencies and source mixtures remain explicit.
The default radial envelope is 42.926 mm and two-ring stacked height 30 mm;
planar references have zero height. The aligned and staggered stacks have
N/2 sensors per ring for default counts. Spacing changes with count; aperture,
cost and power are not matched. The sensor-count preset now localizes at the
explicitly known simulated tone, consistent with its known-tone detector.
This is a known-frequency benchmark; it does not claim blind-frequency
performance. Set `cfg.localization.frequencySelection="dominant"` to reproduce
strongest-bin selection, or use `runLocalizationFrequencyCheck(cfg)` to compare
both on identical seeded observations. Original saved runs remain unchanged.

The usual 3D MAT, CSV, report and dashboard outputs are retained. The additional
`hardware_handoff` folder contains a consolidated condition table, adjacent
count changes, exact coordinate/channel and stack ring tables, geometry and
spacing summaries, configuration/provenance, and assumptions. Figures show
both count curves within each design versus SNR and design curves versus
count at fixed SNR. Every detector is shown separately; ring counts and
frequencies are never pooled. PDF and PNG outputs are generated from tables.
Set `cfg.output.writeFigures=false` for numerical-only runs. Regenerate the
handoff from saved results using `writeSensorCountHandoff(results)`.

Detection and false-alarm bounds are Wilson intervals. All-H1 median/p95 total
angular errors are distribution statistics with missing rates reported. The
current 3D engine models elevation, but planar elevation-sign ambiguity and
narrowband ambiguities remain. Differences between counts are descriptive and
unpaired, without uncertainty bounds on differences. Hardware validation is
still required: ideal free-field simulations omit enclosure/casing, electronics,
microphone tolerances and correlated noise. No electrical power/cost model or
hardware acceptance thresholds are introduced.

Focused checks: `runtests("tests/TestSensorCountComparison.m")`. Existing 3D
and ring-sweep tests cover propagation, calibration, geometry and checkpoint
behavior. Use a fresh output directory for changed scientific settings; the
existing engine checks source snapshots before reusing checkpoints.
