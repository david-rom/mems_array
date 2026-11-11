# Adaptive-processing verification — November 10, 2026

Executed with base MATLAB R2026a Update 5. No additional toolbox dependency.

* The full regression run passed 178 tests: 164 existing tests plus the initial
  14 adaptive tests. A fifteenth adaptive test was then added for independent-
  source/background isolation. After final labeling and portable-path fixes,
  all 15 installed adaptive tests passed again. Existing source functions were
  unchanged; the full existing suite was not repeated after those isolated fixes.
* Code Analyzer found zero issues across the extension. The final changed runner
  and test class were checked again after the portable-path regression fix.
* The bounded comparison completed from the installed project: 8 development and
  28 evaluation datasets, 11 methods, 308 summary rows and 23,408 H0/H1 trial rows.
* Artifact auditing passed: rates reconstructed from trial events, joint-event
  containment, MUSIC output-power NaNs, constant declared H0/H1 source-count
  assumptions, 144 distinct role seeds, freezing before held-out generation,
  and all 206 source SHA-256 hashes matching installed source files.
* Maximum relative complete-Fourier/DAS score difference was 1.8603e-15; selected
  directions were identical. Separate MVDR and Capon equations reproduced the
  saved first held-out record's selected direction and scan statistic.
* `git diff --check` passed. Earlier archived result directories were untouched.

The canonical result directory is
`results/water_adaptive/bounded_20261110_complete/`. Configuration, MATLAB/platform/
toolbox/Git metadata, frozen parameters, streams, exact source copies and matched
recordings are saved there. `independent_audit.mat` records the artifact checks.

Evidence retained here:

* `regression.log` and `regression.mat`: complete regression execution.
* `final_validation.log`: final focused tests, analyzer and bounded execution.
* `independent_audit.log` and `auditWaterAdaptiveResults.m`: independent equations
  and saved-artifact checks. The audit accepts explicit project/result paths.

The larger research profile, measured hardware/tank validation, automatic arrival
detection and actual spatial smoothing were not run or claimed. Two devices,
three held-out directions and small calibration counts bound the interpretation.

## GitHub upload check - November 10, 2026

Before upload, all 15 adaptive tests passed again in a fresh MATLAB batch session.
Code Analyzer found zero findings in the selected adaptive, snapshot, MUSIC,
MVDR and spatial-smoothing source files. See `github_upload_validation.log`.
This upload check did not rerun the full legacy suite or retune the experiment.

The complete canonical adaptive result folder (253 files) is preserved in the
[November 10 release](https://github.com/david-rom/mems_array/releases/tag/snapshot-2026-11-10).
The archive includes per-file SHA-256 hashes; a separate asset hashes the archive.
Earlier release assets and archived experiments remain available.
