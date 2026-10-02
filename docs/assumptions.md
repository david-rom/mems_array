# Model assumptions

## Scope and status of values

The repository contains idealized simulations, not measurements of a specific
MEMS microphone or a cased-well installation.

- **Assumed:** medium properties, sampling rate, source waveform, source SPL,
  source position, array geometry, sensor count, noise model, random seed,
  scan grid, detector false-alarm setting, and Monte Carlo trial count.
- **Derived:** coordinates, wavelength, distances, propagation delays,
  spreading gains, received pressure, spatial-sampling ratios, detector
  statistics, estimated azimuth, and angular errors.
- **Simulated:** source, ideal received signals, and sensor noise.
- **Measured:** nothing.
- **Estimated:** detection decision and azimuth.

Engineering assumptions are not customer-approved acceptance criteria.

## Coordinates and azimuth

Positions are Cartesian `[x, y, z]` coordinates in meters. Planar arrays lie
in the x-y plane; stacked arrays use explicit ring z coordinates. All layouts
are centered by the sensor centroid. Uneven ring populations need not have
a zero envelope midpoint; see [stacked circular arrays](stacked_circular_arrays.md). Azimuth
is measured counterclockwise from +x toward +y: 0 degrees is +x and 90 degrees
is +y. Elevation is positive from the x-y plane toward +z.

Linear arrays lie on the x-axis and have a front/back ambiguity, so they cannot
uniquely determine full 360-degree azimuth. Circular or multiple-ring arrays
are used for full-azimuth evaluation.

## Array geometry and diameter

The customer-benchmark maximum diameter is 1.69 in, or 42.926 mm. Diameter is
enforced as the largest pairwise sensor separation. Linear geometry spans that
diameter. Circular geometry places all sensors on the maximum-radius ring. The
multiple-ring geometry places approximately one third on a half-radius inner
ring and the remainder on the outer ring; each ring is independently centered
and the outer ring is angularly staggered.

Stacked layouts instead declare radial diameter and axial height separately,
with an optional 3D pairwise bound. The legacy pairwise-diameter definition
is unchanged for planar studies. Horizontal steering does not estimate elevation.

## SPL and medium conventions

RMS pressure is computed as

```text
p_rms = p_ref * 10^(L_p / 20).
```

A 20 uPa reference is conventional for airborne sound and 1 uPa is
conventional for underwater acoustics. The benchmark exposes medium name,
sound speed, and reference pressure separately. The default uses air at
343 m/s and 20 uPa. The customer must confirm which convention applies to the
40 dB SPL requirement during tank testing.

Changing sound speed and pressure reference does not create a complete water
model. Fluid loading, impedance, sensor packaging, directivity, absorption,
tank boundaries, reflections, and coupling are absent.

## Source and propagation

The source is a deterministic single-frequency sinusoid whose configured RMS
pressure applies at a 1 m reference distance. Propagation assumes a homogeneous
stationary medium, an omnidirectional point source, spherical distance,
continuous delay, and `1/r` pressure spreading. There are no reflections,
boundaries, absorption, dispersion, flow, reverberation, or microphone
response. The original baseline retains linear interpolation by default. The
bounded design study selects the DSP System Toolbox Farrow fractional-delay
implementation and crops a post-arrival interval so every channel contains
the requested frequency-dependent observation duration.

The azimuth estimator uses far-field plane-wave steering while the signal
generator uses spherical point-source propagation. The default 1 m source
range is about 23 times the 42.926 mm aperture, making plane-wave steering a
useful first approximation but not an exact near-field model.

## Noise and detection

Noise is zero-mean Gaussian and independent between sensors. It is configured
either by input SNR or by noise SPL. The default uses a 10 dB input SNR so the
benchmark can run without inventing a real microphone self-noise specification.
It excludes correlated environmental noise, coherent interference, quantizing,
clipping, sensor mismatch, clock error, and electronics noise.

Seeded utilities use private `RandStream` instances. They are repeatable without
changing MATLAB's global random stream. Detection proportions are accompanied
by Wilson 95% confidence intervals; angular-error summaries include the
interquartile range and 95th percentile. These intervals describe Monte Carlo
sampling uncertainty, not model-form or hardware uncertainty.

The detector uses mean multichannel pressure-squared energy. The customer
benchmark calibrates its threshold from separate noise-only realizations. The
design study uses the equivalent exact chi-square quantile for independent
zero-mean Gaussian noise with known configured variance. Neither approach
uses the evaluated observation to set its threshold. The default 5%
false-alarm probability is a study convention, not a customer criterion.

## Azimuth estimator

The delay-and-sum estimator selects the strongest non-DC FFT bin using
aggregate sensor power and applies continuous complex phase steering over the
configured azimuth grid. Its coherence score is normalized to `[0, 1]`, making
it comparable across sensor counts. It assumes synchronized, identical,
omnidirectional sensors and a source in the array plane.

## Frequency and spatial-sampling limitations

The benchmark sample rate is 192 kHz, so 60 kHz is below Nyquist. It evaluates
100 Hz, 1 kHz, 10 kHz, and 60 kHz; whether the customer requires continuous-band
verification is unresolved.

At 100 Hz the 42.926 mm aperture is much smaller than a wavelength in either
air or water, so angular resolution can be poor. At 60 kHz, sparse arrays may
have nearest-neighbor spacing greater than half a wavelength and may exhibit
spatial aliasing. Each geometry-frequency case reports wavelength, nearest
spacing, spacing/wavelength, aperture, aperture/wavelength, and warning flags.

Increasing sensor count is not assumed to improve every metric. The benchmark
reports changes between counts. Its 1-degree diminishing-return threshold is a
provisional engineering rule.

## Unresolved customer requirements

- SPL reference for the 40 dB minimum signal;
- noise environment, required detection probability, and allowable false alarm;
- meaning and endpoints of 133 dB dynamic range;
- statistical interpretation of the +/-15-degree azimuth limit;
- discrete versus continuous verification of the 100 Hz to 60 kHz band.

Ideal simulated pressure cannot demonstrate that physical MEMS sensors or an
ADC satisfy sensitivity, bandwidth, waterproofing, or dynamic-range targets.

## Decision 0001: fixed aperture and explicit model boundary

This original fixed-aperture decision applies to the planar comparison matrix.
Stacked layouts use the separately declared cylinder bounds described above.
The original rationale is retained below.

### Decision

The comparative study holds maximum array diameter at 42.926 mm while sensor
count and geometry change. Results therefore measure sampling-density effects
inside a fixed aperture; they do not show what a larger aperture would achieve.

The propagation model remains an ideal homogeneous free field. Casing,
waterproof packaging, tank boundaries, fluid-structure coupling, microphone
response, electronics, pressure, and temperature are excluded until separately
implemented and validated.

### Consequences

Low-frequency angular performance cannot be repaired by adding sensors when the
fixed aperture is much smaller than a wavelength. High-frequency layouts must
still be checked for spatial aliasing. Simulation outputs may guide prototype
selection but are not customer-acceptance or hardware-compliance evidence.
