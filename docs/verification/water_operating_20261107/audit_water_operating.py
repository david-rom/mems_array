from pathlib import Path
import csv, math, json
from collections import defaultdict, Counter

folder=Path(__file__).resolve().parents[3]/'results/water_operating/bounded_20261107'
def read(name):
    return list(csv.DictReader((folder/name).open()))
a=read('gate_timing_atlas.csv'); s=read('operating_summary.csv'); l=read('operating_limits.csv'); p=read('sweep_plan.csv')
assert (len(a),len(s),len(l),len(p))==(4320,840,60,120)
number=lambda r,k:float(r[k])
flag=lambda r,k:r[k] in ['1','true']
for r in a:
    for k in ['fullDirectSampleFraction','anyDirectSampleFraction','reflectedSampleFraction','cleanAllSensorSampleFraction','echoOnlySampleFraction','noSignalSampleFraction']:
        assert 0<=number(r,k)<=1
    assert number(r,'cleanPrefixOverlap_s')<=number(r,'actualDuration_s')+1e-12
    assert math.isclose(number(r,'actualCycles'),1000*number(r,'actualDuration_s'),abs_tol=1e-12)
    if flag(r,'fullyCleanGate'):
        assert number(r,'fullDirectSampleFraction')==1 and number(r,'reflectedSampleFraction')==0
seeds=[int(r[k]) for r in p for k in ['calibrationSeed','evaluationH0Seed','h1NoiseSeed']]
assert len(seeds)==len(set(seeds))
cases=defaultdict(list); groups=defaultdict(list)
for r in s:
    cases[int(r['caseIndex'])].append(r); groups[int(r['caseGroupIndex'])].append(r)
    for k in ['pd','pfa','bothAxisRate','jointRate','angularSuccessRate']:
        assert 0<=number(r,k)<=1
        lower=k+'Lower95'; upper=k+'Upper95'
        assert number(r,lower)-1e-12<=number(r,k)<=number(r,upper)+1e-12
    assert number(r,'jointRate')<=min(number(r,'pd'),number(r,'bothAxisRate'))+1e-12
    assert math.isclose(20*math.log10(number(r,'sourceRmsAt1m_Pa')/number(r,'fixedNoiseRms_Pa')),number(r,'sourceReferenceSNR_dB'),abs_tol=1e-10)
    assert int(r['numInputH1'])==384 and int(r['numEvaluatedH1'])==384
    assert int(r['numCalibrationH0'])==512 and int(r['numEvaluationH0'])==1024
for rs in cases.values():
    assert len(rs)==7
    for k in ['threshold','pfa','fixedNoiseRms_Pa']:
        assert len({r[k] for r in rs})==1
for r in l:
    rs=groups[int(r['caseGroupIndex'])]; passed=[]
    levels=sorted({number(x,'sourceReferenceSNR_dB') for x in rs})
    for level in levels:
        subset=[x for x in rs if number(x,'sourceReferenceSNR_dB')==level]
        assert len(subset)==2
        passed.append(all(number(x,'pdLower95')>=.9 and number(x,'jointRateLower95')>=.8 and number(x,'pfaUpper95')<=.1 for x in subset))
    first=next((i for i in range(len(levels)) if all(passed[i:])),None)
    expected='not-demonstrated-on-tested-grid' if first is None else 'met-at-lowest-tested-level' if first==0 else 'bracketed-on-tested-grid'
    assert r['status']==expected
    if first is not None:
        assert number(r,'upperTestedSNR_dB')==levels[first]
        if first>0: assert number(r,'lowerTestedSNR_dB')==levels[first-1]
report={'atlas_direction_rows':len(a),'operating_summary_rows':len(s),'operating_limit_rows':len(l),
        'unique_noise_streams':len(seeds),'limit_status_counts':dict(Counter(r['status'] for r in l)),
        'minimum_observed_pfa':min(number(r,'pfa') for r in s),'maximum_observed_pfa':max(number(r,'pfa') for r in s),
        'all_numeric_checks_passed':True}
(folder/'output_audit_recheck.json').write_text(json.dumps(report,indent=2))
print(json.dumps(report,indent=2))
print('\nCYLINDER 20ms burst: averages across two noise replicates')
for cond in ['direct-r1','echo-2ms','echo-10ms','tank-r0p5','tank-r1p4']:
    for gate in [.001,.005,.02]:
        rs=[r for r in s if r['configurationId']=='stacked-staggered' and r['conditionId']==cond and number(r,'burstDuration_s')==.02 and number(r,'gateDuration_s')==gate and number(r,'sourceReferenceSNR_dB')==-15]
        print(cond,gate,{k:round(sum(number(r,k) for r in rs)/len(rs),4) for k in ['pd','pfa','bothAxisRate','jointRate','meanAngularError_deg']})
