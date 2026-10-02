# Statistical detection study

The study evaluates synthetic single-frequency sources in ideal spherical free
field with independent Gaussian microphone noise. It uses no imported recordings
or k-Wave propagation. See [assumptions](assumptions.md) for the physical boundary.

## Data and detectors

Calibration H0 selects thresholds. Independent evaluation H0 estimates false
alarms, and independent H1 (signal plus noise) estimates detection. Deterministic,
disjoint seed ranges and private streams preserve repeatability. Evaluation data
never calibrates its own threshold.

| Detector | Statistic in Pa^2 |
|---|---|
| `multichannel-energy` | Mean squared pressure across samples and microphones |
| `target-bin-energy` | Arithmetic mean of channel powers projected at the known tone frequency |
| `beamformed-target-bin` | Maximum normalized delay-and-sum target-frequency power across the horizontal scan |

Noise calibration includes the beamformer's search across directions. Each method
uses the same nominal false-alarm operating point; observed false-alarm rates can
differ. ROC tables retain tradeoffs across nominal operating points.

Localization is separate: it selects the strongest non-DC FFT bin and scans
azimuth. Detection at the known tone frequency need not imply accurate localization.
Stacked layouts retain the horizontal-processing restriction; no elevation is
estimated. Configured SNR refers to source pressure at 1 m, not exact received SNR.

## Run and outputs

```matlab
run("simulations/runDetectionPerformanceStudy.m")
```

For the larger configured matrix:

```matlab
addpath("config", "src");
cfg = detectionStudyConfig("full");
results = runDetectionStudy(cfg);
writeDetectionStudyOutputs(results, string(pwd));
```

Set a distinct `cfg.output.directory` to retain prior runs. The full configured
matrix has not been executed. Saved smoke results and retained references are
listed in [the results index](../results/README.md).

Main reports describe all sampled SNR points, Pd/Pfa with Wilson intervals,
all-H1 and detection-conditioned localization min/median/p95/max, runtimes,
declared baselines and exact extrema. Small H0 samples give coarse false-alarm
estimates; zero observed alarms does not imply zero probability. See
[descriptive reporting](descriptive_reporting.md) for arithmetic and interpretation.

Every H1 observation also contributes known synthetic clean/noise powers, cross
terms and SNR/gain statistics. Beamforming uses the same noisy-selected weights
for clean, noise and mixture components; see [power accounting](power_accounting.md).

The deprecated in-memory `minimumSnr` compatibility field remains available.
Target-based minimum-SNR tables/plots are excluded from the main report. Existing
conditional/joint angular-tolerance diagnostics remain descriptive compatibility
outputs, not design acceptance decisions. Execution evidence is consolidated in
[validation.md](validation.md).
