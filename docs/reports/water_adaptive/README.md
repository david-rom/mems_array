# MEMS array adaptive-processing report

Six-page Halliburton discussion report based on the verified November 10, 2026
bounded simulation. No simulations were rerun to produce this document.

Open `main.tex` in the Codex LaTeX editor, or compile from this folder with
`tectonic main.tex` / `xelatex main.tex`. Keep `figures/` alongside the main file.
The compiled, visually reviewed deliverable is `mems_array_progress.pdf`.

`data/summary.csv` and `data/frozen.csv` are byte-for-byte copies from
`results/water_adaptive/bounded_20261110_complete/` in the MEMS-array repository.
`data_manifest.json` records their original relative paths and SHA-256 hashes.

To reproduce the report assets without rerunning the experiment:

1. Run `generate_tables.py` with Python, pandas and NumPy. It regenerates the
   table fragments and updates the marked table rows inside `main.tex`.
2. Run `generate_figures` in base MATLAB. It exports the two vector PDF figures
   using explicit print colors, independent of the desktop's graphics theme.
3. Compile the LaTeX source again. The report was compiled successfully with
   the Codex desktop editor and all six rendered pages were visually checked.

The report distinguishes known timing from blind timing estimation, declared
source count from MDL estimates, and timing benefits from adaptive-weighting
benefits. Rates are descriptive case averages; they are not hardware validation
or population-level performance claims.

The complete canonical numerical dataset, matched snapshots and saved source
provenance are downloadable from the
[November 10 release](https://github.com/david-rom/mems_array/releases/tag/snapshot-2026-11-10).
Extract the archive at the repository root to restore the canonical `results/` path.
