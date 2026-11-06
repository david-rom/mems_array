# Nominal-water stacks and single/double helices

Run from the MATLAB project root after adding `config` and `src` to the path:

```matlab
study = runWaterHelixHeightStudy(fullfile("results","water_helix","new_run"));
```

The water addition was explicitly requested by the user. It is homogeneous,
lossless free-field propagation and plane-wave steering with nominal
`c=1480 m/s`; the SPL reference is 1 uPa. Pressure and source-reference SNR
are retained, so changing medium does not infer equal source acoustic power,
measured MEMS response or underwater calibration. Actual sound speed varies
with temperature/pressure: [NPL guidance](https://resource.npl.co.uk/acoustics/techguides/soundpurewater/).

## Prespecified geometry

- Four designs: aligned stack, staggered stack, single helix, double helix.
- Total sensor counts: 16, 32, 64. Diameter 42.926 mm; radius 21.463 mm.
- Active heights: 60, 100 (primary) and 150 mm, explicitly approved by the user.
  At each height EVERY layout is matched. These are not the 8-inch housing length.
- Packing classes: 4 and 8 **per ring** for stacks, **per revolution per strand**
  for helices. This distinction is present in exports and graph subtitles.
- Stack ring count=N/packing. Staggered phases alternate 0 and 180/packing
  degrees; aligned phases are zero. Rings span the entire active height.
- Single helix has N samples; double has N/2 per strand, same handedness and
  180-degree starting phase offset, with opposite-side microphones at equal z.
- On each strand, angular step=360/packing degrees and axial step=H/(N_s-1).
  Sampled turns=(N_s-1)/packing; pitch=H/turns. Fractions of a turn at endpoints
  are intentional. N includes all channels; a double helix does not double N.
- This is a candidate comparison at fixed N/diameter/height/packing definition.
  Pitch and turns consequently differ between single/double helices. It does
  NOT isolate strand count while holding pitch constant, or optimize turns.
  The two effects must not be conflated in conclusions.
- Channel order: bottom-to-top ring then increasing angle; helix strand then
  increasing height. Coordinates are meters about cylinder axis/axial midpoint.
  Helix metadata uses ringCount=0 and unavailable per-ring values, not fake rings.

At each height, all 24 geometries receive exported coordinates, ring tables (empty for helices),
spacing diagnostics, pitch/turn metadata and 3D previews. Point sensors do not
prove package/PCB clearance: e.g. 64/4 stack has 16 rings separated by H/15.
Those potentially dense designs are retained and explicitly unqualified.

## Experiment and results

Seven frequencies: 100,1000,5000,10000,20000,40000,60000 Hz. Main SNR
-25,-20,-15,-10,0,+10 dB; separate stress -35,-30 dB. Duration 50 ms,
Fs 192 kHz, source nominal 1 Pa RMS at 1 m/range 1 m. Same independent Gaussian
noise, known-tone sufficient-statistic processing, 5-degree 3D scan. Source azimuths 37/127/217/307 degrees and elevations
-75/-60/-30/0/30/60/75 degrees expand zenith coverage, excluding exact poles
where azimuth is undefined. Per condition: 1000 calibration H0, 1000 independent
evaluation H0 and 2800 H1 (100/direction), nominal Pfa .05.

Per height: 24 geometries x 7 frequencies x 6 SNR = 1008 main conditions; stress 336.
Across three heights: 72 geometries, 3024 main + 1008 stress = 4032 conditions,
19,353,600 projected observations including calibration. Main/stress
and 4/8 packing use disjoint seeded datasets. Existing air configuration and
saved results are not modified. Changed source/config requires a fresh folder;
resume is valid only with a matching saved plan/hash.

New metrics use +/-15 degrees in **both** wrapped azimuth and zenith (absolute
zenith error equals elevation error). All-H1 within-both and joint detection/
within-both rates retain failures/undefined azimuth in their denominator.
Azimuth percentiles summarize only defined azimuth errors; undefined counts
are exported and included as failures in all-H1 two-axis/joint rates.
Detected-only rates use detected H1, are NaN if no detections, and are not
substituted for all-H1 success. Poles have undefined azimuth and are counted.
95% Wilson intervals are pointwise evaluation-rate uncertainty; they do not
cover physical model uncertainty or fully propagate threshold calibration.
No required success fraction or customer pass/fail is assumed.

Output includes per-packing main/stress tables, full trial checkpoints,
noise-free references, source snapshots, combined main/stress CSV and axis
comparison graphs. A 15-degree p95 reference is not itself a joint pass rule.

Missing effects remain: membranes, ports/enclosure, underwater sensor response,
reflections/casing, absorption, correlated noise, PDM decimation, timing/gain
errors and labeled measured ground truth. A high synthetic detection rate is
not verification of underwater detection or a -25 dB operating limit.

Validation: `runtests("tests/TestWaterHelixStudy.m")`, plus existing projected
screening and full project tests. No new MATLAB toolbox is required.
