# Stationary 1 kHz observation-time study

Run `runWaterObservationStudy(referenceDirectory,newOutputDirectory)` with the
completed 108-geometry water density study as reference. It reuses its 864
1 kHz 50 ms conditions exactly and calculates 4,320 new conditions at 100,
250, 500, 1000 and 2000 ms. Main/stress remain separate. Counts and packing
remain matched as previously defined; all three heights and four designs
are included. No new toolbox or physical propagation assumption is added.

This is a stationary continuous, known-frequency tone study. Integer-cycle
rectangular clean projections are invariant to duration for the existing
linear-interpolation sinusoidal propagation. The helper reuses a 50 ms clean
waveform calculation and changes the actual noise projection sample count;
tests compare against full-duration waveforms and the exact +10 dB/10x-time
equivalence. Gaussian real/imaginary projection variance is 2 sigma^2/M.
This avoids allocating seconds-long channel buffers for every trial.

Assumptions exclude motion, frequency drift, interruptions, changing ambient
noise, sensor mismatch, membranes, tank reflections and enclosure response.
The study therefore tests ideal duration gains, not a validated field-optimal
window. Offline processing removes response latency constraints, not physical
changes during acquisition. Correlated overlapping windows do not create
independent evidence. Bandwidth and full-band per-channel SNR conventions are
unchanged. No real-source detection range or minimum SPL is inferred.

Each condition uses 1000 calibration H0, 1000 independent evaluation H0 and
2800 H1 observations over 28 directions. Pointwise Wilson intervals describe
rates over that prescribed direction mixture, not uncertainty over all real
operating environments. Per-direction rows and complete checkpoints remain
available. Baseline and new results have distinct, preserved source snapshots.
