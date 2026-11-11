# Halliburton presenter guide

Nine-page preparation guide for the final concise three-slide customer deck.
Includes physics, narrowband DAS, burst/gate/snapshot timing, reflection results,
method comparisons, metrics/confidence intervals and suggested speaking notes.
No new scientific simulations were run for the guide.

Compile `main.tex` with `tectonic main.tex` or `xelatex main.tex`.
The delivered PDF was compiled with Tectonic 0.17.0; all nine rendered pages were
visually inspected. The final TeX run had no overfull-box warnings.

Evidence: `results/water_adaptive/bounded_20261110_complete/`, the methods/findings
in `docs/water_adaptive_*.md`, and the report under `docs/reports/water_adaptive/`.
The benchmark uses known timing, three held-out directions, two device/noise
realizations and hypothetical water propagation; it is not hardware validation.
