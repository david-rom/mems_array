# MATLAB array study app

## Launch

In the MATLAB Command Window:

```matlab
cd("path/to/mems_array");
run("simulations/openArrayComparisonApp.m");
```

The app opens without starting a simulation. It uses base MATLAB `uifigure`,
native sortable tables, axes and file dialogs; no new toolbox is required.
The project targets R2022b or newer; execution is verified on R2026a only.

## Configure and run

Choose a small, medium, or ring-sweep preset, or select custom and edit settings. Layouts
support multiple selection. Number lists accept whitespace/commas and safe
`start:step:stop` ranges, e.g. `8 16` or `-30:5:-15`; they do not evaluate MATLAB
expressions. Each axis is limited to 10000 parsed values. Geometry lengths in
the controls are explicitly millimetres, converted to metres internally.

Controls cover layouts, microphone counts, radial diameter, stack ring counts and
height, frequencies, input SNR, source azimuth/elevation, joint scan axes,
calibration/evaluation H0 counts, H1 trials per direction, seed, output folder
and optional vector PDF output. Existing hidden configuration fields (sound
speed, source level/range, record duration, detectors, confidence level, etc.)
are retained when loading a configuration; the GUI does not silently replace
them with defaults. The displayed source and scan axes must cover both hemispheres.
An unchanged loaded paired-grid order is preserved; editing scan axes builds
their Cartesian product, with one point per pole.

Small uses the established 16-block smoke workload: four layouts, N=8, 1/10 kHz,
two SNRs, four source directions, 40 calibration H0, 40 evaluation H0 and four
H1 trials per direction (1536 independent observations total). Medium has
N=8/16, SNR -30/-20/-10 dB, 200 calibration H0, 200 evaluation H0 and 20 H1
trials per direction: 48 blocks and 23040 independent observations. Medium is
a bounded preset, not a guaranteed precision level. No GUI action selects or
automatically launches the existing full research matrix.

Select **Validate / preview** to check the configuration and inspect each block,
actual dimensions, record duration, total observations, scan size and expected
direction-table rows. This creates no files and runs no simulations. There is
no guessed pre-run duration; workload depends on count, scan density and record
length. Review the workload before explicitly choosing Run.

**Run new study** requires a new/empty result location, preventing accidental
overwriting of completed results. **Resume** reuses only compatible checkpoints
and runs missing blocks. Changing scientific settings or any source/config text
is rejected by the existing checkpoint validation; use a new output folder.
Small/medium presets default to separate `app_small`/`app_medium` directories.
Do not use Run to overwrite historical `smoke` results.

Execution is serial. Optional progress callbacks service MATLAB UI callbacks
between observations (`drawnow limitrate`) and update block/observation status.
**Stop** requests cancellation at the next observation boundary, retaining
completed block checkpoints. The unfinished block reruns from deterministic
seeds on Resume. Stop is not an interruption inside one FFT, steering operation
or file export; large single observations/exports can delay responsiveness.
Closing during a run requests Stop and defers window disposal until unwind.
Settings are disabled while a study runs, and execution errors are displayed
without modifying previous completed scientific data. Block timings include
UI callback servicing when callbacks are enabled and are not directly equal to
headless timings. Callback functions are never included in scientific settings.

## Save/load and inspect results

**Save settings** writes validated versioned JSON (schema 1), atomically.
**Load settings** restores configuration types, numeric row axes and precision,
validates the complete settings and refreshes the preview. Share that JSON with
group members; use their own output location if a saved absolute path points to
another computer. Programmatic helpers are `saveArrayComparisonConfiguration`
and `loadArrayComparisonConfiguration`.

**Load results MAT** reads a saved `array_comparison.mat` and fills the views
without simulation or checkpoint reuse. It does not replace current study
settings. This includes earlier saved smoke MAT data even though old checkpoint
source keys cannot resume under newer code. Raw/reference data is unchanged.

The **Master direction table** has exactly one row per layout/count/frequency/
SNR/source azimuth/source elevation/detector. It retains all original summary
columns and adds ring count, source range, scan size, reference microphone,
calibration count and the shared-H0 indicator. It includes geometry dimensions,
trial/detection counts, Pd/Pfa with Wilson bounds, all-trial and detection-conditioned
vertical/total median/p95 errors, missing counts, SNR/gain, planar sign ambiguity,
sampling diagnostics and block/detector/localization timing. Native header
sorting changes display order; dropdowns select exact conditions with no averaging
or recomputation. **Export direction CSV** exports the filtered rows at full
precision; it need not follow a visual header-sort order.
Numeric filter and chart keys retain full precision, including decimal source
angles, frequencies and SNRs.

### Display modes and missing results

Both interfaces start with **Benchtop**, direction-specific rows and the
**beamformed-target-bin** detector selected. Benchtop shows layout/count,
frequency/SNR, source angles, all-trial vertical/total median/p95, gain versus
the same-bandwidth reference and planar above/below ambiguity.
**Detection** shows Pd and Pfa together, their Wilson bounds, calibration and
evaluation counts and detection/false-alarm counts. **All columns** reveals all
metrics and metadata. Detector selection remains available; use Detection or
All columns when viewing multiple detectors to identify their rows. Direction
estimates are shared across detectors; gain depends on the selected processing
method. The geometry/trial summary records active filters and dimensions by
layout/count without summing repeated H0 counts.

These modes affect presentation only. Full master/pooled tables remain intact;
CSV export includes every column of the filtered rows, regardless of mode.
Native table cells retain numeric values for sorting and use general numeric
formatting so small nonzero values do not appear as zero.

True zero errors have explicit median/p95 zero labels and baseline markers in
charts. Unavailable or undefined values display **N/A**, never zero. Both
median and p95 remain identifiable when both are zero or missing. A pooled
summary has no single source angle; detected-only errors can be undefined
when no eligible finite estimates exist. Missing counts and finite counts in
All columns help interpret other unavailable metrics. A filter with no rows
has a separate “No rows match” message; a matched chart with no finite metric
values states that the metric is unavailable. CSV/MAT values and missing-value
representations are not rewritten for display.

The **Pooled summaries** tab is separate. Count/frequency/SNR/detector filters
apply; source-angle filters intentionally do not apply. Do not combine direction
and pooled rows. H0 counts/rates repeat across direction rows within a block;
never sum those copies as independent noise observations. **Export pooled CSV**
exports that filtered view separately.

**Comparison charts** have independent controls for one count, frequency, SNR,
detector and source direction or pooled mixture. They show one row per layout,
with no averaging across mismatched conditions. Detection/Pfa charts show Wilson
intervals; vertical/total charts show all-H1 median and p95 as separate bars.
Gain and output SNR show finite-value medians. A p95 error is not a worst-case
maximum or confidence bound. Above/below ambiguity remains explicit in the data.

## Offline HTML and master CSV

Every current comparison run exports:

- `master_comparison.csv`: all direction-specific rows and relevant metadata.
- `pooled_comparison.csv`: pooled summaries, separate from the master data.
- `dashboard.html`: self-contained snapshot with no server, external resources
  or network requests. It embeds the full master and pooled data.

Use **Export / open HTML** to save a viewer for loaded results and open it in
the default browser. This exports the complete loaded study, independent of
current table filters. The HTML viewer has its own conditions/view/direction
controls, sortable column headers, the three display modes and matched charts.
Its initial view is direction-specific with the beamformed detector selected; **Show all rows** switches to the
complete direction table. **Download filtered CSV** preserves numeric values;
display rounding only affects the visible text. An exported HTML file is a
snapshot and must be regenerated to show new study results. Sharing it shares
the embedded results. Standard HTML/CSV exports are separate from reference MAT
data and do not hand-edit derived science tables.

```matlab
addpath("src");
saved = load("results/array_comparison_3d/smoke/array_comparison.mat", "results");
writeArrayComparisonDashboard(saved.results, "my_comparison_dashboard.html");
web("my_comparison_dashboard.html", "-browser");
```

## Tests and validation

`TestArrayComparisonApp` checks safe parsing, JSON fidelity, workload counts,
invalid settings, native app execution, GUI filtering, exact table values,
CSV/HTML payloads, checkpoint resume, duplicate-key rejection, progress
cancellation and real timer callbacks to the app Stop control. Tests do not
require historical saved data. All routine matrices are small and deterministic.

`runArrayComparisonAppVerification` runs the 16-block small study through the
native app in a dedicated current-source folder, validates settings round-trip,
all checkpoint reuse and 192 master/48 pooled rows, checks the existing saved
smoke science when available, and exports a UI preview. It never launches full.
See [validation.md](validation.md) for executed evidence and remaining limits.

## Total microphones versus stacked ring count

Select the **ring-sweep** preset to compare total microphone counts `16 32 64`
with stack ring counts `2 4 8`, at 10 kHz and the small preset's two SNRs.
The preset has 48 blocks and 4608 independent observations; it is a workflow
baseline, not enough evidence to select an optimal hardware design.
Use **custom** for different axes. Both count fields accept lists and ranges.
The single circular ring and planar concentric rings run once per count; they
are not repeated for each stack ring count.

Microphone count means total channels across the entire array. For example,
N=32 produces 16 microphones/ring for K=2, eight/ring for K=4 and four/ring for
K=8. Radial diameter and total stack height are held fixed. Axial ring spacing
is height/(K-1), so it decreases as rings are added. Uneven divisions use the
existing floor(N/K) allocation, with extras on the lowest rings. Every requested
combination must satisfy N >= 2K; invalid combinations are rejected before output.
Aligned stacks have exact angular alignment only when ring populations are equal.

Tables and CSVs retain `ringCount`; the Rings filter selects it explicitly.
Chart bars label each layout and K separately. Exported ring-sweep PNG/PDF maps
show N against K for each stacked layout, frequency and SNR, with detection,
azimuth p95, total median error and same-bandwidth SNR gain. No cells are averaged
across different layouts, frequencies, SNRs or ring counts.

Start a new output directory after this update. Old scalar-ring settings and saved
results can still be loaded, but v1 checkpoints cannot resume under the new
v2-ring-sweep identity. Historical results are not overwritten or relabeled.

For a scripted run from the repository root:

```matlab
run("simulations/runArrayRingSweep.m")
```

The scripted entry point creates a fresh UTC-timestamped output folder on each
run. To resume, load its saved configuration into the app and use **Resume**
without changing the scientific configuration or source.
