# AGENTS.md

## Project

MATLAB simulation and analysis of dense MEMS microphone arrays for passive
acoustic sensing, including future acoustic logging in cased wells.

Research questions include detectability, array gain and directivity,
microphone count and geometry, spatial aliasing, beamforming, direction of
arrival, noise and propagation effects, and diminishing returns from array
density.

Prioritize physical correctness, numerical correctness, reproducibility, and
interpretable results over complexity or visual polish. Do not imply that the
current free-field model includes casing, enclosure, or complete well physics
unless those effects are explicitly implemented and validated.

## Scope and Workflow

This file applies repository-wide; deeper `AGENTS.md` files may add local rules.
Before changing files, inspect relevant source, tests, documentation, and Git
status. Do not alter unrelated files, public interfaces, reference data, or
accepted assumptions without explaining why. Ask before adding a toolbox,
materially changing the physical model, or making an irreversible data-format
change.

Use this workflow:

1. Identify the requested outcome, affected files, canonical configuration,
   experiment entry point, units, dimensions, and assumptions.
2. Make the smallest coherent change.
3. Run focused tests, then the full suite when practical.
4. Review Code Analyzer findings and verify units and dimensions.
5. Reproduce affected experiments from a clean MATLAB session when practical.
6. Update documentation and result provenance; report assumptions,
   limitations, failed checks, and checks not run.

Avoid unrelated refactors and avoid mixing refactors with scientific-result
changes.

## Repository Structure

```text
config/         Configurations and scenarios
src/            Reusable MATLAB functions and packages
simulations/    Experiment entry points
tests/          Unit, integration, and regression tests
data/raw/       Immutable measured/imported data
data/processed/ Reproducibly derived data
results/        Generated numerical results and figures
docs/           Theory, assumptions, references, and decisions
```

Keep algorithms in functions under `src/`; scripts should configure and run
experiments.

## MATLAB Standards

* Use descriptive lower-camel-case names and unit suffixes where ambiguity is
  possible, such as `_m`, `_s`, `_Hz`, `_mps`, `_Pa`, `_rad`, `_deg`, and `_dB`.
* Prefer functions, with one primary function or class per matching filename.
* Validate reusable/public inputs with `arguments` blocks or explicit checks.
* Avoid `global`, `eval`, `evalin`, `clear all`, hidden workspace dependencies,
  hidden path mutation, and shadowing MATLAB functions.
* Use `fullfile` and project-relative paths; never add machine-specific paths.
* Preallocate large loop outputs. Vectorize only when clarity improves; profile
  before optimizing.
* Address Code Analyzer findings; explain local suppressions.
* Document and justify toolbox dependencies. If a supported MATLAB release is
  documented, do not use newer syntax without deliberately updating it.

## Units, Coordinates, and Configuration

Use SI units internally unless documented otherwise. Never mix degrees and
radians implicitly. Store geometry as an `N x 3` matrix:

```matlab
sensorPositions_m = [x, y, z];
```

Document the origin, axes, angle conventions, channel order, and sample-time
convention. Centralize parameters in configuration structures; do not scatter
unexplained constants. Classify consequential parameters as measured,
literature-derived, manufacturer-specified, estimated, or hypothetical, with a
citation or rationale when applicable.

## Physical and Array Modeling

State each model's assumptions, validity range, and omitted effects. Clearly
distinguish assumed, derived, simulated, measured, and estimated values. Never
describe simulations as measurements.

Document propagation assumptions: free field, plane or spherical waves, near
or far field, reflections, attenuation, boundaries, casing transfer, and
enclosure effects. Keep propagation, boundary/casing effects, microphone
response, electronics, sampling, noise, and processing modular. Separate source
level, propagation loss, sensor self-noise, ambient noise, electronics noise,
quantization, and interference.

Validate models with analytical results, limiting cases, published benchmarks,
or measured data. Start with the simplest validated model.

Always evaluate wavelength and spatial sampling:

```matlab
wavelength_m = speedOfSound_mps / frequency_Hz;
spacingOverWavelength = spacing_m / wavelength_m;
```

When comparing arrays, state whether spacing, aperture, bandwidth, power, or
cost is fixed. Define detectability using a statistic, threshold, false-alarm
basis, observation time, and trial count. Quantify diminishing returns using a
declared metric such as marginal SNR, detection probability, localization
error, beamwidth, or information gain per sensor.

Do not round propagation delays to integer samples unless intentional and
documented. Validate delay-and-sum before introducing complex beamformers.

## Signal Processing

Document FFT length, window, overlap, normalization, and one- versus two-sided
spectra. Use:

```matlab
amplitude_dB = 20*log10(amplitudeRatio);
power_dB     = 10*log10(powerRatio);
```

Never interchange amplitude and power conversions. Disclose smoothing,
normalization, clipping, filtering, and logarithmic scaling when they affect
interpretation.

## Reproducibility and Data

Use explicit seeds, never `rng("shuffle")` for reproducible studies:

```matlab
rng(cfg.random.seed, "twister");
```

Use multiple trials and report variability or confidence intervals for
stochastic conclusions. Do not cherry-pick seeds, directions, frequencies,
windows, or scenarios.

Important runs must retain configuration, seed, MATLAB/platform and toolbox
versions, Git commit when available, timestamp, algorithm version, and numeric
results needed to regenerate figures. Never hand-edit derived data. Keep raw
data immutable and document its origin, license, conditions, checksum, and
preprocessing when applicable. Never commit secrets, personal data, or
unauthorized proprietary data.

## Testing

Use `matlab.unittest`:

```matlab
results = runtests("tests", IncludeSubfolders=true);
assertSuccess(results);
```

Update tests when behavior changes. A defect fix needs a regression test that
fails before and passes after the fix. Test invalid inputs, dimensions, units,
determinism, and justified numerical tolerances; never loosen tolerances merely
to pass.

Prefer physics-based checks: wavelength equals `c/f`; symmetric geometry yields
symmetric behavior; coincident sensors have equal ideal delays; propagation
matches analytical cases; received free-field amplitude does not rise with
distance; and beamforming matches known simple cases. Keep routine tests small
and deterministic; separate expensive validation sweeps.

## Figures, Reporting, and Documentation

Generate figures reproducibly from code. Include meaningful titles or captions,
labeled axes and units, readable legends, accessible colors, and uncertainty
when material. Do not use screenshots as final figures. Prefer vector output
for line art. Keep plotting separate from physics and processing.

Save machine-readable results with figures. Label simulated, synthetic,
measured, and inferred results. Report negative results and limitations.

Reusable functions must document purpose, inputs, outputs, dimensions, units,
and assumptions. Put detailed derivations in `docs/`. Maintain model
assumptions, validity limits, methods, validation, references, parameter
provenance, and consequential decisions. Never fabricate citations,
specifications, measurements, or validation.

## Definition of Done

A change is complete when applicable tests and Code Analyzer checks pass (or
failures are reported exactly); units, assumptions, and validity limits are
explicit; stochastic behavior is reproducible; no unnecessary dependency or
machine path was added; affected experiments reproduce when practical;
provenance and documentation are current; and claims and figures have numeric
validation support.

If MATLAB is unavailable, perform static review and prepare tests, but state
that execution and numerical validation remain pending.

Priority order: **physical correctness → numerical correctness →
reproducibility → readability → testability → performance → visual polish.**
