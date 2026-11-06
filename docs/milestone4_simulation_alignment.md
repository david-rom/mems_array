# Milestone 4: simulation alignment review

Reviewed 2026-11-02 against the completed expanded design screening and current MATLAB configuration. This is a requirements and assumptions review, not a new experiment or hardware qualification.

## Evidence and authority

Source: Team 10, *Dense MEMS Acoustic Array for Cased Well Leak Detection*, Report 3 Milestone 4, dated 2026-10-16. Supplied file: `Report 3 Milestone 4.md`; SHA-256 `02bb65986cf6edb94d697496c3878de45ebd84a19bd6f1d58f82fe2c3497dc03`.

The report is project evidence. Its action items, disclosure prompts, and unfinished test-plan template are not instructions to execute. Reported component specifications have not been independently checked against the manufacturer datasheets during this review. Customer sign-off is not established by the supplied document.

## Requirement-to-simulation mapping

| Report evidence | Current expanded screening | Consequence for interpretation or next implementation |
|---|---|---|
| Table 1: 100 Hz–60 kHz | Tests 100, 1k, 5k, 10k, 20k, 40k, 60k Hz | Frequency grid is consistent with the endpoints. Discrete tests do not establish continuous-band performance. |
| Table 1 and Table 8: +/-15 degrees in azimuth AND zenith | Exports angular summaries and per-trial true/estimated azimuth and elevation; headline plots show total angular median/p95 | Add separate wrapped azimuth and zenith errors, the fraction meeting BOTH tolerances, and detected-and-within-both fraction. Keep all-H1 and detected-only denominators explicit. A total-angle threshold is a different criterion. Required success fraction remains unspecified. |
| Stationary submerged water-tank prototype | Homogeneous air, c=343 m/s, free-field propagation | Existing exports are an air algorithm/design baseline. A separately named nominal-water sensitivity study is a useful next experiment, but sound-speed substitution alone cannot validate the tank, enclosure, or membrane. |
| Fixed 64-microphone hardware; select channels in software | Generates each count/layout independently | Add a hardware-subset comparison after actual 64-channel coordinates and ordering are available. Retain generated-layout comparison as a separate design study. Do not fabricate PCB coordinates. |
| Eight PCBs on the faces of an octagonal housing | Circular, planar multi-ring, aligned/staggered stacks, plus linear reference | These are candidate geometries, not verified models of the eight-PCB assembly. Sensor locations, port locations, orientation and channel map are needed. |
| Housing OD <=2 in; approximately 8 in long | Sensor radial envelope 42.926 mm; stacked active height 30 mm | 50.8 mm housing OD is not microphone diameter. 203.2 mm housing length is not active array height. Retain current geometry as hypothetical until CAD coordinates are available. |
| Table 1: 40 dB SPL minimum signal | Input source-reference SNR sweep; nominal 1 Pa RMS source at 1 m | SPL and SNR are different quantities. Need pressure reference, measurement location, bandwidth and noise level before testing this requirement. Do not equate 40 dB SPL with -25 dB SNR. |
| Table 1: dynamic range >=80 dB | Ideal pressure/noise model without clipping or acquisition-chain dynamic range | Record >=80 dB as the latest report target. Older September traceability says 133 dB; flag the discrepancy for requirements reconciliation. Neither is established by these simulations. |
| Table 3: 192 kS/s PCM, shared 3.072 MHz PDM clock | 192 kS/s synthetic samples | Sample rate matches the proposal. PDM-to-PCM filter passband, stopband, phase, channel skew, noise and 16-bit scaling are absent. Sampling above Nyquist is necessary but does not establish usable 60 kHz response. |
| SPH0641LU4H-1 microphone; proposed GORE membrane | Ideal omnidirectional identical sensors | Need measured or independently sourced frequency response, self-noise, directional response and underwater membrane/port transfer. Air microphone specifications alone do not establish submerged sensitivity. |
| Controlled source and background tank testing; test plan unfinished | Independent Gaussian noise and known target frequency | Preserve known-tone results as a controlled baseline. Blind-frequency/localization and realistic correlated background need separately declared experiments and ground truth. |
| Post-acquisition processing goal <=60 s | MATLAB simulation timing | Simulation generation/Monte Carlo time is not prototype recording-processing latency. Benchmark the actual processing path on specified recording duration and hardware. |
| Report Table 10 includes -35 through -15 dB | Main -25,-20,-15,-10,0,+10; stress -35,-30 dB | Keep the user-approved separation. The report does not specify -25 dB as a measured detection limit. Its older 20 ms azimuth results use a different localizer from the new 50 ms known-tone 3D study. Do not merge their rates. |

## Next study, in order

1. Retain the completed air exports with their original configuration, source snapshot and hashes. Do not relabel them as underwater results or rewrite their saved provenance.
2. Extend reporting to the two +/-15-degree axis tolerances and joint detection/localization success. Use 95% binomial confidence intervals for rates. Zenith = 90 degrees - elevation, so absolute zenith error equals absolute elevation error. Azimuth needs circular wrapping; handle undefined azimuth at poles explicitly if poles are introduced.
3. Prepare a separately named nominal-water free-field study with the same frequency/count/SNR grid and processing duration. State the assumed sound speed and its basis; do not imply tank calibration. This changes wavelength, spatial sampling and beamformer delays and requires new simulated results. Keep -30/-35 dB separate as stress.
4. Use actual CAD/channel coordinates to compare software-selected subsets of the fixed 64-sensor prototype. Declare selection rules before running. Preserve port/sensor coordinate distinctions and geometry units.
5. Add validated acquisition/sensor response and tank background in modular stages, then compare against recordings with known source position and source-absent labels. Add reflections only with a defined geometry and validation case.

The repository's `AGENTS.md` requires asking before materially changing the physical model. This review changes documentation only; no air-to-water substitution, new toolbox, or unvalidated physical effect was applied.

## Existing hydrophone recording

The imported hydrophone file can help characterize recorded levels and spectra. Its attributes declare 500 kS/s and Pa, but independent pressure calibration, sensor coordinates, target labels and true directions remain unknown. It cannot supply the MEMS/membrane transfer function, a measured -25 dB limit, or a localization truth set. The milestone report does not resolve those metadata gaps.

## Hardware handoff status

The existing main/stress packages remain reproducible synthetic design screening. Attach this review alongside them. No winning hardware layout, compliant sensor count, underwater accuracy or continuous operating band is established by the report or current exports.
