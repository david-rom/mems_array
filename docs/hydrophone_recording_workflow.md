# Recorded hydrophones and localization frequency checks

The recording adapter reads `hydrophone_N_pa` matrices as acquisitions by
samples and returns one acquisition as samples by channels. HDF5 root attributes
`raw_sample_rate_hz`, `pressure_unit` and `gain_setting` are inspected explicitly.
Acquisition timestamps are not substituted for the waveform sample rate.

```matlab
addpath("src","config");
report = inspectHydrophoneRecording(recordingFile,outputDirectory);
observation = readHydrophoneAcquisition(recordingFile,1);
```

The user-provided pass-3 file contains eight channels, 810 acquisitions and
49,996 samples per acquisition, with declared sample rate 500,000 Hz, units Pa,
and gain setting `old`. These attributes were embedded by the file producer;
they are not independent calibration verification. The original recording is
never edited. The assessment retains a SHA-256 checksum, all file attributes,
depth/time/gain metadata, finite-sample diagnostics, RMS/AC RMS/peak levels,
mean one-sided spectra and regenerable figures. No extra gain correction,
resampling or filtering is applied. Spectrum estimates use complete segments
from all finite acquisitions, a periodic Hann window, no overlap and per-segment
mean removal; units and normalization are documented in the output report.

This is a source/background mixture with unknown geometry and unknown true
source directions. It cannot supply a measured source SNR, an operating SNR
range, direction-accuracy ground truth or an arbitrary new sensor-count layout.
Do not reuse the same channel as independent noise at every simulated sensor.
Do not silently transfer hydrophone calibration/noise to MEMS microphones.
Raw spectra can identify occupied bands, but a peak is not automatically the
target sound or noise. Obtain acquisition settings, physical channel layout,
calibration history and source/background intervals before such inference.

## Known-frequency localization benchmark

Existing calls to `estimateDirectionDelayAndSum` preserve strongest-bin behavior.
An optional sixth argument supplies an explicitly known target frequency. The
3D comparison engine accepts `cfg.localization.frequencySelection="target"`
or `"dominant"`; absent settings preserve legacy dominant selection. This does
not provide an unknown source with its simulated true frequency without a label.

```matlab
cfg = sensorCountComparisonConfig("smoke");
cfg.array.sensorCounts = [8,16,32,64];
cfg.noise.inputSNR_dB = [-35,-25,-15]; % synthetic stress grid, not measured SNR
cfg.output.directory = outputDirectory;
check = runLocalizationFrequencyCheck(cfg);
```

Both modes use the same observations, calibration and evaluation seeds. The
workflow checks that detector statistics and decisions are identical, exports
paired localization trials, counts wrong-frequency selections separately, and
plots median/p95 total angular errors. Original results are preserved in their
original folders; changed configurations/source use new checkpoint folders.
Known-frequency results are a benchmark for a known tone, not proof of blind
localization or hardware performance. Planar elevation-sign ambiguity, spatial
aliasing and physical-model limitations are retained. No new toolbox is needed.

Focused tests: `runtests("tests/TestHydrophoneWorkflow.m")`.
