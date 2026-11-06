# Customer requirements traceability

> **Milestone 4 update (2026-11-02):** The table below preserves the September
> report baseline. The supplied October 16 Milestone 4 report instead states
> dynamic range >=80 dB, housing OD <=2 inches, and +/-15-degree accuracy in
> BOTH azimuth and zenith. These are report-stated targets, not verified
> customer acceptance criteria. Housing OD does not replace sensor aperture.
> See [Milestone 4 simulation alignment](milestone4_simulation_alignment.md)
> for the evidence, discrepancies, hardware-subset requirement and remaining
> underwater-model limitations. Existing saved simulation results retain
> their original assumptions and provenance.


This document maps the September 11, 2026 Team 10 customer-requirements
report to the idealized MATLAB benchmark. The report records that Halliburton
had not yet signed the requirements. Implementation status therefore does not
mean customer acceptance.

| Requirement | Simulation interpretation | Implementation | Verification | Status |
|---|---|---|---|---|
| Detect weak leak-like acoustic signals | Simulate a 40 dB SPL sinusoid with independently generated sensor noise and an energy detector | `convertSPLToRmsPressure`, `addIndependentSensorNoise`, `detectSignalEnergy`, `runCustomerBenchmark` | Unit tests plus observed detection rate and Wilson 95% interval | Partially implemented: pressure-reference, noise, detection-probability, and false-alarm conventions require approval |
| 100 Hz to 60 kHz frequency range | Evaluate 100 Hz, 1 kHz, 10 kHz, and 60 kHz at 192 kHz sample rate | `customerBenchmarkConfig`, `runCustomerBenchmark` | Nyquist validation and per-frequency physical checks | Partially implemented: discrete points are tested; continuous-band interpretation is unresolved |
| Minimum detectable signal of 40 dB SPL | Convert 40 dB SPL to RMS pressure using a configurable reference | `convertSPLToRmsPressure` | Analytical unit test and benchmark configuration validation | Pending clarification: 20 uPa air versus 1 uPa underwater reference and required noise environment |
| Dynamic range of 133 dB | No numerical endpoint is inferred | Traceability and benchmark console report | Customer clarification | Pending clarification |
| Azimuth error no greater than +/-15 degrees | Compute circular absolute error for a full 360-degree scan | `estimateAzimuthDelayAndSum`, `circularAngularError`, `runCustomerBenchmark` | Known-angle tests and trial error distributions | Partially implemented: aggregation criterion (every trial, RMS, or percentile) is unresolved |
| Select 4, 8, 16, 32, or 64 sensors | Sweep all five active sensor counts | `customerBenchmarkConfig`, `runCustomerBenchmark` | Configuration validation and result table | Implemented in simulation |
| Linear, circular, and multiple-ring shapes | Generate each shape through one geometry interface | `generateArrayGeometry` and geometry generators | Geometry unit tests | Implemented in simulation |
| Maximum diameter 1.69 in | Enforce maximum pairwise aperture of 42.926 mm | `validateArrayDiameter` | Analytical unit test and runtime validation | Implemented in simulation |
| Evaluate density and diminishing returns | Report detection rate with confidence bounds, interquartile/95th-percentile error, runtime, and change from the prior count | `runCustomerBenchmark` | Saved summary table | Partially implemented: the diminishing-return threshold is a provisional engineering rule |
| Waterproof tank testing | Allow air or water propagation parameters and explicit reference pressure | Configuration fields and documentation | Configuration inspection | Partially implemented: no enclosure, coupling, microphone response, or tank-boundary model |
| Beamforming or modal decomposition | Apply conventional frequency-domain delay-and-sum steering | `estimateAzimuthDelayAndSum` | Known-angle tests | Implemented as an ideal plane-wave benchmark; not embedded hardware validation |
| Passive external source | Generate a point source at configurable range, azimuth, and elevation | `sourcePositionFromAngles`, existing propagation function | Deterministic simulation tests | Implemented in ideal free field |
| Statistical detection operating curve | Use independent calibration H0, evaluation H0, and evaluation H1 observations; report Pd, Pfa, confidence intervals, ROC points, conditional localization, and joint success | `detectionStudyConfig`, `runDetectionStudy`, detector-statistic utilities | `TestDetectionStudy` plus generated MAT/CSV outputs | Implemented as an idealized research method; operating targets remain provisional and require customer approval |

## Pending customer clarification

1. Does 40 dB SPL use the 20 uPa airborne reference or the 1 uPa underwater
   reference?
2. What does 133 dB dynamic range mean, and what are its lower and upper
   endpoints?
3. Does the +/-15-degree requirement apply to every trial, mean error, RMS
   error, or a specified percentile?
4. What detection probability and false-alarm probability are required?
5. Must 100 Hz to 60 kHz be supported continuously, or may compliance be
   demonstrated at specified validation frequencies?

The configured 5% false-alarm probability, 10 dB input SNR, four Monte Carlo
trials, and 1-degree improvement threshold are engineering benchmark choices.
They are not customer-approved acceptance criteria.

The separate bounded research study in `simulations/runDesignComparison.m`
uses the report only as motivation. Its frequency, SNR, geometry, detection,
and localization comparisons are not customer compliance verdicts; the
15-degree value appears only as a reference threshold in analysis and figures.

The statistical detection study likewise uses configurable provisional target
Pd, Pfa, localization tolerance, observation duration, and trial counts. Its
independent H0/H1 design makes the software comparison meaningful, but it does
not resolve the customer choices above or validate hardware performance.
