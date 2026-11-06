# MATLAB MEMS microphone-array simulation

This project compares ideal microphone arrays for acoustic detection and direction
estimation, with horizontal legacy studies and an opt-in 3D comparison. It uses synthetic narrowband sources, spherical free-field
propagation and independent Gaussian noise. It does not use k-Wave or validate
physical leak, microphone, electronics, enclosure, tank or well performance.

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
