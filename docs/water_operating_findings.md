# Burst timing and source-level findings - November 7, 2026

Both additions were implemented and the bounded profile was executed. Earlier studies and the November 6 LaTeX report remain unchanged. This is a nominal-channel simulation using fixed DAS, known carrier and known direct-arrival timing. It is not measured tank performance.

## Main findings

1. A clean gate and an accurate estimate are different requirements. Short gates remove echoes but reduce coherent integration and can contain less than a 1 kHz cycle. Longer gates improve direct-sound noise performance but can become biased by reflections.
2. The simulated close-boundary source positions can leave substantially less than one clean 1 kHz cycle. For the 1.4 m source-range tank case, the all-sensor direct interval before the earliest reflection spans 0.278 to 1.239 ms across the declared directions (20 ms burst). Only 4 of 12 directions have a fully clean early 1 ms gate.
3. Increasing source level does not always improve localization. When a coherent reflection biases the estimate, detection can become nearly certain while joint detection/localization remains poor or decreases.
4. Of 60 fixed geometry/condition/burst/gate combinations, 43 met the declared sustained operating criterion somewhere on the tested level grid; 17 did not. No operating limit was extrapolated for the latter. These are grid classifications, not independent hardware acceptance results.

## Cylinder example at source-reference SNR -15 dB

These rows use a 20 ms burst and a gate beginning 0.1 ms after known center arrival. Values average two independent noise replicates, each with 384 H1 trials. All rows below had 100% observed detection; localization and joint success are equal here, not by definition in the general output.

| Condition | Gate (ms) | Mean angular error (deg) | Joint success (%) |
|---|---:|---:|---:|
| direct-r1 | 1 | 41.28 | 10.7 |
| direct-r1 | 5 | 21.78 | 30.1 |
| direct-r1 | 20 | 10.76 | 64.5 |
| echo-2ms | 1 | 41.89 | 10.9 |
| echo-2ms | 5 | 29.98 | 18.1 |
| echo-2ms | 20 | 32.80 | 6.8 |
| echo-10ms | 1 | 41.57 | 10.3 |
| echo-10ms | 5 | 21.03 | 32.8 |
| echo-10ms | 20 | 20.01 | 34.4 |
| tank-r0p5 | 1 | 23.10 | 30.6 |
| tank-r0p5 | 5 | 12.38 | 59.9 |
| tank-r0p5 | 20 | 10.03 | 89.5 |
| tank-r1p4 | 1 | 48.06 | 8.7 |
| tank-r1p4 | 5 | 27.63 | 21.7 |
| tank-r1p4 | 20 | 20.01 | 34.2 |

For direct sound, the 20 ms gate is more useful at this level than the 1 ms gate. For the 2 ms echo, the longer gates admit reflection bias and fail at high levels even though the 1 ms gate eventually localizes well. Those observations support testing gate length and source level together. They do not establish one universal gate.

The gate must also fit inside the direct pulse. A 20 ms gate starting 0.1 ms after center arrival extends slightly beyond a 20 ms burst on some channels. The atlas records this support loss explicitly; that gate must not be described as fully supported simply because its duration equals the burst duration. Likewise, 20 ms gates applied to 5 ms bursts include substantial intervals without direct sound.

## Observed operating brackets: cylinder, 20 ms burst

Targets are Pd lower95 >=0.90, joint lower95 >=0.80, and measured Pfa upper95 <=0.10, with nominal calibration Pfa=0.05. Every noise replicate must pass, and all higher tested levels must also pass. Values below are source-reference SNR in dB at 1 m against fixed time-domain noise. A bracket means adjacent tested levels around a sustained pass, not an interpolated threshold or calibrated minimum SPL.

| Condition | Gate (ms) | Sustained grid bracket (dB) |
|---|---:|---|
| direct-r1 | 1 | (-5, 5] |
| direct-r1 | 5 | (-5, 5] |
| direct-r1 | 20 | (-15, -5] |
| echo-2ms | 1 | (-5, 5] |
| echo-2ms | 5 | Not demonstrated |
| echo-2ms | 20 | Not demonstrated |
| echo-10ms | 1 | (-5, 5] |
| echo-10ms | 5 | (-5, 5] |
| echo-10ms | 20 | Not demonstrated |
| tank-r0p5 | 1 | (-5, 5] |
| tank-r0p5 | 5 | (-15, -5] |
| tank-r0p5 | 20 | (-25, -15] |
| tank-r1p4 | 1 | (5, 15] |
| tank-r1p4 | 5 | (-5, 5] |
| tank-r1p4 | 20 | Not demonstrated |

No best gate was selected and then called independently validated. Curves across source levels share the same noise within each case and are paired, not independent repetitions. Figures show noise-replicate ranges; conditional per-replicate Wilson bounds remain in the full CSV. All interval-based brackets remain conditional on this finite model and direction mixture.

## Coverage, saved outputs and checks

- 360 timing cases, 4320 source-direction rows.
- 120 recording cases, seven levels each, 840 operating summary rows.
- 512 independent calibration H0, 1024 evaluation H0 and 384 H1 trials per recording case.
- 360 distinct noise stream seeds. Noise RMS remains fixed while source and reflected amplitudes scale together.
- All 164 MATLAB tests passed. Final Code Analyzer inspection found zero issues. An initial plotting keyword-alignment finding was corrected; no numerical processing changed.
- Independent CSV audits verified counts, rate/interval bounds, fixed per-case Pfa/threshold/noise, joint-event containment, source scaling, seeds and every grid-limit classification.
- Full native checkpoint/trial audit and independent manual scans are retained in the verification record.
- Plots were re-exported from saved results after contrast/style/alignment changes. The source hash conservatively includes plotting source, so rerunning scientific generation with the current plot source requires a fresh directory. The original source snapshot and figure-export provenance are retained.

[Methods and run instructions](water_operating_study.md) explain timing definitions, SNR conventions and limits.

Saved run: `results/water_operating/bounded_20261107/`. Important outputs:

- [Timing atlas](../results/water_operating/bounded_20261107/gate_timing_atlas.csv)
- [All operating metrics](../results/water_operating/bounded_20261107/operating_summary.csv)
- [Operating brackets](../results/water_operating/bounded_20261107/operating_limits.csv)
- [Cylinder joint-success curves](../results/water_operating/bounded_20261107/figures/level_jointRate_stacked-staggered_1000Hz.png)
- [Cylinder clean-gate atlas](../results/water_operating/bounded_20261107/figures/timing_atlas_stacked-staggered_1000Hz.png)

Tank depth and coefficients remain hypothetical. There is no tube/casing response, full reverberant field, blind timing estimator, uncertain source-phase ensemble or calibrated submerged sensor response. No absolute hardware detection limit is claimed. The research profile was not run.
