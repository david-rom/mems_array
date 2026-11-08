# Water bursts, reflections and processing sensitivity

This is a separate opt-in experiment. The archived November 5 snapshot and all
existing duration/helix entry points and numerical results remain unchanged.
The primary benchmark is localization from the 1 kHz carrier alone. The
`high-frequency` profile tests 10/60 kHz separately; it never combines these
frequencies to claim 1 kHz localization. Accurate weak-signal 100 Hz direction
finding remains a practical limitation of this compact pressure array, not a
proof of physical impossibility or inability to detect 100 Hz.

## Run and preview

From the project root in MATLAB R2022b or newer (base MATLAB only):

```matlab
addpath("src","config");
cfg = waterRobustnessConfig("smoke");
preview = validateWaterRobustnessConfig(cfg)
study = runWaterRobustnessStudy(cfg,"results/water_robustness/my_fresh_run");
plotWaterRobustnessStudy(study);
```

`simulations/runWaterRobustness.m` chooses a fresh timestamped directory. It
expects the same src/config paths as the example. Repeating the function call
with exactly the same source/config resumes matching checkpoints. Any source or
configuration change requires a fresh folder; legacy files are never migrated.

The smoke preset has 24 physical conditions, 3 methods, 6 directions, 256
threshold-calibration noise records, 512 independent evaluation noise records,
and 24 signal-present trials per direction per condition. It uses a coarse
15-degree scan and one hardware realization. It is a diagnostic demonstration,
not a reliable geometry ranking or hardware detection limit. Preview the
`research` matrix before execution: it includes finer angular coverage, multiple
hardware realizations, separate one-factor errors, echo delay/strength/burst
sweeps, repeated bursts, and longer observations. No expensive research matrix
is launched automatically. Frequency/SNR/window lists are explicit and editable.

## Coordinates and geometry

Nominal sensor coordinates are N-by-3 meters, centered on the cylinder axis at
its active-height midpoint. +z is up; azimuth is CCW from +x to +y, and elevation
is above the x-y plane. Channels proceed from the lowest ring upward, then by
increasing azimuth. A positive source direction points from array to source.

Cylinder and tapered candidates share 64 sensors, 8 sensors/ring, 42.926 mm
maximum sensor-position diameter and 100 mm active height in the smoke preset.
Aligned cylinders can be enabled. The tapered ring radii follow a normalized
cosine profile with end radius half the maximum. Normalization retains the
maximum diameter even with an even ring count. This is a chosen comparison
shape, not an optimized sphere or a verified PCB/housing layout. Reducing end
radii reduces horizontal aperture for those sensors; improvement is not assumed.

Actual coordinates add fixed hypothetical position errors for each hardware
realization. All processing retains nominal coordinates. Measured calibration
and source-distance estimation are not implemented.

## Propagation and burst timing

The direct source is an omnidirectional spherical point source with RMS pressure
specified at 1 m and amplitude proportional to 1/r. Continuous analytic carrier
evaluation gives fractional travel times without sample rounding. This differs
from the archived model's sampled-source linear interpolation. A regression
compares normalized 1 kHz channel coefficients with that legacy implementation
within the interpolation error bound; the archived results are not relabelled
as outputs of the new solver.

Time zero is source emission. Observation starts at direct center travel time
plus `offsetAfterCenterArrival_s`. This assumes controlled-test timing; no
automatic direct-arrival detection or blind echo removal is implemented.
Each sensor/path receives a gated sinusoid
after its own travel time and hardware timing offset. Positive hardware delay
delays the waveform. Finite bursts have a rectangular envelope; a phase-continuous
carrier is gated at the configured repetition period for a finite number of
bursts. Continuous signals are represented by infinite burst duration. All
processors use only the configured known-frequency projection. Burst edges
create physical spectral leakage, but no higher-frequency bins are supplied to
the localizer. Shorter bursts have less transmitted energy at equal active RMS;
this is intentionally not an equal-total-energy burst comparison.

Three propagation settings are available:

- `none`: the direct spherical source only.
- `echo`: one prescribed plane-wave echo, with extra center delay, independent
  arrival direction and signed pressure ratio relative to direct center pressure.
  This controlled sensitivity path is not asserted to correspond to a tank wall.
- `tank`: direct source plus exactly six single-bounce rectangular-tank image
  sources. Each image uses its own sensor distance, 1/r spreading and signed
  pressure reflection coefficient. x-/x+/y-/y+/bottom/surface order is explicit.

The tank world origin is one bottom corner, +z upward, and surface at z=Lz.
The user-reported footprint is approximately 15 by 10 m. The default 3 m depth,
array/source positions and wall pressure coefficients are **hypothetical**.
The surface coefficient -1 is an ideal pressure-release assumption. The model
uses only first-order specular paths, not a validated tank impulse response,
full reverberation, diffuse scattering, fluid-structure interaction or tank modes.
It has no mesh/platform, tube/casing, ports/membranes, absorption or motion model.
Source and sensor locations outside the configured tank are rejected.

`path_diagnostics.csv` reports exact modeled arrival timing for each direction,
including the earliest reflected arrival at any sensor after timing errors,
the available pre-reflection interval, and whether the observation ends before
that arrival. This is timing information, not a guarantee of sufficient SNR or
complete direct-burst coverage. Path details and signal coefficients are saved.

## Hardware and noise assumptions

Channel gain in dB, phase in degrees, timing in seconds, and xyz position errors
are independent zero-mean Gaussian draws with configurable standard deviations.
They are fixed across recordings of the same hardware realization. The same
standardized draws are used across scenarios/geometries for a realization;
methods always receive identical recordings. Preset magnitudes are sensitivity
assumptions, not measured waterproofed MEMS properties. Constant phase errors
are a narrowband response model, not a causal broadband waterproofing filter.

Input SNR means hypothetical source-reference RMS at 1 m divided by total
full-band per-channel noise RMS before channel response. It is not received
narrowband SNR, an absolute minimum pressure, a range limit or a hydrophone
specification. Echoes add signal energy without rescaling this SNR reference.

Ambient noise covariance is `(1-rho)I + rho*C`, with C either all ones (common
noise) or `sin(k*d)/(k*d)` (isotropic diffuse target-frequency coherence).
Independent self-noise is added after the channel response. `selfNoiseFraction`
partitions the nominal pre-response variance; gain/phase/delay affect ambient
noise as a target-frequency transfer. The diffuse/transfer models describe the
projected narrowband field and do not synthesize a fully causal broadband
spatiotemporal covariance or colored hardware noise spectrum.

The signal projection is the existing mean-removed rectangular `(2/M)` peak
phasor estimator. For unit real white sample noise, q is the mean-centered
complex projection vector and the exact real/imaginary covariance is
`[real(q); imag(q)]*[real(q); imag(q)]'`. This is used even for noninteger-cycle
windows, avoiding an unjustified circular complex-noise assumption. Spatial and
temporal covariance roots generate projected calibration, evaluation H0 and H1
noise with disjoint private seeds. A constant source frequency offset is an
optional mismatch experiment; time-varying frequency drift is not modeled.

## Processing comparisons

All methods use nominal coordinates and a fixed direction grid, with
nonconjugating coefficient transpose as in the existing scanner. Every weight
column is normalized to unity response for its nominal exact plane wave.

1. **Delay and sum:** the existing plane-wave known-tone scanning convention.
2. **First-order differential:** fit `p(r) = p0 + i*k*r*v` using ridge-regularized
   least squares, then steer `(p0 + u*v)/2`. This is an affine pressure-gradient
   approximation to a first-order directional response. The ridge is fixed and
   declared, not optimized on test outcomes. Its `k*max(norm(r))` approximation
   indicator and validity flag are exported. The default 0.5 rad threshold is a
   hypothetical screening bound, not a proven universal accuracy criterion.
   High-frequency outputs outside that bound are labelled, not offered as valid
   small-aperture differential results.
3. **Ring Fourier:** retain angular modes from -order to +order on each ring,
   then match against the exact nominal plane-wave response in that truncated
   modal space. Ring phase offsets and tapered radii are retained in the model.
   This is an exploratory circular transform, not a spherical transform and not
   a modal deconvolution or adaptive noise-whitened optimum. It does not require
   the array surface to be spherical. A full distinct mode basis is tested for
   equivalence to sensor-space delay-and-sum scanning.

The modal table reports clean complex coefficients, modal signal power,
empirical projected noise power and modal SNR. Those powers use the declared
per-ring 1/M transform normalization; they must not be summed and described as
total acoustic power. Singular values/condition numbers of the modal manifold
and per-direction white-noise gains are retained as conditioning diagnostics.

Each method's detection statistic is its maximum scanned power. Separate H0
calibration establishes its threshold at the nominal false-alarm target;
independent H0 estimates actual false alarms. A shared numerical threshold would
be unfair to processors with different noise amplification. Calibration here
matches the scenario's background statistics; changing real backgrounds would
need additional validation. This experiment does not establish minimum SPL.

## Outputs and interpretation

Each checkpoint preserves hardware errors, paths, clean coefficients, all H1
trial estimates, H0/calibration statistics, thresholds and processing diagnostics.
The plan preserves source text, configuration, seeds, MATLAB/platform/toolbox
metadata and Git identity/status. Source/config hashes reject incompatible resume.

Summary and direction tables include Pd/Pfa, conditional 95% Wilson bounds,
both-axis success, joint detection/localization, total-angle success, separate
axis and total-angle p95, detected-only angular p95, undefined azimuth counts,
near-axis results, wavelength and spatial-spacing diagnostics. Both-axis success
requires both errors <=15 degrees in the same trial. At a pole, azimuth is
undefined and both-axis success fails; physical total-angle error remains useful.
Repeated H0 values in direction rows are the same observations, not additional
independent noise trials. Bounds do not include hardware-population uncertainty,
calibration-threshold uncertainty, model error or multiple-comparison selection.

Paired method tables retain same-trial differences and discordant-success counts
against delay and sum. They are descriptive comparisons without selection-adjusted
significance claims. Source direction mixtures, scan grids, hypothetical parameters
and hardware realization remain explicit; no winner or operating limit is assumed.

## References and provenance

- Allen and Berkley (1979), [Image method for efficiently simulating small-room
  acoustics](https://jontalle.web.engr.illinois.edu/Public/AllenBerkley79.pdf),
  DOI 10.1121/1.382599. Basis for image paths; the present underwater first-order
  approximation and coefficients are separately stated assumptions.
- [MathWorks measured array manifold workflow](https://www.mathworks.com/help/phased/ug/signal-processing-using-the-measured-array-manifold.html)
  motivates future measured-response calibration, which is not implemented here.
- Differential affine fitting, modal weights, projection covariance, and noise
  normalization are explicitly defined above and validated against analytical
  limiting cases in `tests/TestWaterRobustnessStudy.m`; no published performance
  claim is imported for this underwater hardware.
