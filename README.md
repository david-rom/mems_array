# MATLAB MEMS microphone-array simulation

This project compares ideal microphone arrays for acoustic detection and direction
estimation, with horizontal legacy studies and an opt-in 3D comparison. Legacy
studies use synthetic narrowband sources, spherical free-field propagation and
independent Gaussian noise. A separate sensitivity study adds controlled echoes,
first-order tank images and channel/noise imperfections. These simulations do not
validate physical leak, microphone, electronics, enclosure, tank or well performance.

## Latest saved snapshot - November 8, 2026

The [latest snapshot release](https://github.com/david-rom/mems_array/releases/tag/snapshot-2026-11-08) preserves the reflection, frozen-method
optimization and burst/source-level operating studies, with complete saved runs
and SHA-256 manifests. Code, tests, method notes, compact CSV results and figures
are available in the repository. MAT datasets/checkpoints are release assets.

- [Robustness report](docs/reports/water_robustness/README.md) (historical prototype comparison)
- [Optimization report](docs/reports/water_optimization/README.md) (complete Fourier correction and frozen comparisons)
- [Operating report](docs/reports/water_operating/README.md) (burst/gate timing and fixed-noise level sweeps)
- [Latest progress presentation](docs/presentations/README.md)

All results remain simulated under documented assumptions. The November 8
snapshot did not include MVDR or MUSIC. The separate [adaptive processing
extension](docs/water_adaptive_study.md) now adds multisnapshot MVDR, Capon,
MUSIC and combined processing with frozen development tuning. Broadband passive
processing and matched-field localization remain proposed work.

## Start here

- [Documentation index](docs/README.md): methods, assumptions and configuration.
- [Results index](results/README.md): current studies, reference data and archives.
- [Code navigation](docs/README.md#entry-points): entry points and shared functions.
- [Verification](docs/validation.md): executed checks and remaining limits.
- [Roadmap](docs/roadmap.md): elevation processing, helix and realistic recordings.

## November 2026 water studies and saved results

The [water observation report](docs/reports/water_observation/README.md) includes
the latest illustrated PDF, standalone LaTeX, full-precision main/stress density
and duration tables, and original provenance. The implemented additions include
sensor-count comparisons, ring-count sweeps, hydrophone-recording inspection,
nominal-water stack/helix comparisons, packing extensions and the stationary
1 kHz observation-time study. See the corresponding method notes under `docs/`.

The [November 5 snapshot release](https://github.com/david-rom/mems_array/releases/tag/snapshot-2026-11-05)
preserves generated study data and checkpoint archives from the separate report
workspace. These remain synthetic free-field studies. Differential beamforming,
tank/tube reflections and spatial Fourier processing are future work, not part
of this snapshot.
## Opt-in burst and reflection study

The new [water robustness study](docs/water_robustness_study.md) adds timed
bursts, controlled echoes, first-order tank image paths, channel imperfections,
correlated noise, first-order differential processing, ring Fourier processing
and a matched tapered-ring candidate. It is separate from the archived studies.
See [initial bounded results](docs/water_robustness_initial_results.md) and their
limitations. The tank depth, boundary response and hardware errors are hypothetical.

## Development-only method tuning

The [method optimization workflow](docs/water_optimization_study.md) checks the
complete eight-channel Fourier basis, tunes mode/noise settings and constrained
differential designs on development cases, freezes them, and evaluates untouched
staged cases. See the [held-out findings](docs/water_optimization_findings.md).
This is separate from the original prototype comparison and its LaTeX report.

## Burst timing and source-level operating curves

The [operating study](docs/water_operating_study.md) adds an all-sensor clean-gate
atlas and fixed-noise source-amplitude sweeps for pure 1 kHz localization. It
reports detection, false alarms, angular error, joint success and conservative
observed operating brackets. See the [bounded findings](docs/water_operating_findings.md). Timing is relative to known direct arrival and
hardware/tank parameters remain hypothetical. Run
`simulations/runWaterOperating.m` for a new bounded experiment.

## Run studies

Run from the repository root in MATLAB:

```matlab
run("simulations/runBaseline.m")                 % noiseless propagation reference
run("simulations/runDetectionPerformanceStudy.m") % detection smoke study
run("simulations/runDesignComparison.m")         % bounded planar design matrix
run("simulations/runArrayComparison.m")          % resumable joint 3D comparison smoke
run("simulations/openArrayComparisonApp.m")      % configure/run/view; no automatic study
```

The [MATLAB study app](docs/array_comparison_app.md) provides small/medium/custom
settings, workload preview, Run/Resume/Stop, configuration JSON save/load, a
sortable/filterable master direction table, separate pooled summaries and matched
comparison charts. New comparison runs also export `master_comparison.csv`,
`pooled_comparison.csv` and a self-contained offline `dashboard.html`.

Detection compares multichannel energy, unsteered target-frequency energy and
beamformed target-frequency power, using separate calibration H0, evaluation H0
and evaluation H1 records. New runs also measure clean/noise powers, finite-record
cross terms, output SNR and gain against explicit references. See
[detection](docs/detection_study.md) and [power accounting](docs/power_accounting.md).

The design study compares linear, circular and two-ring planar layouts with
4/8/16/32/64 sensors at 100 Hz/1 kHz/10 kHz/60 kHz and -10/0/+10 dB input SNR.
It supports versioned per-design checkpoints. See [design study](docs/design_study.md).

Stacked circular arrays are opt-in for detection studies. Ring allocation, radial
diameter and axial height are explicit. Propagation uses 3D distances, but the
processor scans horizontal azimuth only. See [stacked arrays](docs/stacked_circular_arrays.md).

The separate [3D comparison study](docs/array_comparison_3d.md) estimates azimuth
and elevation jointly, exports zenith and total angular error, and compares planar
circular/multiple-ring and aligned/staggered stacks with matched count and radial
diameter. It retains both hemispheres, planar sign ambiguity, independent H0
calibration/evaluation and per-condition resumable checkpoints. Existing studies
retain their horizontal behavior. Start with the smoke matrix before expanding.

Scientific reports include Pd/Pfa confidence intervals, all-trial and
detection-conditioned localization distributions, timing, baseline differences,
adjacent-count changes and traceable extrema. Designs receive no acceptance
labels. See [reporting definitions](docs/descriptive_reporting.md).

## Reproduce verification and export

```matlab
checks = runtests("tests", IncludeSubfolders=true);
assertSuccess(checks);
addpath("simulations");
runStackedGeometryVerification
```

Other supported audits are `runDescriptiveVerification`,
`runPowerAccountingVerification` and `runRefactorVerification("compare")`.
The latter audits require retained saved references listed in the results index.
`regenerateDescriptiveFigures.m` and `exportSavedStudyResults` regenerate saved
descriptive outputs without simulation. `runCustomerAcceptanceBaseline.m` remains
a historical requirements-oriented benchmark with its public name/schema intact.

## Environment and structure

Targets MATLAB R2022b or newer; execution has been verified on R2026a, not across
releases. Detection and baseline paths use base MATLAB. The design study requires
DSP System Toolbox for Farrow fractional delay. Execution is serial.

`config/` stores settings, `src/` reusable functions, `simulations/` entry points,
`tests/` correctness safeguards, `docs/` methods, and `results/` generated outputs.
Configurations, seeds, MATLAB/platform metadata and Git state accompany studies.
Keep saved results distinct from new runs; full current research matrices remain
unexecuted. Older studies and duplicate audit exports were archived during cleanup;
see the [cleanup record](docs/validation.md#archives-and-restoration).

## Shared snapshot and saved data

This private repository contains code, documentation and representative figures.
Download the [snapshot release](https://github.com/david-rom/mems_array/releases/tag/snapshot-2026-10-02) for the complete current results,
required regression references and historical cleanup archives. Extract
`mems_array_results_2026-10-02.zip` into the repository root: its `results/`
directory restores the saved tables, MAT files, figures and compact verification
records. SHA-256 inventories and a publication manifest accompany the release.
The snapshot was generated before publication; its original metadata is retained.

![Stacked circular array](results/stacked_geometry/staggered/geometry_stacked-circular_16.png)

![Detection probability](results/stacked_geometry/azimuth_only_smoke/descriptive_detection_stacked-circular_10000Hz.png)

![Azimuth localization](results/stacked_geometry/azimuth_only_smoke/descriptive_localization_stacked-circular_10000Hz.png)

### Compare stacked-ring count and total microphones

The app's **ring-sweep** preset varies total microphone count and stack ring
count independently at fixed radial diameter and total stack height. It retains
single-ring/concentric planar references and aligned/staggered stacks. Results,
filters and charts keep ring counts separate. See
[ring-count sweep instructions](docs/array_comparison_app.md#total-microphones-versus-stacked-ring-count).
Run `simulations/runArrayRingSweep.m` for the small scripted baseline; use a new
output folder for the updated checkpoint format.
