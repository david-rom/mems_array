# Joint 3D array comparison

This opt-in study compares ideal synthetic free-field observations. It adds no
toolbox dependency and leaves existing azimuth-only functions, configurations,
result schemas and reference data unchanged. It does not model hardware, casing,
enclosures, correlated ambient noise or realistic leak sources.

## Entry point and canonical settings

From the repository root:

```matlab
run("simulations/runArrayComparison.m")
```

`config/arrayComparisonConfig.m` is the canonical configuration. Smoke compares
circular, planar multiple-ring, aligned stacks and staggered stacks at N=8,
1/10 kHz, SNR -30/-15 dB, azimuth 37/127 degrees and elevation -30/+30 degrees.
Each block has 40 independent calibration H0, 40 evaluation H0 and four H1
trials per source direction: 16 blocks, 640 calibration observations, 640 H0
evaluation observations and 256 H1 observations. Three detectors reuse each
observation; detector/channel table rows are not additional independent trials.
The joint scan is 15 degrees in azimuth/elevation, with one direction per pole.
Source angles are intentionally off the scan's azimuth grid.

Both planar layouts and stacks use radial envelope diameter 42.926 mm. Stack
height is 30 mm with two rings. Counts and radial envelope are matched, while
axial height and 3D aperture vary. These are hypothetical study settings, not
optimized designs or measured dimensions. Legacy pairwise-diameter semantics
are unchanged; actual radial diameter, height, aperture, wavelength and scalar
spacing/wavelength diagnostics accompany every summary. These diagnostics do
not constitute a complete 3D aliasing test. Stack allocations and ordering use
the existing generator and constraints.

All lengths use SI units internally. +z is up; azimuth is counterclockwise from
+x toward +y. Elevation is above the x-y plane. Zenith = 90 - elevation:
0 degrees at +z, 90 horizontal, 180 at -z. Azimuth error is undefined at a pole.

## Processing and statistical interpretation

Synthetic pressure uses existing spherical free-field propagation with continuous
delays. Scans use plane-wave phase steering. Detection projects at the known
source tone; separate localization selects the strongest non-DC aggregate-power
FFT bin and maximizes normalized coherence on the joint azimuth/elevation grid.
Both use rectangular windows and existing extraction/normalization conventions.
Observation duration is max(20 ms, five cycles/frequency), rounded to samples.
The inherited nominal input SNR refers to source pressure at 1 m.

Each geometry/total-count/ring-count/frequency/SNR block independently calibrates its detectors.
Calibration includes the full joint scan maximum, and evaluation observations
never set their own thresholds. Separate private mt19937ar streams use disjoint
seed ranges across datasets, directions and blocks. Each H1 observation uses
the same signal/noise realization for all detectors. Cross-configuration seeds
are unpaired; report differences descriptively, without paired uncertainty claims.

H0 is simulated once per block and its Pfa estimate is repeated in each direction
summary. Do not sum these repeated H0 counts or combine pooled rows with their
direction rows. At nominal Pfa=0.05, smoke has only two expected evaluation false
alarms; it validates workflow, not precise tail probabilities. Full defaults have
500 H0 trials, giving 25 expected alarms at that operating point. Pd/Pfa intervals
are Wilson intervals within the ideal model.

Planar sensors cannot distinguish mirrored source directions above and below
their plane. Each trial and summary flags this geometry ambiguity. First scan
maximum wins, so grid ordering can choose a sign when responses tie. Reported
vertical and spherical errors retain the resulting error. Mirror-equivalent
error is an additional diagnostic only. Stacked layouts can retain other
narrowband/aliasing ambiguities; no unique-localization guarantee is implied.
Total angular separation uses atan2 of unit-vector cross magnitude and dot
product, stable near zero and 180 degrees. Signed and absolute vertical errors,
azimuth error, true/estimated elevation/zenith and dominant-bin processing are
retained or reproducible from the saved seeds/configuration.

All-H1 and detection-conditioned median/p95 localization errors are separate.
Finite/missing counts accompany each distribution. SNR/gain distributions use
all H1 observations. The practical noisy-selected target-frequency weights are
applied identically to clean signal, noise and mixture. Power CSV retains
component powers/cross terms and reconciliation residuals. The fixed reference
microphone is channel 1 by default. Gain compares the same bandwidth; multichannel
energy uses full-record mean-square powers, while target methods use peak-phasor
power. Gain versus unsteered target is undefined for the full-record statistic.
Medians and p95 are trial summaries, not confidence intervals or acceptance targets.

## Checkpoints, bulk runs and exports

The [MATLAB study app](array_comparison_app.md) provides configuration controls,
JSON save/load, workload previews, Run/Resume/Stop, matched charts and a master
direction table. It invokes this same runner with optional UI progress/cancellation
callbacks. These callbacks are not scientific configuration or seed inputs.

Each completed geometry/count/frequency/SNR block is atomically promoted from a
temporary MAT file to its checkpoint. Resume validates the scientific
configuration, block identity, algorithm version and exact source/config text.
Changing scientific settings or source requires a new output directory;
incompatible or incomplete checkpoints raise an error. Output/figure and resume
preferences do not change the scientific key. A checkpoint retains original
MATLAB/platform/toolbox/Git provenance and runtime. Unfinished blocks rerun from
their deterministic seeds. Scheduling remains serial; no Parallel Computing
Toolbox is required. Progress gives a measured rough ETA, not a runtime guarantee.

Outputs under `results/array_comparison_3d/smoke` include a full MAT result,
checkpoint MAT files, calibration/trial/power/summary/execution CSVs, a combined
Markdown report and vector PDFs by count/frequency. CSV summaries retain every
source direction and pooled source mixture. PDFs show beamformed Pd with Wilson
intervals and all-H1 median vertical/total error and gain. Reused block timing
belongs to its original run; invocation time is recorded separately. Block time
includes generation, calibration, evaluation, localization and power accounting,
excluding metadata capture/export. Detector timing excludes shared localization.

Current exports additionally include `master_comparison.csv` (direction-specific
rows only), `pooled_comparison.csv` (fixed direction-mixture rows only) and an
offline `dashboard.html` with filters, sortable tables, charts and full-precision
filtered CSV download. Table units remain SI/degrees/dB; UI stack dimensions use
millimetres explicitly. Rounded display formatting does not change stored values.

Source snapshots remain strict and include all `src/*.m` and `config/*.m` text.
This app implementation therefore invalidates earlier checkpoints for resuming
new execution. Existing MAT results remain readable and were not overwritten.
Use a new output directory for current-source studies; the app defaults to
`results/array_comparison_3d/app_small`, separate from historical smoke results.

To regenerate reports/figures without simulation:

```matlab
addpath("src");
saved = load("results/array_comparison_3d/smoke/array_comparison.mat", "results");
writeArrayComparisonOutputs(saved.results);
```

After smoke validation and runtime review, explicitly select a larger matrix:

```matlab
addpath("config", "src");
cfg = arrayComparisonConfig("full");
cfg.output.directory = fullfile("results", "array_comparison_3d", "my_full_run");
results = runArrayComparisonStudy(cfg);
```

The full default has 576 blocks and 1,152,000 H1 observations, plus 288,000
calibration and 288,000 evaluation H0 observations. It is expensive, stores full
trial/component data and has not been executed. Choose a bounded subset first;
automatic smoke execution never launches the full matrix.

## Verification

`tests/TestArrayComparison3D.m` checks angle/pole conventions, known 3D plane
waves in both hemispheres, planar mirror ambiguity, exact horizontal legacy
agreement, matched geometry, disjoint calibration/H0/H1 seeds, component-power
reconciliation, checkpoint reuse, partial resume and incompatible settings.
Execution evidence and limitations are recorded in [validation.md](validation.md).

## Ring-count sweeps

`cfg.comparison.numRings` accepts one ring count or a unique row vector of
integers >=2. `cfg.array.sensorCounts` always counts total microphones, not
microphones per ring. `createArrayComparisonBlockIdentities` builds the exact
manifest used by both preview and execution; planar reference layouts run once
per count while stacks span the Cartesian product of total count and ring count.
For a vector, pass a scalar ring count as the fourth argument to
`createComparisonGeometry`. Each geometry and result block carries `ringCount`.

Within stacked layouts the radial envelope and configured total height are fixed;
ring spacing is height/(K-1), and circumferential sensor populations change.
Planar references have zero height. This does not hold 3D pairwise aperture,
minimum spacing, power or cost fixed, and does not model physical microphone
package clearances. It introduces no propagation-model or beamforming change.
Use independent trials and sufficiently dense directions before interpreting
any optimum or diminishing-return threshold.

The version `array-comparison-3d-v2-ring-sweep` adds ring count to checkpoint and
export identities. Use a new output directory; historical scalar-ring result
files remain readable through the table builder's explicit legacy fallback.
