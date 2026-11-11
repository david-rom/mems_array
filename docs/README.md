# Documentation index

| Read | Purpose |
|---|---|
| [assumptions.md](assumptions.md) | Physical model, units, coordinate conventions and omitted effects |
| [detection_study.md](detection_study.md) | Detectors, independent datasets and execution |
| [design_study.md](design_study.md) | Planar comparisons and checkpoint behavior |
| [array_comparison_3d.md](array_comparison_3d.md) | Joint azimuth/elevation, matched comparisons and resumable batches |
| [array_comparison_app.md](array_comparison_app.md) | MATLAB configuration app, master table, progress/Stop and offline HTML viewer |
| [descriptive_reporting.md](descriptive_reporting.md) | Probabilities, distributions, baselines, timing and extrema |
| [power_accounting.md](power_accounting.md) | Component powers, normalization, same-weight processing and SNR |
| [stacked_circular_arrays.md](stacked_circular_arrays.md) | Ring configuration, ordering, bounds and geometry reports |
| [water_robustness_study.md](water_robustness_study.md) | Opt-in burst/echo/tank sensitivity, differential and ring-mode processing |
| [water_robustness_initial_results.md](water_robustness_initial_results.md) | Initial bounded comparisons and interpretation |
| [water_optimization_study.md](water_optimization_study.md) | Complete Fourier basis, constrained differential processing, frozen tuning and held-out evaluation |
| [water_optimization_findings.md](water_optimization_findings.md) | Audited held-out results and original-settings Fourier replay |
| [water_operating_findings.md](water_operating_findings.md) | Executed November 7 timing/level results and conditional operating brackets |
| [water_operating_study.md](water_operating_study.md) | Burst/gate timing atlas, fixed-noise signal-level curves and observed operating brackets |
| [water_adaptive_study.md](water_adaptive_study.md) | Multisnapshot MVDR, Capon, MUSIC, combined processing and frozen held-out comparisons |
| [water_adaptive_findings.md](water_adaptive_findings.md) | Executed adaptive comparison, matched gating control, benefits and failures |
| [presentations/README.md](presentations/README.md) | Latest edited progress presentation and source-data scope |
| [validation.md](validation.md) | Consolidated executed software verification and limits |
| [roadmap.md](roadmap.md) | Planned capabilities and dependencies |
| [requirements_traceability.md](requirements_traceability.md) | Historical customer requirements and unresolved interpretations |

Study-specific numerical conclusions belong in saved result reports, not in these
method documents. See [results/README.md](../results/README.md) for current data.

## Code navigation and compatibility

## Entry points

| Entry point under `simulations/` | Purpose |
|---|---|
| `runWaterRobustness.m` | New bounded burst/reflection sensitivity run; separate from legacy free-field studies |
| `runWaterOperating.m` | Prespecified clean-gate atlas and source-level operating curves using fixed DAS |
| `runWaterOptimization.m` | Prespecified development search followed by frozen held-out staged comparisons |
| `runWaterAdaptive.m` | Separate 64-channel, 1 kHz multisnapshot adaptive-processing benchmark |
| `runBaseline.m` | Noiseless arrival-delay reference |
| `runDetectionPerformanceStudy.m` | Three detectors, independent calibration/evaluation, ROC and power accounting |
| `runDesignComparison.m` | Planar geometry/count comparison with checkpoints |
| `runArrayComparison.m` | Opt-in joint 3D comparison smoke with per-condition checkpoints |
| `openArrayComparisonApp.m` | Launch configuration/results app without running a study |
| `runArrayComparisonAppVerification` | Bounded native app execution, resume, exports and scientific-reference audit |
| `runCustomerAcceptanceBaseline.m` | Historical requirements benchmark; public name/schema retained |
| `runDescriptiveVerification.m` | Reporting correctness and reproducible bounded studies |
| `runRefactorVerification.m` | Capture/compare numerical references |
| `runPowerAccountingVerification.m` | Analytical component-power checks and planar regression |
| `runStackedGeometryVerification.m` | Geometry checks, planar regression and restricted stacked study |
| `regenerateDescriptiveFigures.m` | Export saved descriptive smoke studies without new simulation |

## Shared source functions

- Geometry: `generateConfiguredArrayGeometry`, planar generators,
  `generateStackedCircularArray`, `validateArrayDiameter`,
  `validateCylindricalConstraints` and `calculateGeometryMetrics`.
- Simulation: `generateNarrowbandSource`, `propagatePointSourceFreeField`,
  `addIndependentSensorNoise`, `createPressureObservation` and
  `generateDetectionObservation`.
- Processing: `extractFrequencyComponent`, `createPlaneWaveSteering`,
  `selectSteeringWeights` and `applySteeringWeights` share explicit normalization.
  `evaluateDetectionStatistic` and `estimateAzimuthDelayAndSum` remain distinct.
- Metrics: `calculateBinomialRate`, `summarizeErrorDistribution`,
  `summarizeDescriptivePerformance`, `measureObservationPower` and
  `summarizePowerAccounting`.
- Studies: `runDetectionStudy`, `runDesignStudy` and `runCustomerBenchmark`
  calculate data. Writers export saved results and delegate to plot functions.

## Saved data and compatibility

```matlab
addpath("src");
exportSavedStudyResults("results/descriptive_detection/smoke/detection_study_results.mat", ...
    "detection", "results/my_reexport");
```

The optional third argument changes only the export location. MAT files lacking
the descriptive schema require explicit migration; they are not silently rewritten.
Public signatures, legacy geometry semantics and compatibility result fields are
retained. `minimumSnr` remains an in-memory legacy field, not a main scientific report.
Power accounting applies to detection and the new 3D comparison path. Existing
stacked detection studies remain azimuth-only; `runArrayComparisonStudy` uses
joint azimuth/elevation processing and includes resumable checkpoints.

The cleanup reference audit found every top-level `src/*.m` function referenced by
code, tests or documented entry points. No public source function was deleted based
on age or low caller count. Source code and numerical settings were unchanged.
See [validation and archives](validation.md#archives-and-restoration) for the
reference inventory, cleanup evidence and restoration instructions.
