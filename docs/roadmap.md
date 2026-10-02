# Implementation roadmap

The refactor preserves the physical model and operating settings. Signal/noise accounting is now implemented as an additive descriptive measurement layer.

| Stage | Next implementation | Existing extension point |
|---|---|---|
| 1 (implemented) | Signal/noise powers, cross terms, SNR and gain in dB; see power_accounting.md | createPressureObservation; extractFrequencyComponent; selected weights returned by evaluateDetectionStatistic; applySteeringWeights |
| 2 (implemented) | Stacked rings, explicit cylinder bounds and geometry/spacing reports; see stacked_circular_arrays.md | generateConfiguredArrayGeometry; validateCylindricalConstraints; calculateGeometryMetrics; validateArrayDiameter remains unchanged |
| 3 | Azimuth/elevation scans and total angular error | createPlaneWaveSteering accepts 3-by-D unit directions; extend caller grids and independent calibration together |
| 4 | Helix radius, height, turns and handedness | Add a generator behind the same geometry interface; use Stage 2 constraints |
| 5 | Matched comparisons and resumable large studies | Existing deterministic seeds and descriptive summaries; design checkpoints now check configuration and processing version |
| 6 | Recordings, correlated noise, microphone effects | Separate component generation from processing; provenance must distinguish known synthetic components from unknown measured mixtures |

Stages 1 and 2 are implemented. Fair 3D evaluation requires Stage 3. Add the helix after stacks and 3D steering are understood. Stage 5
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

Stages 3-6 remain planned. Processing callers
still use horizontal azimuth grids. Only the design study has checkpoints.
Phase mismatch and parallel scheduling are not implemented. The default source
and noise remain an ideal tone and independent Gaussian pressure noise.

The next processing task is Stage 3: explicit azimuth/elevation steering and
3D localization metrics for fair stacked-array evaluation.
Power accounting currently uses known synthetic components; unknown measured
mixtures require a separate representation rather than invented clean/noise data.
