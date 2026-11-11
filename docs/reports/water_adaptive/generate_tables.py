"""Reproduce LaTeX tables from the immutable saved case summaries."""
from pathlib import Path
import re
import pandas as pd
import numpy as np

ROOT = Path(__file__).resolve().parent
t = pd.read_csv(ROOT / 'data' / 'summary.csv')
names = {
    'delay-and-sum': 'DAS', 'gated-delay-and-sum': 'Gated DAS',
    'fourier-full': 'Complete Fourier', 'differential': 'Constrained differential',
    'mvdr': 'MVDR', 'capon': 'Capon', 'music-known': 'MUSIC: declared count',
    'music-mdl': 'MUSIC: MDL count', 'gated-mvdr': 'Gated MVDR',
    'music-mvdr': 'MUSIC-directed MVDR', 'fourier-mvdr': 'Fourier MVDR',
}
rows = []
for method, label in names.items():
    r = t[t.method == method]
    snr = r.outputSnrMedian_dB.median() if r.outputSnrMedian_dB.notna().any() else np.nan
    snr_text = '--' if np.isnan(snr) else f'{snr:.2f}'
    rows.append(f'{label} & {r.meanAngularLoss_deg.mean():.2f} & '
                f'{100*r.detectionProbability.mean():.1f} & {100*r.falseAlarmProbability.mean():.1f} & '
                f'{100*r.jointSuccess.mean():.1f} & {snr_text} \\\\')
(ROOT / 'tables' / 'overall.tex').write_text('\n'.join(rows)+'\n')

frozen = pd.read_csv(ROOT / 'data' / 'frozen.csv').set_index('method')
rows = []
for method, label in names.items():
    r = t[t.method == method]
    loading = '--' if method in ['delay-and-sum','gated-delay-and-sum','fourier-full','differential'] else f'{frozen.loc[method,"loading"]:g}'
    order = '1' if method == 'fourier-mvdr' else '--'
    rows.append(f'{label} & {loading} & {order} & {1000*r.fitRuntime_s.mean():.2f} & '
                f'{1000*r.medianRuntime_s.mean():.2f} \\\\')
(ROOT / 'tables' / 'runtime.tex').write_text('\n'.join(rows)+'\n')

stages = [('direct','Direct'),('echo-2ms','Echo: 2 ms'),('echo-strong-1ms','Echo: 1 ms, strong'),
          ('tank-first-order','Tank: first order'),('channel-mismatch','Channel mismatch'),
          ('independent-source','Independent source'),('strong-interference','Strong interference')]
rows = []
for stage, label in stages:
    cells = [label]
    for method in ['delay-and-sum','gated-delay-and-sum','mvdr','music-known']:
        r=t[(t.stage == stage) & (t.method == method)]
        cells.append(f'{r.meanAngularLoss_deg.mean():.2f}')
    rows.append(' & '.join(cells)+' \\\\')
(ROOT / 'tables' / 'conditions.tex').write_text('\n'.join(rows)+'\n')
print('Generated three tables from',len(t),'case/method rows.')

# Inline generated rows so the main source is portable across TeX alignment
# implementations. Markers allow deterministic regeneration after data updates.
main = ROOT / 'main.tex'
source = main.read_text(encoding='utf-8')
for name in ['overall', 'runtime', 'conditions']:
    rows = (ROOT / 'tables' / f'{name}.tex').read_text()
    block = f'% BEGIN GENERATED {name}\n{rows}% END GENERATED {name}'
    token = '\\input{tables/' + name + '.tex}'
    if token in source:
        source = source.replace(token, block)
    else:
        pattern = rf'% BEGIN GENERATED {name}\n.*?% END GENERATED {name}'
        source = re.sub(pattern, lambda match: block, source, flags=re.S)
main.write_text(source, encoding='utf-8')
