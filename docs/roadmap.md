# Implementation roadmap

The refactor preserves the physical model and operating settings. Signal/noise accounting is now implemented as an additive descriptive measurement layer.

| Stage | Next implementation | Existing extension point |
|---|---|---|
| 1 (implemented) | Signal/noise powers, cross terms, SNR and gain in dB; see power_accounting.md | createPressureObservation; extractFrequencyComponent; selected weights returned by evaluateDetectionStatistic; applySteeringWeights |
| 2 (implemented) | Stacked rings, explicit cylinder bounds and geometry/spacing reports; see stacked_circular_arrays.md | generateConfiguredArrayGeometry; validateCylindricalConstraints; calculateGeometryMetrics; validateArrayDiameter remains unchanged |
| 3 (implemented, opt-in) | Azimuth/elevation scans and total angular error | runArrayComparisonStudy; separate joint scan/calibration, existing callers remain horizontal |
| 4 | Helix radius, height, turns and handedness | Add a generator behind the same geometry interface; use Stage 2 constraints |
| 5 (bounded runner implemented) | Matched comparisons and resumable large studies | 3D comparison checkpoints check scientific configuration, source snapshot and processing version; full matrix remains unexecuted |
| 6 | Recordings, correlated noise, microphone effects | Separate component generation from processing; provenance must distinguish known synthetic components from unknown measured mixtures |

Stages 1-3 are implemented, with Stage 3 opt-in through the [3D comparison](array_comparison_3d.md). Add the helix after stacks and 3D steering are understood. Stage 5
must retain calibration/evaluation independence and unfavorable conditions. Stage 6
needs specified data sources and physical assumptions before implementation.

## Required invariants

- Select weights from the noisy observation once; apply identical weights and
  normalization to clean signal, noise and mixture.
- Known-frequency detection and strongest-bin localization remain distinct.
- Target extraction returns peak phasors; dominant extraction returns raw FFT
  coefficients. Respect the recorded normalization before calculating power.
- Compare output SNR with explicit references in dB. Account for finite-record
  signal/noise cross terms.
- Unknown recorded mixtures must not be represented as known clean/noise components.
- No design performance targets belong in software correctness checks.

## Current limitations

Stages 4 and 6 remain planned. Historical processing callers still use horizontal
azimuth grids. The new comparison path uses a joint 3D grid, matched radial
envelopes and resumable per-condition blocks. Full-matrix execution remains pending.
Phase mismatch and parallel scheduling are not implemented. The default source
and noise remain an ideal tone and independent Gaussian pressure noise.

The next research task is interpreting the bounded 3D comparison, then selecting
a larger matrix based on its runtime and angular/aliasing limitations.
Power accounting currently uses known synthetic components; unknown measured
mixtures require a separate representation rather than invented clean/noise data.

## Opt-in water robustness extension (November 2026)

Timed bursts, prescribed echoes, six first-order tank image paths, fixed channel
errors, projected correlated noise, a regularized first-order gradient processor,
ring Fourier scanning and tapered-ring candidates are now implemented separately.
See [methods](water_robustness_study.md) and [bounded results](water_robustness_initial_results.md).
Tube/casing propagation, full tank reverberation, measured waterproofing transfer,
automatic direct-arrival detection, adaptive echo suppression, source-distance
estimation and calibrated hardware detection limits remain future work.

## Development-only method tuning (November 6, 2026)

Complete even-ring Fourier equivalence, frequency-specific mode selection,
noise-only covariance fitting, differential WNG constraints, gradient likelihood
and held-out staged evaluation are implemented. The bounded search is complete;
see [protocol](water_optimization_study.md) and [findings](water_optimization_findings.md).
The research profile, measured hardware/tank validation and dedicated multipath
rejection remain separate future work. No gain is assumed from added complexity.
