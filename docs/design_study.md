# Bounded acoustic-array design study

> Provenance note: these numerical results predate the repository-wide
> compliance refactor. Re-run `simulations/runDesignComparison.m` to regenerate
> them with the expanded software metadata and uncertainty columns.

This report describes simulated values from an idealized free-field model. They are not physical measurements or claims of real-hardware accuracy.

## Research questions

The study asks how sensor count and array shape affect detection and azimuth localization, where returns diminish, which designs fail from aperture or aliasing, and which tradeoffs should guide the next prototype.

## Simulation matrix and assumptions

The bounded matrix contains 3 shapes, 5 sensor counts, 4 frequencies, 3 SNR values, 12 azimuths offset by 7 degrees, and 5 independent noise realizations: 10800 trials. The maximum diameter is 42.926 mm. Air is modeled at 343 m/s, the source is at 1 m and zero elevation, and the sample rate is 192 kHz. Duration is `max(20 ms, 5/f)`. Propagation is spherical 1/r free field with a Farrow fractional delay. Noise is independent Gaussian noise at the configured input SNR. Sensor mismatch is available but disabled.

## Localization and detection methods

Every design uses the same interpretable single-bin, frequency-domain delay-and-sum scan over the full 0-359 degree grid. The search is never restricted by the true azimuth. The detector compares mean multichannel energy with the exact Gaussian noise-only chi-square threshold at a nominal 5% false-alarm probability.

## Toolbox dependencies and reproducibility

DSP System Toolbox supplies `dsp.VariableFractionalDelay`; Statistics and Machine Learning Toolbox supplies `chi2inv`. Trial seeds are deterministic functions of condition indices and do not depend on execution order. Checkpoints are saved per shape/count. The observed full-matrix wall-clock runtime was 135.7 s. The latest invocation loaded 15 of 15 checkpoints and took 2.7 s.

## Results summary and design comparisons

The table below reports the best observed design and the smallest design close to it for each frequency/SNR condition. Close means detection probability within 0.02 and 95th-percentile error within `max(1 degree, 10%)` of the best observed error. This is a transparent screening rule, not a universal optimum.

| Frequency (Hz) | SNR (dB) | Best design | Best p95 (deg) | Smallest close design |
|---:|---:|---|---:|---|
| 100 | -10 | multiple-ring / 64 | 17.05 | multiple-ring / 64 |
| 100 | +0 | circular / 64 | 5.00 | circular / 64 |
| 100 | +10 | multiple-ring / 32 | 2.00 | multiple-ring / 32 |
| 1000 | -10 | circular / 64 | 2.00 | circular / 64 |
| 1000 | +0 | circular / 32 | 1.00 | multiple-ring / 8 |
| 1000 | +10 | circular / 32 | 0.00 | circular / 4 |
| 1e+04 | -10 | circular / 16 | 0.00 | circular / 8 |
| 1e+04 | +0 | circular / 8 | 0.00 | circular / 8 |
| 1e+04 | +10 | circular / 8 | 0.00 | circular / 8 |
| 6e+04 | -10 | circular / 8 | 0.00 | circular / 8 |
| 6e+04 | +0 | circular / 8 | 0.00 | circular / 8 |
| 6e+04 | +10 | circular / 4 | 0.00 | circular / 4 |

Detection probability ranged from 1.000 to 1.000 across all condition-level summaries. The energy detector therefore saturated in this idealized long-integration study and did not discriminate among designs; real self-noise, interference, and a measured detection operating curve are needed before drawing hardware conclusions.

Across all frequency/SNR conditions, multiple-ring/64 minimized the worst condition-level p95 error at 17.05 degrees. The smallest design within 5 degrees of that robust result was circular/32 at 22.05 degrees.


The lowest observed condition-level p95 error was 0.00 degrees for circular/4 at 6e+04 Hz and +10 dB. The highest was 179.00 degrees for linear/4 at 6e+04 Hz and -10 dB.

The single-condition minimum is not a robust recommendation: that sparse 60 kHz circular case is flagged for spatial aliasing. Circular arrays dominate most 1-60 kHz conditions, while the multiple-ring array is strongest in two of the three 100 Hz SNR conditions. Linear arrays are unreliable for full-circle azimuth because of their inherent front/back ambiguity.

## Diminishing returns and failure modes

- large improvement: 25 adjacent-count comparisons.
- performance became worse: 7 adjacent-count comparisons.
- moderate or mixed improvement: 21 adjacent-count comparisons.
- negligible improvement: 28 adjacent-count comparisons.
- limited by scan resolution: 63 adjacent-count comparisons.

Physical regimes overlap these trends:

- insufficient aperture: 72 adjacent-count comparisons.
- none: 45 adjacent-count comparisons.
- spatial aliasing risk: 27 adjacent-count comparisons.

Low-frequency behavior is aperture-limited: the fixed diameter is only a small fraction of a wavelength at 100 Hz and 1 kHz, so adding sensors samples essentially the same weak phase gradient and cannot create aperture. Linear arrays also retain a front/back ambiguity under full-circle scanning.

At 60 kHz, sparse nearest-neighbor spacing exceeds half a wavelength in flagged cases. Grating-like ambiguous peaks can make extra sensors help, do little, or make a particular geometry worse; the diagnostic flag is a risk indicator rather than a proof that every source angle fails. The 1-degree scan grid limits meaningful interpretation of sub-degree changes.

## Pareto-efficient designs

Pareto efficiency is evaluated separately at each frequency/SNR using lower sensor count, lower p95 error, and higher detection probability. 48 of 180 condition-specific design rows are non-dominated. The CSV retains every flag so no weighted composite score is presented as objective truth.

## Recommendations for the next physical prototype

Use the smallest circular or multiple-ring configuration that remains close to the best result in the frequency band of interest. Do not expect sensor density to repair the 100 Hz aperture limit; a larger physical baseline or another source of information is needed. Avoid sparse high-frequency layouts whose spacing exceeds half a wavelength, and retain a non-collinear geometry for full-circle azimuth. The single most valuable next experiment is a calibrated anechoic or well-characterized tank/air test of the selected small circular and multiple-ring prototypes across frequency and SNR, using measured sensor self-noise and mismatch.

## Limitations and future work

The ideal model excludes reflections, casing and waveguide propagation, waterproof packaging, PCB/ADC/microcontroller behavior, temperature, pressure, fluid-structure interaction, elevation, multiple sources, adaptive beamforming, and learned methods. It also omits measured microphone response, correlated noise, clock error, quantization, and calibration drift. These omissions prevent the simulation from predicting real prototype accuracy. They are future work and do not invalidate the bounded comparative conclusions.
