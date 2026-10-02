# Results index

Results are simulated, not measured. Inspect the saved configuration and report
before interpreting figures. Retained studies keep their original dates/settings.

| Folder | Evidence |
|---|---|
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
