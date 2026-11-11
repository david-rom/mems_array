# Multisnapshot adaptive processing

This additive workflow preserves all archived robustness, optimization and
operating studies. Base MATLAB only; MATLAB R2022b or newer. It evaluates the
existing 64-channel, 42.926 mm diameter, 100 mm height staggered array at 1 kHz,
with nominal water sound speed 1480 m/s. Research also includes tapered rings.
All geometry, tank boundaries, channel errors and source models remain
hypothetical. No hardware, well, casing or full reverberation validation is implied.

```matlab
addpath("src","config");
cfg = waterAdaptiveConfig("bounded"); % smoke for wiring, research is expensive
validateWaterAdaptiveConfig(cfg);
study = runWaterAdaptiveStudy(cfg,"results/water_adaptive/my_fresh_run");
```

## Record model and covariance

Each record contains N channels by K nonoverlapping repeated-burst snapshots.
Full windows are 5 ms and nested early gates 1 ms, starting 0.1 ms after the known
direct-center arrival; burst period is 40 ms. Carrier frequency, timing and
period are known. The full and gate windows each have integer samples and
integer carrier cycles. Direct/echo coefficients reuse the analytic fractional-
delay real waveform and peak-phasor extraction in `projectWaterBurst`. Repeated
bursts have identical phase because the repetition period is an integer number
of cycles. Noise is independent between bursts. Burst amplitude and gate duration
are fixed, so larger K means more acquisition time and signal energy.

Full/gated noise projections share samples in distribution: full projection is
the sample-count-weighted sum of gate and remaining-window projections. Both
subwindows contain integer cycles, giving exact circular complex Gaussian noise
for the existing target-bin extractor. Ambient common/diffuse covariance and
hardware target-frequency response follow the existing noise assumptions.
Independent self-noise is added after the response. A continuous narrowband
independent source/interferer has proper complex Gaussian burst coefficients,
shared between the full and gate windows and independent between snapshots.
Persistent interference is present in training, H0 and H1; H0 means the TARGET
is absent. A separate independent-second-source case adds an equal-reference-
RMS source only to H1 and excludes it from nuisance fitting. Its Gaussian
snapshot coefficients are shared between full/gated windows. Persistent INR is
specified relative to time-domain background noise power, not filtered noise.
This scalar-coefficient interferer is a narrowband statistical sensitivity model,
not a broadband or fully simulated second-source waveform.

Covariance is the **uncentered** second moment `X*X'/K`. Mean subtraction would
erase a deterministic phase-continuous source. Nuisance-only training is separate
from calibration H0, evaluation H0 and H1, with private reproducible streams.
Device IDs, noise seed ranges and true directions are disjoint across development
and evaluation. Training sample count is separately configurable from K.
Truth covariances are saved only for diagnostics and never used by a processor.

## Methods and normalization

All new weights use the Hermitian convention `W'*X`; old transposed weights are
conjugated explicitly when reused. Steering is the same nominal plane-wave
manifold as before; point-source/tank data therefore include model mismatch.

* DAS and complete Fourier scan average snapshot output powers (Pa^2). The
  constrained differential baseline reuses the existing ridge design and 12 dB
  WNG floor at 1 kHz. This is a declared baseline, not newly optimized differential
  tuning or a replay of the archived observation-duration experiment.
* MVDR fits nuisance covariance with trace-scaled diagonal loading and scans mean
  output power divided by fitted nuisance variance (dimensionless). It overlaps
  the earlier sensor-whitened likelihood principle; the new contribution is a
  shared multisnapshot framework, explicit MVDR outputs and combined methods.
* Capon loads each record's MIXTURE covariance and scans
  `1/(a'*Rxx^-1*a)/2` (Pa^2). Background interference can dominate the largest
  peak. It is distinct from noise-trained MVDR; mixture-trained beamforming is
  also often called MPDR. No explicit matrix inverse is formed.
* MUSIC whitens with the independently fitted loaded nuisance covariance, then
  eigendecomposes the uncentered whitened mixture covariance. Its normalized
  inverse noise-subspace projection is dimensionless, not acoustic output power.
  Declared source-scene arrival count and MDL are separate methods. Persistent
  nuisance already represented in the whitening covariance is excluded from
  the declared count; the second H1 source and coherent target echoes are included.
  The declared
  count is identical on H0/H1; it does not reveal target presence. Coherent
  arrivals do not generally provide independent signal-subspace dimensions.
  MDL may return zero, producing no direction and score zero. K<N MDL is an
  intentionally difficult rank-deficient case, not a trustworthy source counter.
* Gated MVDR uses early-gate training and observations. Gated DAS is the matched-
  window control; gains over full-window DAS alone do not establish a benefit
  from adaptive weighting. Gates are fixed a priori,
  not selected from true reflection times. Their clean fractions are diagnostics.
* MUSIC-directed MVDR chooses the strongest declared-count MUSIC peak, then uses
  noise-trained MVDR at that direction. It never chooses the peak closest to
  truth. A fixed 30-degree peak-exclusion radius is diagnostic, not resolution
  guaranteed by the array. Target/nuisance peak coverage is reported separately.
* Fourier MVDR loads sensor covariance before modal projection. With the complete
  unitary ring basis it must equal sensor MVDR at identical loading. Reduced
  modes trade information and variance; no extra gain is assumed from a transform.

## Frozen comparison and detection

Development selects loading, and Fourier MVDR mode order, using equally weighted
mean physical angular error across its matched cases. Missing directions cost
180 degrees. Exact ties use the prespecified candidate order. Candidates never
use held-out performance. `frozen.mat` is saved before any evaluation data exists.

All methods receive the same full/gated recordings. Each frozen method has its own
independent H0 calibration threshold, followed by held-out H0 and H1. Detection
uses the method's declared score, so thresholds are not numerically comparable.
The threshold is sorted calibration rank `ceil((n+1)*(1-Pfa))`, with strict `>`;
if that rank exceeds n the threshold is infinite. Thus very small smoke runs can
have no detections by construction. MUSIC detection from pseudospectrum maxima
is experimental and can fail despite an accurate direction. No universal
cross-method acoustic detection equivalence is claimed.

Localization success means total 3D angular separation <=15 degrees, regardless
of detection. Joint success requires both. Reported mean/p95 angular loss assigns
180 degrees to no-direction cases; valid-only median is separately labeled.
Per-case Wilson intervals are conditional binomial intervals. Devices and stages
are finite sensitivity realizations, not a measured population. Summary report
averages matched case rates descriptively, without pooled significance claims.

Component powers use the exact weights selected from the noisy mixture. Output
SNR means direct-component power/background-plus-independent-interferer power;
direct-path SINR also treats coherent echoes as nuisance, including their cross
terms with background. Pure MUSIC has no beamformed output: its SNR/SINR is NaN.
Reported runtime separates training fit and scans; it excludes data generation,
calibration scans and disk I/O, so it is not total wall-clock study runtime.

## Spatial smoothing and limitations

Geometry diagnostics check translated ring layouts. Aligned cylinders allow
one-ring axial translations; alternating staggered cylinders allow two-ring
translations. Tapered rings generally fail because their radii vary. No generic
ULA smoothing is applied to these 3D arrays. A subsequent smoothing experiment
must validate manifold invariance and compare the reduced aperture explicitly.
Source identity with multiple peaks, blind arrival timing, broadband signals,
nonstationary covariance and measured-channel transfer remain unresolved.

Run outputs include configuration, MATLAB/platform/toolbox/Git metadata, exact
source copies and SHA-256 hashes, frozen candidates, all development scores,
recordings and component truth, trials, per-case uncertainty and metrics, and a
Halliburton-ready Markdown report. Fresh directories are required; progress CSVs
and datasets survive interruption, but automatic resume is not implemented.

Primary method references:

* [MathWorks MVDR overview](https://www.mathworks.com/help/phased/ug/beamforming-concepts.html)
* [MVDR training and loading](https://www.mathworks.com/help/phased/ref/phased.mvdrbeamformer-system-object.html)
* [MUSIC and coherent-source smoothing](https://www.mathworks.com/help/phased/ug/music-super-resolution-doa-estimation.html)
* [MDL source-count estimation](https://www.mathworks.com/help/phased/ref/mdltest.html)

These references explain methods; this implementation uses base MATLAB and does
not require the Phased Array System Toolbox.
