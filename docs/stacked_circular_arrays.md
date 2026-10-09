# Stacked circular arrays

Stacked circular geometry is opt-in. The existing linear, circular and deterministic two-ring **planar** generators and their diameter meaning are unchanged. `multiple-ring` still means concentric rings in the x-y plane, not a stack.

## Configure and generate

All lengths are meters and all configuration angles are degrees. The example settings are hypothetical geometry choices, not optimized designs or measured hardware.

```matlab
addpath("src", "config");
array = stackedCircularArrayConfig();
array.numSensors = 16;
array.stackedCircular.numRings = 2;
array.stackedCircular.ringRadius_m = 21.463e-3;
array.stackedCircular.axialSeparation_m = 30e-3;
array.stackedCircular.totalHeight_m = [];
array.stackedCircular.angularOffset_deg = 0;
array.stackedCircular.arrangement = "staggered"; % or "aligned"
array.cylindricalConstraints.maxRadialDiameter_m = 42.926e-3;
array.cylindricalConstraints.maxAxialHeight_m = 30e-3;
array.cylindricalConstraints.maxPairwiseSeparation_m = Inf; % optional extra bound
[positions_m, geometry] = generateConfiguredArrayGeometry( ...
    array, array.numSensors, "stacked-circular");
writeGeometryOutputs({geometry}, fullfile("results", "my_stack"));
```

For total height instead, set `axialSeparation_m=[]` and `totalHeight_m=H`. Exactly one parameter must be nonempty. With K rings, `H=(K-1)*separation`; a single ring always has zero actual height. A nonzero total height is rejected for K=1. A supplied separation for K=1 has no adjacent-ring effect.

| Setting | Meaning |
|---|---|
| `numSensors` | Total count for standalone geometry; detection studies use `cfg.array.sensorCounts` |
| `numRings` | Number of coaxial circular rings |
| `ringRadius_m` | Common ring radius; no radius is inferred from legacy maximum diameter |
| `axialSeparation_m` | Uniform distance between adjacent ring planes |
| `totalHeight_m` | End-ring axial span, an alternative to separation |
| `angularOffset_deg` | Progressive phase increment between rings |
| `arrangement` | Aligned phase rule or alternating half-pitch staggered phase rule |
| `maxRadialDiameter_m` | Cylinder envelope width about the declared z axis |
| `maxAxialHeight_m` | Maximum z span |
| `maxPairwiseSeparation_m` | Optional additional Euclidean 3D aperture bound; Inf disables it |

The reusable `generateStackedCircularArray(N, options)` returns coordinates and ordering metadata without imposing application bounds. `generateConfiguredArrayGeometry` generates and enforces the selected layout's explicit constraints. The old three-argument `generateArrayGeometry` remains the planar interface, preserving existing callers. No existing config field is renamed or reinterpreted.

## Allocation, centering and sensor ordering

Ring j receives `floor(N/K)` sensors, plus one if `j <= mod(N,K)`. Remainders therefore go to the lowest rings first. For example N=10, K=3 gives **[4,3,3]**, not padding, duplication or discarding microphones.

Positive-radius circular rings require at least two sensors each, so `N >= 2K`. A singleton on a nonzero-radius circle cannot independently be centered on the shared axis; such allocations are explicitly rejected. At radius zero, exactly one microphone per ring is permitted (`N=K`), giving an axial-line limit; additional microphones would coincide and are rejected. K cannot exceed N.

Rings are ordered from lowest to highest z. Channels then proceed counterclockwise within each ring viewed from +z, starting at its phase. Phase of ring j is:

- Aligned rule: `(j-1)*angularOffset_deg`.
- Staggered rule: `(j-1)*angularOffset_deg + mod(j-1,2)*180/n_j`, where n_j is that ring's count.

The stagger alternates between unshifted and half-pitch rings rather than accumulating half-pitches over every ring. Equal populations with aligned rule and zero progressive offset produce aligned vertical columns. Unequal populations cannot align all channels, even under the aligned phase rule; `angularOffset_deg` intentionally rotates successive rings in either arrangement.

Ring planes are uniformly spaced, then all coordinates are translated by the arithmetic sensor centroid. Output is centered N-by-3 `[x,y,z]` in meters; +z is upward, azimuth starts at +x toward +y. Unequal populations can move the sensor centroid away from the initial envelope midpoint. Centering preserves radius, separations and axial height, but the final envelope z midpoint need not be zero. Both centroid shift and envelope midpoint are saved. For [4,3,3] at 15 mm separation, final ring z values are **[-13.5,1.5,16.5] mm**, giving a 30 mm span and centroid zero.

The channel and ring tables save channelIndex, ringIndex, indexInRing, angle, ring population, z and phase. Reference microphone 1 remains the first channel in this ordering, not a selected best microphone.

## Constraints and dimensions

`validateArrayDiameter` still measures and bounds the **maximum Euclidean pairwise distance** in 3D. Existing planar studies retain that interpretation of `maxDiameter_m`.

Cylindrical layouts instead require separate explicit bounds:

- Radial diameter: `2*max(hypot(x,y))`, a cylinder envelope about the declared z axis.
- Axial height: `max(z)-min(z)`, the occupied end-ring span.
- Maximum pairwise separation: `max(norm(p_i-p_j))`, reported separately and optionally bounded.

Radial diameter is not the maximum projected x-y pair distance; odd ring populations can make those different. Both are reported. A 42.926 mm radial diameter and 30 mm stack height may yield a 3D pair distance greater than 42.926 mm. The old pairwise diameter is never silently treated as cylinder width, and cylindrical layouts are never rescaled to make a constraint hold. If an overall aperture bound is also required, set the optional pairwise limit explicitly.

Bounds use the existing project numerical tolerance `max(1e-12 m,100*eps(bound))`. Coincident/near-coincident sensors within the analogous geometry tolerance are rejected; separation, radius or offset is not adjusted to make the layout unique. Zero-height aligned stacks generally collide and are rejected. A zero-height two-ring staggered layout with equal populations can reduce to an interleaved planar circle. One ring reduces to a planar circle; zero radius with one sensor per separated ring reduces to an axial line.

## Reports, spacing and plots

`calculateGeometryMetrics` reports radial diameter, height, maximum 3D pair and maximum projected pair distance. It saves all pair distances and the nearest-other-sensor distance for every microphone. Summary distributions give count, minimum, median, p95, maximum and mean for:

- All unordered pairs.
- Nearest neighbor per sensor (one sample per sensor; mutual neighbors count twice).
- Within-ring pairs.
- Between-ring pairs.
- Pairs between adjacent ring planes, including lateral offsets.
- Adjacent circumferential neighbors, with each unordered edge counted once.

Empty sets have count zero and NaN statistics. A single microphone has undefined nearest-neighbor spacing, rather than a fabricated zero neighbor distance. The helper requires contiguous ring channel blocks in circular order when ring indices are provided. Planar legacy layouts report general pair and nearest-neighbor sets without inventing ring identities.

`writeGeometryOutputs` exports geometry_summary.csv, per-layout coordinate/ring/pair/nearest/spacing CSVs, a geometry_report.md, and PNG plus vector PDF plots. Plots use equal x/y/z scaling, axes in millimeters, channel labels, radial-diameter and height dimensions, and a dashed true maximum pair. Original positions and configurations remain in meters in MAT and CSV files.

Reproduce the focused checks and examples:

```matlab
addpath("simulations");
runStackedGeometryVerification
```

New examples are under `results/stacked_geometry/aligned`, `staggered`, and `uneven`; a restricted processing example is under `azimuth_only_smoke`. Older audit records are in the [verification archive](validation.md#archives-and-restoration). The verification entry point recreates `results/stacked_geometry_validation` when run. Earlier power-accounting/descriptive study results remain separate.

## Detection integration and processing restriction

```matlab
cfg = detectionStudyConfig("smoke");
a = stackedCircularArrayConfig();
cfg.array.shapes = "stacked-circular";
cfg.array.sensorCounts = [8,16];
cfg.array.stackedCircular = a.stackedCircular;
cfg.array.cylindricalConstraints = a.cylindricalConstraints;
cfg.output.directory = fullfile("results", "my_stacked_detection");
results = runDetectionStudy(cfg);
writeDetectionStudyOutputs(results, string(pwd));
```

You can mix the stacked shape with legacy detection-study shapes if all requested counts satisfy each generator. `cfg.array.maxDiameter_m` retains its legacy pairwise meaning for planar shapes; stacked geometry uses the explicit cylinder group. Detection propagation now bounds record duration using the actual stack's 3D extent, so tall arrays do not inherit an insufficient planar cropping bound. Existing planar propagation arithmetic remains unchanged.

The source propagates using actual 3D point-to-microphone distances, but both existing estimators scan **horizontal azimuth only**, with direction vectors `[cos(az);sin(az);0]`. Their steering weights ignore z in that dot product. There is no elevation scan, elevation estimate or total 3D localization error. Stack results, scientific CSVs, MAT metadata and generated reports identify this restriction. Merely adding vertical sensor coordinates does not demonstrate improved elevation localization. Scalar nearest-spacing/wavelength flags remain legacy diagnostics, not a complete 3D spatial-aliasing analysis.

The fixed-matrix design study and customer benchmark remain planar; their requirements and diameter contract are unchanged. A configurable stacked detection study is available, not an expanded or reinterpreted customer qualification study. The separate [3D comparison study](array_comparison_3d.md) now implements joint azimuth/elevation steering and matched planar/stacked comparisons. The horizontal restriction above still applies to the historical detection path and saved stacked results, not the new opt-in comparison path.
