# Verification status

These records concern software arithmetic, geometry and reproducibility under the
ideal model. They do not establish physical microphone, leak, enclosure, casing,
pressure, temperature or electronics performance.

## Benchtop display verification

The display-only update is validated on R2026a against saved small-study
results, with no larger study launched. The full 94-test suite includes
Benchtop/Detection/All columns, default beamformed filtering, exact numeric
exports, zero/NaN/tiny chart labels and empty versus unavailable selections.
Code Analyzer reviewed 117 MATLAB files with zero findings. Native and offline
viewer previews and test evidence are retained in `results/display_validation`.
Browser QA covers all-column CSV from Benchtop mode, zero/missing/tiny values,
decimal keys, pooled N/A, 360px layout, and no external requests or JS errors.
Scientific runners, saved results and checkpoint validation are unchanged.
Source-fingerprint changes still prevent older checkpoints from resuming;
load their MAT results for inspection and export. Existing exported HTML
snapshots require re-export to receive the new display.

## Previous app implementation verification

On October 8, 2026, the MATLAB study app implementation passed the full 93-check
repository suite on R2026a, with no failures or incomplete checks, including a
final full-suite rerun after the decimal filter precision correction.
Final Code Analyzer review covered 115 MATLAB files with zero findings.
Tests covered safe numeric/range parsing, exact configuration JSON round-trips,
workload previews without execution, native app Run/Resume, GUI filtering,
scientific table fidelity, CSV/HTML payload integrity, duplicate-row rejection,
progress/cancellation, exact decimal GUI filter/chart keys, and a real MATLAB
timer callback to the app Stop control.

The final app-driven small comparison completed 16 blocks in
`results/array_comparison_3d/app_validation/study_complete`: 192 master direction rows
and 48 separate pooled rows. All 16 checkpoints reused on Resume with identical
trial tables. Scientific trial fields (excluding detector timing), calibration
statistics and component-power tables exactly matched the retained pre-app smoke
reference. UI progress callbacks therefore did not change the verified scientific
results. Existing saved smoke data and legacy azimuth-only functions were not
modified. Earlier layout-validation runs are retained under `study` and
`study_final`, `study_ui` and `study_release`; they repeat the same deterministic
observations, not additional
independent research evidence.

Native app layout, workload preview and dark-theme charts were visually inspected
with fixed Run/Resume/Stop controls.
The self-contained HTML viewer was tested in a headless Edge browser at desktop
and 360px widths, in light/dark appearance: 192/48 payload rows, exact-condition
filters, header sorting, metric changes and filtered CSV download passed, with
no JavaScript errors or external requests. All 316 finite numeric values in the
four-row downloaded CSV matched the embedded result values exactly. Display
rounding does not alter exports. Browser checks are development QA, not a
runtime dependency of the viewer or MATLAB app.

Evidence: `results/array_comparison_3d/app_validation/tests.csv`,
`software_checks.mat`, `final_focused_checks.mat`, `verification.mat`,
`settings.json`, `browser_checks.md`, native/browser preview images and the final
`study_complete` exports.
MATLAB releases other than R2026a remain unverified. Stop operates between
observations; long individual operations or export phases can delay response.
The full research matrix remains unexecuted. See [app instructions](array_comparison_app.md).

## Previous 3D processing verification

On October 8, 2026, MATLAB R2026a passed all 86 repository correctness checks
(77 existing and nine new 3D comparison checks), with zero failures or incomplete
checks. Final Code Analyzer review covered 100 MATLAB files with zero findings.
The 16-block comparison smoke completed at N=8, 1/10 kHz, SNR -30/-15 dB and
azimuth 37/127 degrees at elevation -30/+30 degrees. It generated consolidated
MAT/CSV/report outputs and two vector PDF comparisons; final export contrast
was visually checked. It used 640 calibration H0, 640 evaluation H0 and 256 H1
observations. Smoke false-alarm resolution is coarse and is not a research-grade
performance claim.

A fresh MATLAB process exactly reproduced scientific trial fields, calibration
statistics, summary fields and component-power tables, excluding timing. A
subsequent current-source run reused all 16 checkpoints and retained identical
trial tables. Maximum component-power reconciliation residual was
1.6704415628510105e-12 Pa^2. The final smoke's original block runtimes summed to
9.700 s on this machine, excluding metadata capture and export; this is not a
full-matrix runtime prediction. Unit tests also covered partial resume, changed
scientific settings, changed source snapshots, incomplete checkpoints and disjoint
dataset/block seed ranges. The previous azimuth-only functions and reference
data were not modified. The full 576-block matrix remains unexecuted.

Evidence: `results/array_comparison_3d/validation/tests.csv`, `verification.mat`
and `reproduction.mat`; primary smoke in `results/array_comparison_3d/smoke`,
fresh-process reproduction in `results/array_comparison_3d/clean_reproduction`.
See [3D methods and reproduction commands](array_comparison_3d.md).

## Previous completed verification

Under MATLAB R2026a on October 2, 2026, all 77 repository correctness checks and
11 focused stacked-geometry checks completed with no failures or incomplete checks.
Final Code Analyzer review of source/configuration/tests/simulations had zero
findings. Planar detector statistics, operating results and component-power tables
exactly reproduced the saved power-accounting reference, excluding timing.

Geometry checks covered centering, count, uniqueness, allocation, ordering,
independent cylinder constraints, height/separation equivalence, spacing,
collisions, planar/axial limiting cases, legacy coordinates and tall-array cropping.
Aligned, staggered and uneven stacks have 42.926 mm radial diameter and 30 mm
height. Their maximum 3D pair distances are respectively 52.370234638,
51.696325892 and 52.370234638 mm. The uneven example allocates 4/3/3 microphones.
Coordinate/spacing tables and dimensioned equal-scale figures are retained.

The restricted stacked study uses 16 sensors, 10 kHz, source range 1 m, four
azimuths, SNR -35/-20 dB, and per condition 20 calibration H0, 20 evaluation H0
and eight H1 records. It is not a matched planar/stacked performance comparison.
At -35 dB, beamformed detection was 8/8 but median azimuth error was 85 degrees;
at -20 dB it was 8/8 with median error 1 degree. All conditions remain published.
Sixteen H1 records reconstructed from saved seeds exactly reproduced their powers
and noisy-selected weights; sample CSVs and component MAT data are retained.

## Earlier verification milestones

| Stage | Software checks | Numerical evidence |
|---|---:|---|
| Detection, September 30 | 41 | Independent H0/H1 smoke workflow; modified-file Analyzer review |
| Descriptive reporting, October 1 | 49 | Repeatable detection tables; 180 H1 + 180 H0 design reporting smoke |
| Shared processing, October 1 | 59 | Bounded detection/design/customer scientific fields exactly matched pre-refactor references |
| Power accounting, October 2 | 66 | Analytical component checks, same-weight processing and repeatable powers/gains/extrema |
| Stacked geometry, October 2 | 77 | Exact planar regression, new geometry cases and restricted stacked workflow |

The power-accounting smoke has 480 independent H1 observations, represented by
6,720 channel/method rows (not 6,720 independent trials). It uses circular N=4/8,
10 kHz and SNR -35:5:-10 dB. Each condition has 100 calibration H0, 100 evaluation
H0 and 40 H1 records. Maximum absolute mixture-power reconciliation residual was
5.60240742686346e-12 Pa^2 (N=4, channel 4, -35 dB, direction 307 degrees,
observation 16, seed 75743). Cross terms remain explicit. At -35 dB, mean beam
gain relative to the target-frequency reference was 0.164 dB for N=4 and 0.814 dB
for N=8; both mean confidence intervals included zero. Unfavorable trials remain.

Historical full-matrix interpretations and duplicate audit exports are archived.
Core reference MAT files and all current study data remain as listed in
[the results index](../results/README.md). Older software evidence is archived;
compact final cleanup records remain in `results/cleanup_validation`.
The original detailed verification documents are preserved in the cleanup archive.

## Reproduce checks and limits

```matlab
checks = runtests("tests", IncludeSubfolders=true);
assertSuccess(checks);
addpath("simulations");
runStackedGeometryVerification
```

Standalone unit tests do not require old exports. Full audit entry points require
the retained references listed in the results index. Full current research matrices
and other MATLAB releases remain unexecuted. Probability intervals describe
Monte Carlo uncertainty within the assumed model. Small H0/H1 samples, horizontal
steering and ideal sources/noise limit performance conclusions. Hardware/recording
validation and realistic environments remain roadmap work. Joint elevation
estimation is now available in the separate opt-in 3D comparison path.

Cleanup-specific checks and restoration instructions are recorded below and in
`results/cleanup_validation/`; they do not constitute a new performance experiment.
The post-cleanup suite repeated all 77 checks with zero failures/incomplete checks;
Analyzer review of 85 MATLAB files found zero issues. Hash verification confirmed
software and retained pre-existing numerical outputs were unchanged.

## Archives and restoration

The second cleanup merged code navigation into `docs/README.md`, cleanup records
into this page, and Decision 0001 into `assumptions.md`. Original rationale and
backup/restoration details were retained. External links to the three removed
document paths must use these merged pages instead.

Archive: [mems_array_before_simplification.zip](<https://github.com/david-rom/mems_array/releases/download/snapshot-2026-10-02/mems_array_before_simplification.zip>).
This verified archive contains the complete pre-simplification docs, source,
configurations, tests, entry points and saved results, including existing user
changes. File hashes are in `results/cleanup_validation/backup_sha256.csv`.

Older `descriptive_verification`, `power_accounting_validation`,
`stacked_geometry_validation` and `customer_acceptance` outputs are archived.
`refactor_validation` retains only `reference.mat` and `after.mat`, required by
the refactor/power-accounting verification entry points. All current study data
remain. The reconstruction script moved byte-for-byte to
[`results/stacked_geometry/reconstruct_components.m`](../results/stacked_geometry/reconstruct_components.m);
its project-root calculation still works because the directory depth is unchanged.

Verification entry points still create their original audit/output directories
when run. Their defaults, algorithms and settings were not changed. Archived
customer benchmark results may be regenerated by its retained public entry point.

Extract either archive to a separate directory, inspect it, then restore selected
project-relative paths without overwriting newer work. This second archive contains
the first cleanup's audit records; the first archive below contains the older
historical studies and original source snapshots. Do not rewrite saved metadata
or configuration paths to make historical runs appear current.

`cleanup_validation` retains essential inventories, final correctness/Analyzer CSVs,
the final verification log and hash-integrity evidence. Its removal manifest has
an archive column so first- and second-cleanup files can be located independently.

### Second cleanup verification

The simplification archived 59 original files (38.19 MiB uncompressed) before
removing or merging them. Four old result folders were removed; the two required
refactor MAT files and every current study file remain. The required reconstruction
script was relocated without changing its bytes or effective project root.

All 77 software correctness checks completed with zero failures or incomplete
checks. Code Analyzer reviewed 85 MATLAB files with zero findings. SHA-256 checks
confirmed all 85 software files and 223 retained pre-existing result files were
unchanged, plus the relocated reconstruction script. All 45 local documentation
links and eight section anchors resolved; five required saved references remained.
No performance experiments were regenerated by this cleanup.

`results/cleanup_validation` now contains seven essential files: removal/archive
inventory, backup hashes, unchanged-software hashes, integrity JSON, software-check
CSV, Analyzer CSV and final verification log. The previous larger audit folder is
preserved in the second archive. Existing user changes remain in place and archived.

### Earlier cleanup record retained verbatim in substance

The following record describes the first cleanup, before the second consolidation.
Its detailed audit files and launch diagnostic are preserved in the second archive;
file paths mentioned in that historical record refer to their original locations.

## First cleanup record — October 2, 2026

The working docs/results tree was cleaned after a complete verified backup.
Existing user changes, model assumptions, configurations and source functions
were preserved. Historical evidence remains recoverable; no unfavorable data
was selectively removed. The earlier all-data review package also remains intact.

### Archive and restoration

Archive: [mems_array_before_cleanup.zip](<https://github.com/david-rom/mems_array/releases/download/snapshot-2026-10-02/mems_array_before_cleanup.zip>).

It contains the pre-cleanup README, AGENTS, ignore file, docs, source,
configurations, entry points, tests and all saved results. Every archived file
was checked against its pre-cleanup SHA-256 value before removal. The full
inventory is [backup_sha256.csv](<https://github.com/david-rom/mems_array/releases/download/snapshot-2026-10-02/first_cleanup_backup_sha256.csv>).

Extract the ZIP into a separate review directory first. Restore selected paths
to their original project-relative locations without overwriting newer work.
Old scripts referring to removed exports can be used with that extracted tree.

### Removed from the working tree

- Historical `results/design_study` and `results/detection_study` datasets and
  old checkpoints; all conditions preserved in the archive.
- Duplicate refactor design/export directories and before/after source snapshots.
- Superseded batch logs, intermediate Analyzer MAT files and one-off export scripts.
- Three task-specific verification documents consolidated into `validation.md`.

Total: **583 files, 19.14 MiB uncompressed**. The per-file removal
inventory is `results/cleanup_validation/archived_files.csv`.

Current studies, useful customer/baseline results, reconstructed component data,
final checks/logs/provenance and all required regression references remain.
Public source functions and scientific interfaces are unchanged: reference
searches found no top-level source function safe to remove. Evidence is in
`results/cleanup_validation/source_references.csv`.

### Documentation and compatibility

README and method pages now describe current capabilities. Historical numerical
design recommendations and target-based minimum-SNR framing were removed from
active docs. Method/report definitions, units, assumptions and roadmap remain.
Documentation and results indexes identify canonical files and retained references.
Historical configuration paths and hashes are not rewritten. Source snapshots
referenced by retained hashes are now inside the external archive.

The removed verification-document filenames are replaced by `docs/validation.md`;
external links to those old pages require updating. No source API, default output
directory, detector setting, seed, physical assumption or numerical tolerance changed.
Cleanup correctness and Analyzer results are recorded under
`results/cleanup_validation`; software checks are not design acceptance labels.

### Completed cleanup verification

- All 77 correctness checks completed with zero failures or incomplete checks.
- Code Analyzer inspected 85 MATLAB files with zero findings.
- SHA-256 checks confirmed all 85 source/configuration/test/entry-point files
  and all 264 retained pre-existing result files were byte-for-byte unchanged.
- All 44 local documentation links resolved; all five required saved references
  remained available.
- The first MATLAB batch launch encountered an argument-quoting error before
  tests began. The corrected launch completed; `matlab_batch_final.log` is the
  final execution record. `matlab_batch.log` retains the launch diagnostic.

See `results/cleanup_validation/file_integrity_report.json`,
`software_correctness_checks.csv`, `code_analyzer_files.csv`,
`unchanged_software_sha256.csv` and `verification.log` for exact evidence.


### Total microphone / stacked-ring sweep (12 October 2026)

The app and comparison runner now accept independent total microphone and stack
ring-count axes at fixed stack diameter and overall height. Ring count is retained
in block identity, calibration/trial/summary exports, table uniqueness, GUI/HTML
filters and chart labels. Scalar-ring result readback remains supported.

MATLAB R2026a verification: full suite 98 passed, zero failed/incomplete. The four
ring-sweep regression tests passed again after final plotting and entry-point
changes. Code Analyzer reported zero findings over src/config plus the new test
and simulation entry point. Git whitespace checks passed.

An end-to-end 48-block ring-sweep preset completed in a clean MATLAB process:
N=16/32/64, K=2/4/8 for aligned and staggered stacks, plus planar references,
10 kHz and -30/-15 dB. Saved verification results are in
`results/array_comparison_3d/ring_sweep_v2`. Maps were regenerated from the saved
numeric results after correcting white-background label contrast; scientific
values were not altered. The native app loaded the result table successfully.
A separate headless browser check verified eight layout/ring categories at a
fixed count/condition, two rows after selecting K=8, and no page errors.

These are small synthetic free-field workflow runs, not hardware validation or
an array-selection decision. Forty calibration H0, forty evaluation H0 and four
H1 trials per source direction retain coarse false-alarm and tail resolution.
The scripted entry point uses a fresh timestamped folder for subsequent runs;
old checkpoints are not rewritten to match updated source identities.

### Pre-implementation GitHub snapshot (5 November 2026)

The existing project was checked in MATLAB R2026b before publication: all 125
unit/integration tests passed, with no failed or incomplete tests. Code Analyzer
reported zero findings across all MATLAB files directly under src, config,
simulations and tests. Git whitespace checks passed after removing an extra
blank line at the end of requirements_traceability.md. No simulation algorithm
or physical model was changed for publication.

The latest water sensor/duration PDF, standalone LaTeX, four main/stress CSV
summary tables and original report provenance are preserved under
`docs/reports/water_observation/`. Reports, generated data, saved checkpoints,
implementation snapshots and the repository results directory are archived in
the November 5 GitHub release. Its manifest and SHA-256 inventory identify the
assets. Python caches and transient report-rendering directories are excluded.
Source-machine paths in historical provenance are retained, not runtime defaults.

The proposed differential beamforming, tank/tube reflections, spatial Fourier
analysis and tapered-ring comparison have not been implemented in this snapshot.
The agreed future benchmark is localization from a pure 1 kHz signal, with any
multi-frequency localization assessed separately.

### Water robustness extension (5 November 2026)

The separate opt-in waterRobustnessConfig/runWaterRobustnessStudy path adds
explicit gated carriers and fractional arrival times, controlled echoes, six
single-bounce tank image paths, hypothetical fixed hardware errors, projected
correlated noise, a ridge first-order gradient processor, circular ring-mode
processing and matched tapered rings. Legacy source/config entry points and
saved reference numerical results are unchanged. No new toolbox is required.

Final MATLAB R2026b full verification: 141 tests passed, zero failed/incomplete;
Code Analyzer reported zero findings across src/config/simulations/tests.
Sixteen new tests cover analytic phase/amplitude and timing, pre-echo causality,
burst repetition, zero-reflection limits, image distances and surface pressure
sign, noninteger-window noise covariance, correlated-noise limits, private RNG,
existing scan equivalence, differential validity flags, complete Fourier-basis
equivalence, angular modes, poles and compatible/incompatible checkpoint resume.
A normalized 1 kHz channel regression matches the legacy linear-interpolation
reference within its declared interpolation-error bound.

Executed bounded profiles: 24 pure 1 kHz conditions and 16 separate 10/60 kHz
conditions, each with three processing methods and six directions. Audits checked
all 120 method rows, 720 direction rows, condition uniqueness, probability/interval
bounds, joint-rate consistency, checkpoint counts, pre-echo timing and high-frequency
differential validity flags. Saved summary checksums and console logs are under
verification/water_robustness_20261105. Final figures were visually inspected and
use explicit light backgrounds and contrasting labels. Numerical data were not
changed during figure styling.

See water_robustness_study.md for equations, assumptions and entry points, and
water_robustness_initial_results.md for findings. These small synthetic profiles
are not hardware qualification. The 11,070-condition research matrix was previewed
only, not executed. Actual tank depth, boundary and waterproofing response are
unknown; tube/casing and full reverberation remain unmodeled. New work and results
are local and are not included in the earlier pre-implementation GitHub snapshot.

### Frozen method tuning and held-out evaluation (6 November 2026)

The separate waterOptimizationConfig/runWaterOptimizationStudy workflow now
retains the complete even-ring Fourier basis, including the eighth/Nyquist mode;
searches frequency-specific mode sets and covariance loading on development data;
enforces differential WNG floors; and compares covariance-aware gradient features.
It preserves the earlier robustness entry points and saved numerical results.

Final MATLAB R2026b full suite: 156 passed, zero failed/incomplete. Code Analyzer
reported zero findings across source, config, tests and simulations. Fifteen new
checks cover full-basis reconstruction and raw/whitened scan equivalence, Nyquist
retention, every-direction WNG bounds, reference fallbacks, out-of-range exclusion,
plane controls, independent noise/private streams, development-only selection,
partition leakage rejection, sample-rounded cycle validation, gradient-coordinate
invariance and compatible/incompatible pipeline resume.

The completed bounded study has 8 development datasets, 35 candidates and 48
held-out datasets. Its 288 method rows contain 240 eligible rows and 48 explicitly
ineligible high-frequency gradient rows. Settings were frozen before generating
held-out recordings; an independent audit verified timestamps and all four data
stream seeds/counts for every evaluation dataset. Full-basis maximum scan statistics
match the reference to 2.13e-15 or better and selected directions match in all 48
cases. A replay of the original 60 kHz/5 ms cylinder recordings gives 100% both-axis
success with the complete basis versus the original three-mode result of 9.7%,
with every original source/grid/window/noise setting retained.

Output audits, the replay table and final test/freeze/figure logs are preserved
under verification/water_optimization_20261106. Only chart labels/styles changed
following numerical execution; a separate figure-export source checksum records
that cosmetic re-export. The final integer-cycle guard uses rounded sample count;
the completed 50 ms runs satisfy the stricter check and numerical results are
unchanged. As before, conservative all-source hashing requires a fresh scientific
run directory after any code changes; saved MAT files can be replotted directly.

See water_optimization_study.md and water_optimization_findings.md for protocol,
selected settings and held-out findings. The search often retained full modes
and isotropic covariance; no broad differential improvement was established.
The research profile was not run. Measured waterproofing/tank responses, tube
physics, automatic multipath rejection and minimum detectable SPL remain outside
this synthetic comparison. New work and generated results remain local.


## November 7, 2026 - burst timing and fixed-noise operating study

Implemented the opt-in `waterOperatingConfig`, single-burst support diagnostics,
fixed atlas/sweep manifests, saved source/config/seed checkpoints, per-level
metrics, conservative sustained grid brackets, and separate plots. The older
studies and report are unchanged. The bounded run completed 360 timing cases
(4320 direction rows), 120 independently seeded recording cases, 840 level rows
and 60 bracket rows. All 164 MATLAB tests passed, including eight new physics,
noise projection, amplitude-scaling, stream, limit-status and resume checks.
Initial full static analysis found one plot keyword-alignment issue. That was
corrected with explicit figure contrast and line styles; final full Code Analyzer
inspection found zero issues. No numerical processing changed after the run.

Independent CSV audits passed row counts, stream uniqueness, source/noise units,
rate/interval bounds, event containment, fixed H0 behavior across levels and all
bracket statuses. A native audit verified every saved recording case and trial
flags, plus six representative scans reconstructed directly from stored clean
coefficients and noise using explicit DAS weights. Plots were visually reviewed.
The conservative source hash includes plot code; plotting-only revisions require
saved-MAT re-export or a fresh folder for new scientific generation. Numeric and
figure provenance are retained separately.

Logs, audit code and provenance are under `docs/verification/water_operating_20261107/`.
Results are under `results/water_operating/bounded_20261107/`. Limitations: known
carrier/arrival and fixed source phase, nominal channels, hypothetical tank,
first-order images, no tube/full reverberation, and no calibrated absolute SPL
limit. The larger research profile was not run.


## November 8, 2026 - GitHub snapshot verification

Before publishing the latest code, reports, presentations and saved-data
snapshot, the complete MATLAB test suite passed all 164 tests. Full Code
Analyzer inspection reported zero findings. Scientific experiments were not
rerun or retuned for the backup. The numerical archives preserve the saved
source/config snapshots and study seeds. The fresh regression record is under
`docs/verification/github_snapshot_20261108/`.

## November 10, 2026 - Multisnapshot adaptive processing

The 164 existing tests passed in the full regression run; all 15 final adaptive
tests pass separately. Code Analyzer reports zero findings for the extension.
The bounded 64-channel, 1 kHz study completed with 8 development and 28 held-out
datasets and 11 methods. An independent artifact/equation audit passed, including
206 source hashes, disjoint streams, frozen-before-evaluation timestamps and
Fourier/DAS equivalence. See [verification](verification/water_adaptive_20261110/README.md),
[methods](water_adaptive_study.md) and [findings](water_adaptive_findings.md).
The research profile and hardware validation remain unexecuted.
