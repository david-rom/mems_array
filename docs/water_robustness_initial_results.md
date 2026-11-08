# Initial water robustness results

These are bounded synthetic sensitivity runs, not hardware performance claims.
The primary run evaluates pure 1 kHz with 64 sensors, 42.926 mm maximum diameter,
100 mm active height, -15 dB source-reference SNR, six prescribed directions,
a 15-degree scan grid and one hardware realization. Each condition has 144 H1
trials, 256 independent threshold-calibration H0 and 512 evaluation H0 trials.
The earlier duration report has a different grid/direction mixture and must not
be compared to these aggregate rates as if all settings were matched.

## Cylinder example

Both-axis success requires azimuth and elevation errors each <=15 degrees.
Rates below are percentages for the staggered cylinder. Full confidence limits,
error distributions and direction rows remain in the saved numeric tables.

| Scenario | Window (ms) | Delay and sum | First-order differential | Ring Fourier |
|---|---:|---:|---:|---:|
| baseline | 5 | 23.6 | 22.2 | 23.6 |
| baseline | 50 | 61.8 | 59.0 | 61.8 |
| continuous-echo | 5 | 28.5 | 29.9 | 30.6 |
| continuous-echo | 50 | 2.8 | 2.8 | 2.8 |
| burst-direct | 5 | 29.9 | 25.0 | 29.9 |
| burst-direct | 50 | 9.7 | 7.6 | 11.1 |
| burst-echo | 5 | 25.0 | 24.3 | 27.8 |
| burst-echo | 50 | 2.8 | 4.2 | 2.8 |
| tank-first-order | 5 | 18.1 | 20.1 | 17.4 |
| tank-first-order | 50 | 27.1 | 36.1 | 27.1 |
| combined-echo-imperfections | 5 | 36.8 | 32.6 | 37.5 |
| combined-echo-imperfections | 50 | 2.8 | 4.2 | 2.8 |

## Interpretation and limits

- Longer observation helps the stationary direct tone in this example. When a
  delayed coherent echo enters the window, the estimate can instead become
  biased. The controlled echo has 10 ms extra center delay, pressure ratio 0.5,
  azimuth offset 110 degrees and elevation 10 degrees.
- The 5 ms controlled-echo windows end before the echo. Differences from the
  corresponding direct-only rates at that duration are sampling variation from
  separately seeded conditions, not a reflection benefit. Analytical tests
  verify identical pre-echo signal samples under matched settings.
- A single 5 ms burst does not gain signal energy when its observation window
  grows to 50 ms: the extra interval can add mostly noise. This experiment holds
  active RMS pressure fixed, not total energy across burst lengths.
- The differential method does not consistently improve localization. Its
  minimum nominal white-noise gain is about 0.25 dB for the cylinder versus
  18.06 dB for delay and sum at 1 kHz. Separate H0 thresholds account for the
  different output noise, but practical robustness is not established.
- Ring Fourier order 1 closely follows delay and sum at 1 kHz in this run. The
  tapered candidate does not establish an improvement at matched envelope/count.
  The 10/60 kHz comparison shows that retaining the same low angular modes can
  lose important spatial information; this is not a universal broadband method.
- Differential results at 10/60 kHz are explicitly outside the declared
  small-aperture approximation bound and must not be interpreted as valid
  differential-array design performance.
- The tank is a first-order image sensitivity model with hypothetical 3 m depth
  and hypothetical boundary coefficients. It does not represent a measured
  Halliburton tank response and includes no tube/casing physics.
- Observed false-alarm rates across the 1 kHz conditions range from 1.76% to
  9.18% against a nominal 5% target. Calibration/evaluation counts are modest;
  small performance differences are not a reliable algorithm ranking.
- No absolute minimum detectable SPL, useful source range or customer acceptance
  decision is established. Larger repeated-realization experiments and measured
  sensor/tank responses remain necessary for those claims.

## Saved outputs

- [1 kHz summary](../results/water_robustness/smoke_validated_20261105/summary.csv)
- [1 kHz direction results](../results/water_robustness/smoke_validated_20261105/direction_summary.csv)
- [1 kHz path timing](../results/water_robustness/smoke_validated_20261105/path_diagnostics.csv)
- [1 kHz paired comparisons](../results/water_robustness/smoke_validated_20261105/paired_comparisons.csv)
- [1 kHz cylinder figure](../results/water_robustness/smoke_validated_20261105/figures/comparison_stacked-staggered_1000Hz_-15dB_hw1.png)
- [10/60 kHz summary](../results/water_robustness/high-frequency_validated_20261105/summary.csv)
- [Methods, equations and execution](water_robustness_study.md)

The validated runs comprise 40 physical conditions and 120 method rows. Each
folder retains source/config metadata, planned conditions, all block checkpoints,
a completed MAT file, modal/paired/direction/path tables, figures and an output
audit. The larger 11,070-condition research profile was previewed only; it was
not run. Saved data are under the existing ignored results directory and are
preserved in the [November 8 snapshot release](https://github.com/david-rom/mems_array/releases/tag/snapshot-2026-11-08).
