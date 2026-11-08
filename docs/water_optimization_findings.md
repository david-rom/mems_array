# Frozen tuning and held-out findings - November 6, 2026

The new workflow tuned accuracy/robustness parameters on development cases only,
froze those settings, then evaluated different true directions, noise streams
and device IDs. No held-out outcome was used to retune the settings. This is a
finite sensitivity experiment, not a global optimum or measured hardware result.

## What the complete Fourier check resolved

The complete eight-channel ring basis retained the previously omitted angular
Nyquist mode. Across all 48 new held-out cases, it selected exactly the same
directions as delay and sum; the maximum relative difference in maximum scan
statistic was 2.13e-15 or less. Unit tests also verify equality of the weights,
which establishes scan-response equivalence for arbitrary input recordings.

A separate replay used the ORIGINAL 60 kHz, 5 ms recordings, reconstructed from
the saved coefficients, hardware values and noise seeds. It changed neither
source directions nor scan grid nor observation duration:

| Original geometry | Original delay and sum | Original three-mode Fourier | Complete Fourier |
|---|---:|---:|---:|
| Cylinder | 100.0% | 9.7% | 100.0% |
| Tapered | 100.0% | 100.0% | 100.0% |

These rows each contain 144 H1 trials. They isolate the earlier failure to the
particular truncation/processor, rather than Fourier transformation itself.
They are not a comparison between the old short window and the new 50 ms window.

## What development selected

| Geometry | Frequency | Ring modes | Noise covariance loading | Differential WNG floor |
|---|---:|---|---|---:|
| Cylinder | 1 kHz | Complete eight-mode set | Inf: isotropic fallback | 12 dB |
| Tapered | 1 kHz | Complete eight-mode set | Inf: isotropic fallback | 18.06 dB: exactly delay and sum |
| Cylinder | 60 kHz | Complete eight-mode set | Inf: isotropic fallback | Outside gradient approximation range |
| Tapered | 60 kHz | Complete eight-mode set | Inf: isotropic fallback | Outside gradient approximation range |

The sensor-whitened and gradient-likelihood families also selected isotropic
loading. Finite covariance adaptation was considered on development cases but
was not selected. Thus the chosen full-mode Fourier and sensor-space likelihood
localizers reproduce the reference in these cases. This is a valid tuning
outcome, not evidence that covariance adaptation can never help other backgrounds.

The search included 35 fixed candidates. Its objective was mean PHYSICAL angular
error across the equally weighted development cases. Settings within 0.05 degree
of the minimum were ranked by larger minimum white-noise gain, then fixed list
order. Both-axis success and detection were reported separately; they were not
silently substituted for the objective after viewing test results.

## Held-out 1 kHz cylinder example

Values below average two device/noise realizations. Each device/stage has 768 H1
trials: 64 at each of 12 true directions. Error is mean total angular separation
in degrees; success requires azimuth AND elevation errors each <=15 degrees.

| Stage | Reference error | Constrained differential error | Gradient likelihood error | Reference both-axis | Differential both-axis |
|---|---:|---:|---:|---:|---:|
| plane-noiseless | 1.012 | 1.012 | 1.012 | 100.0% | 100.0% |
| plane-white | 7.075 | 7.084 | 7.130 | 62.6% | 61.8% |
| point-white | 7.176 | 7.009 | 7.179 | 65.2% | 64.8% |
| point-hardware-correlated | 6.306 | 6.099 | 6.265 | 68.9% | 68.8% |
| point-echo | 31.892 | 31.458 | 32.033 | 4.4% | 4.4% |
| tank-first-order | 20.044 | 20.003 | 20.133 | 19.1% | 21.2% |

The noise-free plane-wave mean error near 1.01 degrees is due to the deliberately
off-grid true directions, rather than channel noise. On-grid noise-free unit
tests recover the expected reference directions to numerical precision.

The constrained differential cylinder shows small descriptive changes, with no
broad improvement across success and angular error. The tapered differential
selection reduces exactly to the reference. Higher reported performance in one
metric is not automatically improvement in every metric. These small differences
are not selection-adjusted significance claims.

The selected methods do not remove coherent multipath bias: the 1 kHz echo and
tank cases remain much harder than direct sound. The stages are separate
controlled cases, not a cumulative sequence containing all earlier errors.

At 60 kHz, eligible methods reached 100% observed both-axis success in these
specific 50 ms held-out cases. The two gradient families were marked ineligible
and received NaN accuracy rates with zero evaluated trials, not failure scores.
This favorable finite-sample result does not establish all-direction hardware
performance, a weak-signal operating limit or measured tank behavior.

## Coverage and audit

- 8 development datasets, 35 candidate settings and 48 held-out datasets.
- 5-degree common scan, compared with the earlier 15-degree scan.
- 64 held-out trials per direction per device, versus 24 in the earlier small run.
- Independent noise fit, threshold-calibration H0, evaluation H0 and H1 streams.
- 288 method rows: 240 eligible rows and 48 explicitly out-of-band gradient rows.
- All 156 MATLAB tests passed. Full static analysis reported zero findings;
  the final plotting-only adjustment also passed Code Analyzer.
- Source/config snapshots, frozen settings, data creation times and checkpoints
  remain saved. The strict source hash includes plotting files: after a cosmetic
  code change, regenerate figures from the saved completed MAT and use a fresh
  directory for any new scientific run. Figure export provenance is separate.

The plots average per-device metrics and show ranges across the two device/noise
realizations, not pooled confidence intervals. Conditional per-device Wilson
intervals remain in the tables. Two held-out devices do not characterize a real
hardware population. The larger research profile was not run.

## Files and next interpretation

- [Method definitions and protocol](water_optimization_study.md)
- [Frozen selection](../results/water_optimization/bounded_20261106/frozen_selection.csv)
- [All development scores](../results/water_optimization/bounded_20261106/development_scores.csv)
- [Held-out summary](../results/water_optimization/bounded_20261106/heldout_summary.csv)
- [Held-out directions](../results/water_optimization/bounded_20261106/heldout_directions.csv)
- [Paired comparisons](../results/water_optimization/bounded_20261106/heldout_paired_comparisons.csv)
- [Original-settings Fourier replay](../results/water_optimization/bounded_20261106/original_fourier_regression.csv)
- [Cylinder 1 kHz figure](../results/water_optimization/bounded_20261106/figures/heldout_stacked-staggered_1000Hz.png)

Optimization is useful when it is allowed to retain simpler settings and is
evaluated on untouched cases. This run supports correcting the earlier broad
interpretation of Fourier performance. It does not establish a consistently
better 1 kHz differential method or solve the tank multipath problem.
Tank depth and boundary values, sensor responses and waterproofing errors remain
hypothetical. Tube/casing physics and calibrated minimum SPL are still absent.
The November 8 GitHub snapshot preserves this work; the earlier GitHub snapshot
and LaTeX report remain historical records of the previous implementation.
Complete datasets are linked from the [snapshot release](https://github.com/david-rom/mems_array/releases/tag/snapshot-2026-11-08).
