# Decision 0001: fixed aperture and explicit model boundary

## Decision

The comparative study holds maximum array diameter at 42.926 mm while sensor
count and geometry change. Results therefore measure sampling-density effects
inside a fixed aperture; they do not show what a larger aperture would achieve.

The propagation model remains an ideal homogeneous free field. Casing,
waterproof packaging, tank boundaries, fluid-structure coupling, microphone
response, electronics, pressure, and temperature are excluded until separately
implemented and validated.

## Consequences

Low-frequency angular performance cannot be repaired by adding sensors when the
fixed aperture is much smaller than a wavelength. High-frequency layouts must
still be checked for spatial aliasing. Simulation outputs may guide prototype
selection but are not customer-acceptance or hardware-compliance evidence.
