# Validation plan and status

## Scope

Validation separates numerical implementation checks from evidence that would
require physical hardware. Passing software tests does not validate microphone,
ADC, waterproof enclosure, casing, tank, pressure, temperature, or dynamic-range
performance.

## Automated verification

Run from the repository root in a clean MATLAB session:

```matlab
results = runtests("tests", IncludeSubfolders=true);
assertSuccess(results);
```

The automated suite covers:

| Area | Evidence |
|---|---|
| Units and propagation | Wavelength, Euclidean distance, delay, and coincident-sensor invariants |
| Geometry | Dimensions, centering, uniqueness, selectable shapes, and diameter enforcement |
| Signal processing | SPL conversion, known-angle recovery, scan metrics, and Farrow-delay accuracy |
| Detection | Strong-signal response, calibrated threshold behavior, and Wilson interval bounds |
| Reproducibility | Repeated-study equality, seed sensitivity, private random-stream behavior, and run metadata |
| Configuration | Nyquist, required matrix, diameter, provenance, and false-alarm validation |

Code Analyzer should also be run on modified `.m` files. Warnings must be fixed
or locally justified.

## Current status

The compliance refactor was statically reviewed in the Codex workspace. MATLAB
was not discoverable on the command path, so tests, Code Analyzer, figure
rendering, and numerical regeneration remain pending. Existing result files
must not be presented as outputs of the refactored code until the simulations
are rerun.

## Physical validation still required

Customer acceptance requires calibrated testing with the selected microphone,
electronics, enclosure, medium, and mounting. The test plan must define SPL
reference, noise environment, detection probability, false-alarm probability,
the statistical interpretation of the azimuth limit, continuous versus sampled
frequency verification, and endpoints of the 133 dB dynamic-range requirement.
