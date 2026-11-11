# Adaptive-processing progress — November 10, 2026

The new multisnapshot workflow implements regularized MVDR, Capon scanning,
noise-whitened MUSIC with declared and MDL-estimated source counts, gated MVDR,
MUSIC-directed MVDR and Fourier-mode MVDR. Comparators include full-window and
gated DAS, complete Fourier processing and the existing constrained differential
design. Archived experiments and source files remain unchanged.

## Executed comparison

The bounded run uses the existing 64-channel staggered cylinder at 1 kHz, with
8 or 64 repeated-burst snapshots. It covers direct sound, a second independent
source, strong persistent interference, two coherent-echo conditions, channel
mismatch/correlated noise, and first-order tank images. Each held-out condition
has two device/noise realizations, three true directions and four H1 trials per
direction. These are 28 held-out datasets, 308 method/case summaries and 23,408
method/trial rows. Each matched dataset has 32 calibration H0 and 64 evaluation H0
records. The bounded results are descriptive; these counts do not support broad
hardware or population-level superiority claims.

Eight separate development datasets determine loading and modal order using
angular error alone. Parameters are frozen on disk before held-out generation.
Training, calibration, H0 and H1 streams are disjoint. All methods share the same
recordings. Known-timing gates are distinct from blind timing estimation, and
declared source counts are explicitly distinguished from MDL estimates. Declared
counts remain identical on H0/H1; target presence is never supplied as a label.

## What the results support

* **No broad MVDR/MUSIC advantage was demonstrated.** Averaged equally across
  the prescribed cases, full-window DAS has 36.76-degree mean angular loss and
  28.3% joint detection/localization success. MVDR has 36.76 degrees and 27.7%;
  declared-count MUSIC has 35.99 degrees and 27.4%. Individual conditions and
  metrics differ; this is not evidence that these algorithms can never help.
* **Timing matters more than adaptive weighting in this run.** Gated DAS has
  30.95-degree mean angular loss and 42.0% joint success; gated MVDR has
  30.87 degrees and 42.3%. Both help several reflection cases, but gating can
  reduce performance in direct sound. The matched gated control prevents
  attributing a timing benefit to MVDR.
* **Fourier processing does not create information.** Complete Fourier scanning
  reproduces DAS. Unit tests verify complete Fourier MVDR equals sensor MVDR
  at identical loading. Development selected a truncated modal candidate for
  the reported Fourier-MVDR comparison; it did not deliver a broad gain.
* **Multiple-source identity and coherent multipath remain unresolved.** The
  strongest estimated peak can be the secondary source or reflection. MUSIC
  peak-coverage diagnostics are separate from primary-direction success.
  MDL with fewer snapshots than channels is rank-limited. Coherent echoes do
  not supply independent signal-subspace dimensions.

At 1 kHz the wavelength is 1.48 m, much larger than the 42.926 mm diameter and
100 mm height. More elaborate processing does not remove the information and
robustness limitations of that small aperture. Narrow pseudospectrum peaks alone
are not evidence of better detection or usable output SNR.

## Verification and limits

The existing 164 tests passed in the full regression run. All 15 final adaptive
tests pass, and Code Analyzer reports zero findings for the extension. Tests cover
white-noise MVDR/DAS equivalence, interference suppression, unitary Fourier
equivalence, two independent noiseless sources, coherent-source rank loss, zero-
source MDL, nested-gate covariance, private random streams, partition isolation,
source-count labeling, freezing order and portable relative output paths.

The final artifact audit checks rates against trial rows, paired Fourier scores,
stream uniqueness, frozen-before-evaluation timestamps, source hashes and direct
MVDR/Capon equations. Raw component powers use the same mixture-selected weights;
standalone MUSIC has no output SNR. The source snapshot and SHA-256 manifest are
saved with the data. No additional toolbox was installed.

Only the bounded profile was executed. Geometry smoothing compatibility is checked
for nominal and perturbed positions; smoothing itself is not implemented. Source
identity tracking, automatic timing, broadband processing, measured channel
responses, complete reverberation and tube/casing physics remain future work.

Recommended next steps: expand independent replicates and threshold calibration;
diagnose low-frequency interference failures and covariance loading; investigate
source identity and geometry-compatible smoothing as separate experiments; then
validate with measured channel/tank recordings. Further algorithm complexity
should be justified by matched-case gains rather than assumed superiority.

## Saved evidence

Canonical run: `results/water_adaptive/bounded_20261110_complete/`.

* [Halliburton progress report](../results/water_adaptive/bounded_20261110_complete/halliburton_progress.md)
* [Per-case metrics and intervals](../results/water_adaptive/bounded_20261110_complete/summary.csv)
* [Paired trial records](../results/water_adaptive/bounded_20261110_complete/trials.csv)
* [Frozen settings](../results/water_adaptive/bounded_20261110_complete/frozen.csv)
* [Methods and reproduction](water_adaptive_study.md)
* [Verification record](verification/water_adaptive_20261110/README.md)

MAT recordings, configuration, metadata, source snapshot and audit results are
retained locally in the canonical run. Generated results follow the repository's
existing Git-ignore policy; retaining these files locally does not publish them.
