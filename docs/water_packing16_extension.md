# Add 16 and 32 per ring or strand at matched total count

```matlab
addpath("config","src");
study = runWaterPacking16Extension(referenceDirectory,newOutputDirectory);
```

The reference is the completed 60/100/150 mm water study with packing 4/8.
New calculations add packing 16 at N=32 and 64 and packing 32 at N=64, all four designs, seven
frequencies, six main SNR levels and two separate stress levels. The existing
reference tables are loaded unchanged, never overwritten. New source/config
snapshots and checkpoints are retained. New dataset seeds are disjoint; the
old packing-4/8 seed mapping and coordinates are unchanged and regression-tested.

N=16 at 16 per ring gives one planar ring and cannot span a nonzero matched
height, so it is not included in stacked comparisons. The double helix also
requires N>=32 to provide a complete 16-sample angular set on each strand.
Three-way comparisons use N=32 (packing 4/8/16); four-way comparisons use
N=64 (packing 4/8/16/32). Old N=16 packing-4/8 rows remain explicitly unmatched
context. P32/N32 is also excluded: one stacked ring cannot span the specified
height, and a double helix would have fewer than 32 sensors per strand.

Stacks use 16 microphones per ring (two rings for N32, four for N64), or 32
microphones per ring (two rings for N64). Helices use 16 or 32 samples per
revolution per strand, rather than microphones at one height.
Pitch and turns vary with the existing sampling definition. At equal N and
height, denser rings mean fewer vertical levels; azimuth gains can trade off
against zenith accuracy or ambiguity. This is not a test of density alone with
all other spatial sampling held constant.

New conditions: 1512 main +504 stress =2016, 36 geometries, 9,676,800 projected
observations including calibration. Combined: 4536 main +1512 stress, 108
geometries. Same c=1480 m/s nominal water, 42.926 mm sensor-position diameter,
50 ms known-tone method, 28 source directions, 1000 calibration H0, 1000 H0
evaluation and 2800 H1 per condition. Missing underwater sensor/membrane/tank
physics and hardware-fit limitations remain. Neither old nor new results
establish a minimum required sensor count or a 1 kHz operating guarantee.

128 sensors are intentionally outside this extension. They can be a later
exploratory count to study diminishing returns, but the milestone prototype
specifies 64 channels. A larger ideal count does not enlarge the diameter,
remove structural ambiguities, or verify hardware packaging/acquisition.
