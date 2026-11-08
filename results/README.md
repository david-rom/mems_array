# Results index

Results are simulated, not measured. Inspect the saved configuration and report
before interpreting figures. Retained studies keep their original dates/settings.

| Folder | Evidence |
|---|---|
| `display_validation` | Benchtop/Detection/All columns UI update: 94 passing tests, 117-file Analyzer review, saved small-study native/HTML previews and zero/missing/tiny-value/export QA; no larger study |
| `array_comparison_3d/ring_sweep_v2` | 48-block total-count/ring-count verification; N=16/32/64, stack K=2/4/8, fixed stack envelope; preliminary maps/CSV/dashboard, not a design-selection result |
| `array_comparison_3d/smoke` | Joint azimuth/elevation comparison: four layouts, N=8, 1/10 kHz, two SNR points, both hemispheres; resumable MAT blocks, consolidated CSV/report and two vector PDFs |
| `array_comparison_3d/clean_reproduction` | Fresh-process exact scientific reproduction of the small 3D matrix, excluding timing; no additional independent research observations |
| `array_comparison_3d/validation` | 86 passing checks, Analyzer/reproduction evidence and maximum component-power residual |
| `array_comparison_3d/app_validation` | 93 passing checks, 115-file Analyzer review, native app/configuration/Stop tests, browser/CSV checks; `study_complete` is the 16-block app validation with 192 direction rows and 48 separate pooled rows |
| `stacked_geometry/aligned`, `staggered`, `uneven` | Geometry reports, coordinates, allocation, spacings and PNG/PDF figures |
| `stacked_geometry/azimuth_only_smoke` | N=16 horizontal detection/localization, ROC and power reports at two SNR points |
| `stacked_geometry/azimuth_only_smoke/reconstructed_components` | Sixteen exact seed reconstructions, samples, phasors/weights and waveform figures |
| `power_accounting/smoke` | Circular N=4/8 clean/noise powers, cross terms, SNR/gain, tables and plots |
| `descriptive_design/reporting_smoke` | Bounded planar design/reporting run; full current matrix remains unexecuted |
| `descriptive_detection/smoke` | Earlier descriptive detection run, needed by saved-figure regeneration |
| `refactor_validation` | Required `reference.mat` and `after.mat` only |
| `cleanup_validation` | Essential archive inventories, final software-check CSVs/log and integrity evidence |

## Required files and reconstruction

- `refactor_validation/reference.mat`: `runRefactorVerification("compare")` input.
- `refactor_validation/after.mat`: `runPowerAccountingVerification` input.
- `power_accounting/smoke/detection_study_results.mat`: planar reference for
  `runStackedGeometryVerification`.
- The detection/design descriptive smoke MAT files: inputs for
  `regenerateDescriptiveFigures.m`.
- [reconstruct_components.m](stacked_geometry/reconstruct_components.m): retained
  exact-seed reconstruction script, relocated without changing its bytes.

Reconstruction execution recreates saved raw component files and figures; inspect
the reconstruction README before regenerating them. It is not a new experiment.

## Archives and future runs

Older verification folders and customer benchmark outputs were archived before
removal. Full historical design/detection studies and duplicate source snapshots
are in the first cleanup archive. Both locations and restoration instructions are
in [validation.md](../docs/validation.md#archives-and-restoration).

Verification/customer entry points retain their original output directory defaults
and recreate those folders when run. Historical saved paths and metadata were
not rewritten. Use separate output locations when retaining a new study.

Download the [complete results snapshot](https://github.com/david-rom/mems_array/releases/tag/snapshot-2026-10-02) and extract its `results/` directory into the project root to restore all listed data and reference files. The repository itself includes only this index, the reconstruction script and three representative figures.

## Water robustness sensitivity runs (November 2026)

`water_robustness/smoke_validated_20261105` holds the 24-condition pure 1 kHz run;
`water_robustness/high-frequency_validated_20261105` holds the separate 16-condition
10/60 kHz check. Both include three methods, checkpoints, trial/H0 statistics,
source snapshots, exact path timing, modal diagnostics, CSV tables and figures.
The earlier initial smoke directories preserve pre-final validation runs.
See [interpretation](../docs/water_robustness_initial_results.md). All are local
ignored generated outputs, not included in the pre-implementation GitHub snapshot.

## Frozen method tuning (November 6, 2026)

`water_optimization/bounded_20261106` preserves 8 development datasets, 35 search
candidates, frozen per-geometry/frequency selections and 48 held-out staged cases.
It includes data/result checkpoints, source/config snapshots, 288 method rows,
paired/direction tables, complete-basis equivalence records, an original-settings
60 kHz replay, audited summaries and vector/raster figures. These generated data
remain local and ignored. See [findings](../docs/water_optimization_findings.md).

## Water burst timing and operating curves

`water_operating/` contains opt-in single-burst timing maps and fixed-noise
source-level sweeps. Each run saves the prespecified plans, source/config
snapshot, raw projected coefficients/noise, trials, timing atlas, operating
summary and observed grid brackets. The assumptions and metric definitions are
in [water_operating_study.md](../docs/water_operating_study.md).
