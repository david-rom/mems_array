# Halliburton presentations

[Current concise presentation](halliburton_1khz_localization_concise.pptx) is the
three-slide 1 kHz customer deck prepared November 10, 2026. It covers array
size/wavelength/phase, matched full-window versus gated DAS, and proposed method
comparisons. The editable chart reports simulated mean total angular error,
not localization success or measured hardware performance.

Its 5 ms / 1 ms windows, repeated snapshots and -15 dB source-reference SNR belong
to `results/water_adaptive/bounded_20261110_complete/`. The chart combines four
datasets (48 H1 trials) per displayed condition. Known arrival timing and the
simplified reflection model limit the result. Both bar series use DAS.

[Presenter guide](../reports/halliburton_presenter_guide/halliburton_presenter_guide.pdf)
explains each slide, assumptions, timing, methods, confidence intervals and FAQs.
[Replacement software text](software_validation_and_planned_work.md) supplies
concise wording for the surrounding project slides.

## Earlier progress presentation

[Earlier edited presentation](mems_simulation_direction_with_reflection_data.pptx)
includes the reference-prototype conclusion and reflection results at position 12.
Its 1 kHz, 50 ms, -15 dB cases differ from both the current adaptive comparison and
the earlier -25 dB duration study. Do not pool these protocols.
Earlier variants remain in the November 8 snapshot release archive.
