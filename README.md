# MATLAB MEMS microphone-array simulation

This repository develops physically interpretable simulations for dense MEMS
microphone arrays used in passive acoustic sensing. It contains an analytically
tested ideal free-field baseline and a requirements-oriented benchmark for
weak-signal detection, reconfigurable array geometry, and azimuth estimation.

## Target environment

The code targets MATLAB R2022b or newer; release compatibility has not yet been
executed across multiple releases. The base benchmark uses base MATLAB;
the bounded design study additionally requires DSP System Toolbox and
Statistics and Machine Learning Toolbox. Compatibility with older releases is
not claimed. Run metadata records the MATLAB release, platform, installed
products, UTC timestamp, random-seed convention, and Git state when available.

## Current capabilities

- centered uniform linear, circular, and deterministic two-ring geometries;
- explicit 42.926 mm maximum-diameter enforcement;
- ideal point-source propagation with continuous delays and `1/r` spreading;
- configurable air or water sound speed and SPL reference pressure;
- conversion from dB SPL to RMS pressure;
- reproducible independent Gaussian sensor noise;
- normalized frequency-domain delay-and-sum azimuth scanning;
- independently calibrated multichannel energy detection;
- sweeps over 4, 8, 16, 32, and 64 sensors;
- physical sampling checks at 100 Hz, 1 kHz, 10 kHz, and 60 kHz;
- interquartile and 95th-percentile azimuth error, detection rate with Wilson
  95% confidence bounds, runtime, and a provisional diminishing-returns
  indicator.

The model remains idealized. It does not validate a physical MEMS microphone,
ADC, PCB, microcontroller, waterproof enclosure, tank response, casing,
high-pressure or high-temperature operation, sensor self-noise, or a complete
133 dB hardware dynamic range.

## Run the bounded design study

```matlab
run("simulations/runDesignComparison.m")
```

The study compares linear, circular, and two-ring arrays with 4, 8, 16, 32,
and 64 sensors at fixed 42.926 mm diameter. It evaluates 100 Hz, 1 kHz,
10 kHz, and 60 kHz; -10, 0, and +10 dB input SNR; 12 offset full-circle
azimuths; and five deterministic independent-noise realizations. Per-design
checkpoints allow an interrupted run to resume. Outputs are written to
`results/design_study/`, and the generated interpretation is in
`docs/design_study.md`.

The design study requires DSP System Toolbox for the Farrow fractional-delay
implementation and Statistics and Machine Learning Toolbox for the exact
Gaussian energy-detector threshold. The original baseline and customer
benchmark retain their base-MATLAB-compatible default paths. Parallel
Computing Toolbox is authorized by the configuration but serial execution is
the reproducible default and no parallel scheduling is required.

## Run the original baseline

From the repository root in MATLAB:

```matlab
run("simulations/runBaseline.m")
```

The baseline creates an eight-sensor linear array and plots relative arrival
times for a noiseless 1 kHz point source.

## Run the customer benchmark

```matlab
run("simulations/runCustomerAcceptanceBaseline.m")
```

The default benchmark uses a circular array, a 192 kHz sample rate, a 40 dB
SPL source, a 10 dB input-SNR engineering assumption, four azimuth/noise
trials, and all required sensor counts and validation frequencies. Parameters
are centralized in `config/customerBenchmarkConfig.m`.

Outputs are written to `results/customer_acceptance/`:

- `customer_acceptance_results.mat` contains the complete configuration,
  provenance metadata, representative case, and numerical results;
- `sensor_count_summary.csv` contains detection and localization summaries;
- `physical_sampling_checks.csv` contains wavelength, spacing, aperture, and
  spatial-sampling flags;
- PNG figures show geometry, a representative azimuth scan, localization
  error, and observed detection rate.

Completion of the script is not proof that all customer requirements pass.
The output distinguishes implemented behavior from requirements whose SPL,
noise, dynamic-range, or statistical interpretation is unresolved. See
`docs/requirements_traceability.md`.

## Run tests

```matlab
results = runtests("tests", IncludeSubfolders=true);
assertSuccess(results);
```

The original baseline uses base MATLAB. The research study dependencies are
listed above.

See `docs/validation.md` for the verification matrix and current execution
status. Generated outputs are evidence only for the configuration and software
metadata stored with that run.

## Structure

```text
config/         Baseline and customer-benchmark configurations
src/            Reusable geometry, propagation, noise, detection, and DOA code
simulations/    Experiment entry points
tests/          matlab.unittest analytical and regression checks
docs/           Assumptions and requirements traceability
results/        Generated numerical results and figures
```
