# Development-only tuning and held-out method comparisons

This opt-in study implements the four follow-up checks after the first water
robustness report. It preserves the original simulations and their saved values.
Pure 1 kHz remains the localization benchmark. The bounded 60 kHz cases are
separate frequency checks, never additional information supplied to a 1 kHz
estimate. Weak-signal 100 Hz localization remains a practical design limitation.

Optimization here means a small, prespecified search over accuracy/robustness
settings. It does not mean a global optimum, optimization on test outcomes, or
speculative runtime refactoring. Runtime uses matrix operations and bounded
batches; no new toolbox is required.

## Protocol: develop, freeze, then evaluate

1. Declare candidate modes, covariance loadings, gradient ridges and white-noise
   gain floors, along with the source directions, scenarios, counts and seeds.
2. Evaluate candidates only on development cases. The declared objective is mean
   physical angular error, equally weighted over development scenarios, device
   realizations and prescribed directions.
3. Select separately for each geometry and carrier frequency. Among settings
   within 0.05 degree of the minimum development error, prefer the larger minimum
   white-noise gain, then the prespecified candidate ordering.
4. Save `frozen_selection.mat` and CSV before generating any held-out recording.
5. Evaluate the frozen settings on different true directions, private noise
   streams and device IDs. Do not revise the selected settings from these results.

The evaluation may estimate the current background covariance from independent
noise-only records. That is a declared operating feature, not hyperparameter
tuning: mode count, covariance loading, gradient regularization and gain floor
remain frozen. The processor API receives nominal geometry, the candidate and
noise-only fit data. It receives no clean source coefficients, true directions,
actual hardware responses or signal-present labels.

`selectWaterOptimizationCandidate` has no test-data argument. Configuration
checks reject overlap in development/evaluation true directions, hardware IDs,
noise seed ranges and device seed values. Source/config hashes reject incompatible
resume. Evaluation records must have creation timestamps after the frozen selection.

The choice to retain original behavior is available: complete Fourier modes,
isotropic covariance (no correlation adaptation), and a differential gain floor
equal to the N-channel delay-and-sum limit. A method is not forced to become more
complicated merely to appear different.

## The four changes

### 1. Complete ring Fourier basis, including the eighth mode

`createWaterRingTransform` uses unitary-row normalization `1/sqrt(M)`. For an
eight-sensor ring, its complete mode set is `[-4,-3,-2,-1,0,1,2,3]`. The angular
Nyquist mode appears once. This differs from the earlier symmetric order-1
prototype and avoids silently dropping the eighth channel.

For complete T, `T'*T = I`, so recordings reconstruct as `T'*(T*y)`. With weights
converted consistently, complete Fourier delay-and-sum scanning must reproduce
the sensor-space response. This is checked on the actual even eight-sensor rings
and on random data at 1, 10 and 60 kHz. Complete covariance-weighted Fourier
scanning is also checked against sensor-space covariance-weighted matching.

The old transform used `1/M` for its separate exploratory modal diagnostics;
that historical normalization and results are not changed. Do not combine modal
power values from these two differently normalized studies without conversion.

### 2. Frequency-dependent mode selection and noise-aware matching

Candidates retain symmetric orders 0, 1, 2 or 3, or the complete eight-mode set.
The chosen mode set is frozen separately for each frequency and geometry.
It is selected from development accuracy, not from a rule that assumes higher
orders always help or that low orders are sufficient at every frequency.

An independent noise-only sample covariance is centered across observations.
Regularization uses

```
R_loaded = (R_sample + lambda * trace(R_sample)/N * I)/(1 + lambda)
```

with lambda in `[0.05, 0.5, Inf]`; Inf explicitly selects an isotropic covariance.
The loaded sensor covariance is transformed into the retained feature space.
No signal-present covariance is used, avoiding source contamination of the
background model in this experiment.

If b(u) is the predicted feature response and z the observed feature vector,
the scan uses the noise-normalized matched score

```
abs(b(u)' * inv(R) * z)^2 / (b(u)' * inv(R) * b(u))
```

The implementation solves linear systems rather than explicitly inverting R.
This accounts for both signal sensitivity and noise uncertainty. It differs
from simply selecting the largest distortionless output power, which can favor
directions with higher output-noise variance. Its score is dimensionless; the
raw reference score is in Pa^2. Each detector has its own independent calibration,
so raw statistics must not be compared numerically across score definitions.

A `sensor-whitened` method is included to distinguish benefits of covariance
weighting from benefits of mode truncation. If complete Fourier and sensor-space
whitening give equivalent results, that is expected and not extra information
created by a transform.

These complex covariance likelihood calculations currently require integer-cycle
analysis windows. The validator rejects noninteger cycles rather than silently
claiming optimality without an augmented real/imaginary covariance treatment.

### 3. Explicit differential noise constraints and gradient uncertainty

`differential-tuned` retains the affine first-order fit, but searches ridges
`[1e-5, 1e-3, 0.1]` and minimum WNG floors `[0, 6, 12, 10*log10(N)]` dB.
The floor is enforced at every steering direction, not only on average.

Let w_D be the distortionless delay-and-sum weights and w_G the normalized
gradient weights. The processor uses

```
w = w_D + alpha * (w_G - w_D),  0 <= alpha <= 1
```

Since both have unity response to the same nominal steering vector, their
difference is orthogonal to w_D. Therefore

```
norm(w)^2 = 1/N + alpha^2 * norm(w_G - w_D)^2
```

This gives a direct bound on alpha for the chosen WNG floor. The largest floor
recovers delay and sum exactly. If development selects this option, the result
must be reported as retaining the reference, not as an improvement created by
differential processing. Direction-dependent gradient fractions and achieved
gain floors are saved.

`gradient-likelihood` is a separate variant. It estimates four affine pressure/
gradient features using generalized least squares, propagates their covariance,
and matches their exact nominal transformed responses with the noise-normalized
score. It does not assume horizontal and vertical gradient estimates have equal
uncertainty. An invertible change of those four feature coordinates cancels in
proper covariance matching; therefore its fit ridge is fixed rather than exposed
as a misleading redundant optimization parameter. A regression verifies that
invariance. Covariance loading is still selected from development data.

Both gradient families retain the declared `k*max(norm(r)) <= 0.5` small-aperture
screen. At 60 kHz they are marked `eligible=false`, with NaN accuracy rates and
zero evaluated H1 count. They are not silently replaced by delay and sum or
ranked as high-frequency failures. The 0.5 rad bound is an engineering screening
assumption, not a universal theorem. Developing another high-frequency gradient
representation is outside this study.

### 4. Finer scanning, more trials and separate physical stages

The bounded profile scans a 5-degree grid instead of the earlier 15-degree grid.
All methods use the same grid. More candidate directions reduce grid-induced
quantization; they do not create physical spatial information or guarantee a
5-degree error. True source directions remain off the scan grid in the bounded
evaluation.

Development uses azimuths 22/112/202/292 degrees and elevations -65/0/65 degrees,
with 16 H1 trials per direction. It contains a matched plane-wave white-noise
case and a point-source mildly mismatched/correlated case. Only one development
device realization is used in the bounded profile.

Held-out evaluation uses azimuths 37/127/217/307 degrees, elevations -75/0/75
degrees, 64 H1 trials per direction, and two different device IDs. Each condition
has 256 independent noise-fit observations, 256 independent threshold-calibration
H0 observations, 512 independent evaluation H0 observations, and 768 H1 trials.
The noiseless control instead contains exactly zero noise and has infinite
input SNR, explicitly recorded in its summary.

Physical stages are:

1. Matched plane wave, noiseless: isolates grid, sign and processor bias.
2. Matched plane wave, independent noise: isolates noise behavior.
3. Spherical point source, independent noise: introduces propagation/steering mismatch.
4. Point source with hypothetical channel errors and correlated noise.
5. Point source plus the controlled echo.
6. Direct plus six first-order tank images.

The last three are separate stress cases relative to the preceding controls,
not a cumulative sequence in which every later stage contains every earlier
imperfection. Echo/tank stages use nominal hardware unless their configuration
explicitly says otherwise. Cases use separate recording seeds; algorithms within
each case use identical recordings. Geometry changes retain maximum diameter,
height and sensor count.

## Execute or preview

```matlab
addpath("src","config");
cfg = waterOptimizationConfig("bounded");
preview = validateWaterOptimizationConfig(cfg)
study = runWaterOptimizationStudy(cfg,"results/water_optimization/my_fresh_run");
plotWaterOptimizationStudy(study);
```

`simulations/runWaterOptimization.m` uses a fresh timestamped directory. The
bounded profile has 8 development datasets, 35 prespecified candidates, 48
held-out datasets, and 6 comparison methods. Gradient methods are ineligible
at the high-frequency check. Selection is separate for the two geometries and
two carrier frequencies. `research` adds 10 kHz, finer 2-degree scanning, more
noise observations, more trials and more hardware realizations; it is opt-in.

## What the outputs support

`prespecified_candidates.csv` documents the search. Development case and aggregate
tables retain every candidate's score, including ineligible records. The frozen
selection documents selected candidate IDs and timing. Dataset MAT files preserve
noise-fit/H0/H1 coefficients, hardware errors, paths, labels and independent seeds.
Held-out result MAT files retain trials and calibrated detection statistics.

CSV outputs include held-out summaries/directions, paired same-trial differences
against delay and sum, and complete-basis equivalence checks. Near-axis errors,
physical angular errors, both-axis/joint success, Pd/Pfa and conditional Wilson
bounds remain separate. Plots average the per-device metrics and show the range
across devices; those bars are not pooled binomial confidence intervals.

Noiseless plane-wave maxima can have exact grid ties. The full-basis invariant
is the entire scanning response and maximum statistic to floating precision;
an equivalent tied index can change after numerical basis conversion. Ordinary
unique-maximum test cases also verify identical selected directions.

The finite development search can still overfit its limited simulated cases.
The held-out run measures generalization only to the declared directions, seeds,
devices and scenarios. Pointwise intervals do not include threshold-estimation,
hardware-population, model or multiple-comparison uncertainty. Selecting a method
after inspecting held-out results would require another untouched evaluation set.

Tank depth/coefficient values, waterproofing responses and error distributions
remain hypothetical. This study does not add tube/casing physics, full tank
reverberation, automatic echo removal, calibrated minimum SPL, source-distance
estimation or measured submerged sensor validation. The earlier LaTeX report
remains a historical report of the original prototype comparisons.
