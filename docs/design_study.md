# Planar design comparison

`simulations/runDesignComparison.m` compares ideal linear, circular and two-ring
concentric planar arrays. Stacked arrays are supported by the configurable
detection study, not by this fixed design matrix.

## Matrix and processing

The default matrix uses 4/8/16/32/64 sensors, 100 Hz/1 kHz/10 kHz/60 kHz,
-10/0/+10 dB input SNR, 12 offset full-circle azimuths and five noise realizations
per direction: 10,800 H1 observations plus independent H0 evaluation observations.
The legacy 42.926 mm diameter means maximum Euclidean pairwise separation.

Source propagation uses ideal spherical spreading and Farrow fractional delays
(DSP System Toolbox). Localization uses a strongest-bin plane-wave azimuth scan.
Detection uses multichannel energy and an analytical Gaussian noise threshold at
the configured nominal false-alarm point. Optional gain mismatch remains part of
this path; phase mismatch and component-power accounting are not implemented here.

Noise-only evaluation uses the paired H1 seed plus 3,000,000 and the same configured
gain-mismatch realization. See [assumptions](assumptions.md) and
[descriptive reporting](descriptive_reporting.md) for metric/timing differences
from the detection study.

## Reproducibility and interpretation

Versioned per-design checkpoints validate configuration and processing version
before reuse. Existing trial values and timings are retained when resumed; they
are not new executions. Changing processing requires updating the checkpoint
algorithm version. No parallel scheduler is implemented.

New reports describe Pd/Pfa confidence intervals, all-trial and detected-trial
localization distributions, baseline differences, adjacent-count changes and
exact extrema. They do not rank designs through acceptance labels. Compatibility
summary, diagnostic, Pareto and marginal-return fields remain available.

The current reporting smoke run evaluates 10 kHz, two directions and two noise
realizations while retaining the default shapes/counts/SNRs: 180 H1 and 180 H0
observations. The full current matrix has not been rerun. Historical numerical
recommendations, original full-matrix results and old checkpoints are archived,
not current-code evidence. See [results](../results/README.md),
[validation](validation.md) and [cleanup](validation.md#archives-and-restoration).
