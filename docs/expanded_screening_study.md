# Expanded array screening with separate main and stress tests

```matlab
addpath("config","src");
directory = fullfile("results","expanded_screening", ...
    string(datetime("now","Format","yyyyMMdd_HHmmss_SSS")));
study = runExpandedScreeningStudy(directory);
```

Prespecified matrix:

- Linear, circular, planar multiple-ring, stacked aligned and stacked staggered.
- 8, 16, 32 and 64 sensors.
- 100 Hz; 1, 5, 10, 20, 40 and 60 kHz.
- Main input SNR: -25, -20, -15, -10, 0 and +10 dB.
- Separate stress input SNR: -35 and -30 dB.
- Common 50 ms observation, 192 kHz sampling, existing ideal air/free-field model.
- Known-tone delay-and-sum detection and joint azimuth/elevation localization.
- 1,000 independent calibration H0, 1,000 evaluation H0 and 1,200 H1 observations per
  condition (100 at each of 12 source directions). Nominal false-alarm rate .05;
  95% Wilson intervals. Source azimuths 37/127/217/307 degrees and elevations
  -30/0/+30 degrees; scan grid 5 degrees, including both hemispheres.

There are 840 main conditions and 280 stress conditions: 1,120 total and
3,584,000 projected observations. Seeds are disjoint across conditions and
datasets. These are primary-method design comparisons, not a detector-algorithm
comparison; older multi-detector and unknown-frequency workflows remain available.
The matrix is screening, not a measured operating requirement or hardware approval.

## Why the frequency-domain implementation is equivalent here

The original known-tone detector and localizer use only the mean-removed
rectangular target-frequency projection, with peak phasor normalization 2/M.
The prescribed frequencies all occupy exact non-DC, non-Nyquist bins of the
same M=9600-sample record. For time noise with independent N(0,sigma^2) samples,
orthogonality of the sine/cosine basis gives independent Gaussian real and
imaginary projection components, each with variance 2*sigma^2/M. Subtracting
the record mean does not change these bins.

The screening engine samples that sufficient-statistic distribution directly.
It preserves the exact existing clean-waveform generation, free-field point
source propagation/interpolation/cropping, extraction, geometry and steering.
For a given projected observation, its scan statistic, selected direction and
shared signal/noise-component power calculation match the existing waveform
known-tone method. It does not reproduce the original waveform RNG realizations;
dataset seeds and trial draw indices specify the new projected observations.
This is not a replacement for time-domain waveform studies in general.

This acceleration is restricted to integer-cycle known tones and independent
Gaussian noise. Validation rejects dominant-bin selection, nonintegral tones
and unsupported noise. It does not model colored/correlated noise, broadband
energy detection, unknown-frequency selection, hydrophone waveforms, microphone
response or electronics. Those require the existing waveform methods or a
separately validated model. Runtime is simulation cost, not hardware processing time.

## Outputs and interpretation

Main and stress folders have independent summary tables, direction tables,
adjacent-count changes and PDF/PNG comparison graphs. There are 77 main and
49 stress figure pairs. Primary plots show Pd/Pfa with Wilson intervals and
all-H1 total-angular median/p95 errors. Confidence bounds do not describe
physical-model uncertainty; median/p95 are distribution statistics, not CIs.
Differences between counts remain descriptive and unpaired. No poor result is
dropped or relabeled as a successful design.

The common geometry folder preserves coordinates/channel order, ring
populations/phases and spacing summaries. Linear ringCount=0 indicates no
rings. Linear direction ambiguities and planar elevation-sign ambiguity remain.
`noise_free_reference.csv` separates geometry/scan/model limits from noisy
performance. The outer radial envelope remains 42.926 mm; two-ring stacks
remain 30 mm high. Spacing, 3D aperture, cost and electrical power are not fixed.

Every condition has an auditable checkpoint containing thresholds, calibration
statistics, evaluation trials, component powers and seed/trial indices.
`prespecified_plan.mat` retains configurations, source snapshot/hash and software
metadata. Resume the same command with the same directory; changed scientific
settings or source require a fresh directory. Complete-condition tables are
written only after all conditions finish.

The measured hydrophone recording does not identify clean signal/background or
true direction, so it has not been used to choose operating SNRs or validate
this air model. No casing, enclosure, validated underwater/well propagation,
microphone tolerances or hardware acceptance criteria are introduced.

Validation includes exact agreement of projected scans with existing waveform
processing, analytical Gaussian-projection variance, clean plane waves in both
hemispheres, complete main/stress separation, seed independence, geometry,
power reconciliation and deterministic checkpoint reuse:
`runtests("tests/TestExpandedScreening.m")`.
