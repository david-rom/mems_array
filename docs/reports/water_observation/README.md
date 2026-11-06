# Water sensor allocation and observation time

Start with [the illustrated report](water_sensor_and_duration_comparisons.pdf).
The standalone LaTeX source embeds the chart data. Main and stress results remain
separate in the four CSV files. The original report provenance and quality-check
records are preserved unchanged.

The duration experiment tests a stationary, known-frequency 1 kHz tone over
50, 100, 250, 500, 1000 and 2000 ms, across 108 geometries. These are ideal
simulations, not measured underwater MEMS performance. Tank reflections, tube
response, waterproofing transfer, channel mismatch and source motion are omitted.

The complete pre-implementation output snapshot, including saved study files,
checkpoints, handoffs, reports and implementation snapshots, is available in the
[November 5 GitHub release](https://github.com/david-rom/mems_array/releases/tag/snapshot-2026-11-05).
Its manifest and SHA-256 checksums identify the archived files. Transient Python
caches and report-rendering scratch directories are excluded.

The original report provenance contains source-machine paths; those are historical
records, not required runtime locations. Extract study archives into a chosen data
directory and supply that path explicitly to the documented study entry points.
