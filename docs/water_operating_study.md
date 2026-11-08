# Burst timing and source-level operating study

This opt-in workflow addresses two questions without changing the saved earlier
studies: how burst/gate timing interacts with reflections, and how detection and
localization change with source level. It uses the nominal 64-sensor cylindrical
and tapered geometries, a pure 1 kHz source, a common 5-degree scan and fixed DAS.
No algorithm, burst or gate is selected using these evaluation outcomes.

## Timing atlas

The bounded atlas crosses 1/5/20 ms single-burst lengths, 0.5/1/2/5/10/20 ms gates,
0.1/2 ms offsets after the direct array-center arrival, two geometries and five
conditions. The conditions are direct sound at 1 m, controlled echoes at 1 m with
2/10 ms extra delay and pressure ratio 0.5, and first-order tank images with
source ranges 0.5/1.4 m. Each condition includes four azimuths (37/127/217/307 deg)
and three elevations (-60/0/60 deg). Thus different source positions yield
different tank reflection delays. The tank center remains [7.5,5,1.5] m in the
hypothetical 15 x 10 x 3 m tank; other physical assumptions remain inherited.

The 360 cases produce 4320 direction rows. Every gate is half-open and contains
round(fs*T) actual samples. Delays remain fractional seconds. Diagnostic columns
record actual cycles, direct support, reflected support, echo-only samples,
no-signal samples, projected direct/reflection powers, and available common clean
time. A sample is clean only when the direct burst is active on EVERY sensor and
no reflection is active on ANY sensor. A fully clean gate requires every sample
to meet that definition. This separates a short clean gate from a quiet gate
after the source has stopped, or an echo-only gate.

For direct-channel delays d_i and burst B, the all-channel direct interval is
[max(d_i), min(d_i)+B). Before the earliest reflected arrival r, its clean part
ends at min(min(d_i)+B,r). `cleanPrefixOverlap_s` intersects that interval with
the analysis gate. `cleanAllSensorSampleFraction` additionally checks sample
activity directly, including the possibility that a reflection has ended.

Timing is relative to the KNOWN direct center arrival. This is an oracle-timing
sensitivity study, not a blind onset detector or proof that the timing can be
estimated at weak levels. The source has a known carrier and fixed phase zero;
uncertain phase/onset, motion and source bandwidth are not sampled here.

## Source-level sweeps

The bounded operating plan crosses 5/20 ms bursts, 1/5/20 ms gates, the early
0.1 ms offset, both geometries, all five conditions and two independent noise
replicates: 120 recording cases. Each case evaluates seven source-reference SNR
values [-45,-35,-25,-15,-5,5,15] dB, giving 840 summary rows. Every case has
512 H0 threshold-calibration records, 1024 separate evaluation H0 records and
384 H1 trials (32 at each prescribed direction).

The broadband time-domain noise RMS stays fixed at 10^(15/20) Pa in these
synthetic units. To request reference SNR s, source RMS pressure at 1 m is
noiseRms*10^(s/20). Clean direct AND reflected coefficients scale by the same
factor; the noise does not scale. This defines a source-reference SNR at 1 m,
not received direct SNR after range loss, total multipath SNR, projected-bin SNR
or a calibrated hardware SPL. The configured amplitude is a model normalization.

Each case has separate calibration-H0, evaluation-H0 and H1-noise streams. The
same H1 noise realization and H0 data are reused across levels within a case,
making the level curves paired. Different case/replicate streams are disjoint.
Pfa and the raw threshold therefore remain constant across levels in one case.
Thresholds are recalibrated for each different gate, rather than applying a
long-window threshold to a short-window statistic.

DAS uses maximum scanned power in Pa^2. Subcycle/noninteger-cycle gates use the
existing exact mean-removed rectangular projection and its full real/imaginary
noise covariance; no proper-complex covariance likelihood is assumed. These
gates can lose signal or distort the nominal tone response through finite pulse
support, mean removal and negative-frequency leakage. They are not declared
accurate merely because they exclude echoes.

## Metrics and operating brackets

Each source level reports Pd, measured Pfa, physical angular mean/p95 error,
both-axis success (azimuth AND elevation <=15 deg) and joint detection plus
both-axis success. Pooled metrics refer to the prespecified equal mixture of
directions. Localization-only rates include all H1 trials, even undetected ones.
Conditional per-replicate Wilson intervals are saved for rates. Those intervals
do not include threshold-estimation, model, population or multiple-comparison
uncertainty and are approximations for the finite stratified direction mixture.

Declared operating targets are Pd lower95 >=0.90, joint lower95 >=0.80 and
Pfa upper95 <=0.10, at nominal calibration Pfa=0.05. The 0.10 validation ceiling
is an explicit finite-sample acceptance budget, not a changed nominal target.
Every noise replicate must pass all three. A sustained crossing must pass at
that and every higher tested level; nonmonotonic patterns are flagged.

`operating_limits.csv` records one of:

- `bracketed-on-tested-grid`: lower and upper adjacent tested SNRs around the
  first sustained pass. This is an observed grid bracket, not an interpolated
  physical threshold or a confidence interval for a threshold.
- `met-at-lowest-tested-level`: upper tested level only; lower bound unknown.
- `not-demonstrated-on-tested-grid`: no demonstrated operating limit. A strong
  but mislocalized echo must not be called a usable detection limit.

Limits are per fixed condition/gate/burst/geometry. The workflow does not select
the best gate afterward and label its performance independently validated.

## Run and inspect

```matlab
addpath("src","config");
cfg=waterOperatingConfig("bounded");
atlasPlan=createWaterOperatingPlan(cfg,"atlas");
sweepPlan=createWaterOperatingPlan(cfg,"sweep");
study=runWaterOperatingStudy(cfg,"results/water_operating/my_fresh_run");
plotWaterOperatingStudy(study);
```

`simulations/runWaterOperating.m` previews counts and creates a timestamped output
directory. Source/config text and hashes, MATLAB/platform/products/Git metadata,
prespecified plans, clean path coefficients, noise matrices, trial results and
seeds are saved. Resume rejects incompatible source/config or identities.
`gate_timing_atlas.csv`, `operating_summary.csv`, `operating_limits.csv` and
`completed_water_operating.mat` are the consolidated outputs. Figures show the
longest burst and earliest offset for readability; full tables retain EVERY
prespecified case. Figure bands are min/max across noise replicates, not pooled
confidence intervals. The optional research profile is larger and not automatic.

This does not add measured waterproofed sensor data, tube/casing response, full
tank reverberation, unknown-carrier search, automatic echo rejection, source
range estimation or a calibrated absolute minimum detectable SPL.

## Completed bounded run and source snapshots

The November 7 bounded run is summarized in [water_operating_findings.md](water_operating_findings.md).
Its scientific source snapshot precedes a plotting-only contrast/style/alignment
change. Because the strict resume hash includes plot files, re-export the saved
completed MAT to reproduce figures and use a fresh directory for new numerical
runs. Figure export provenance records the numeric plan hash and updated plot
source. This does not change the stored trials or operating brackets.
