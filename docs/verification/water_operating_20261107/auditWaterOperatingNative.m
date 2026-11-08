projectRoot=fileparts(fileparts(fileparts(fileparts(mfilename("fullpath")))));
cd(projectRoot);
addpath('src','config');
folder='results/water_operating/bounded_20261107';
plan=load(fullfile(folder,'prespecified_plan.mat'));
completed=load(fullfile(folder,'completed_water_operating.mat'));
assert(completed.study.planHash==plan.planHash);
for k=1:height(plan.sweepPlan)
    saved=load(fullfile(folder,'sweep',sprintf('case_%04d.mat',k)));
    assert(saved.planHash==plan.planHash);
    assert(isequal(saved.identity,plan.sweepPlan(k,:)));
    assert(isequal(size(saved.noise{1}),[64,512]));
    assert(isequal(size(saved.noise{2}),[64,1024]));
    assert(isequal(size(saved.noise{3}),[64,384]));
    assert(~isequal(saved.noise{1}(:,1),saved.noise{2}(:,1)));
    assert(~isequal(saved.noise{2}(:,1),saved.noise{3}(:,1)));
    for level=1:7
        r=saved.results{level}; row=saved.summary(level,:);
        assert(height(r.trials)==384);
        assert(isequal(r.trials.detected,r.trials.statistic>row.threshold));
        assert(isequal(r.trials.jointSuccess,r.trials.detected & r.trials.bothAxisSuccess));
        assert(mean(r.trials.detected)==row.pd);
        assert(mean(r.trials.jointSuccess)==row.jointRate);
        assert(isequal(r.calibrationStatistics,saved.results{1}.calibrationStatistics));
        assert(isequal(r.evaluationH0Statistics,saved.results{1}.evaluationH0Statistics));
    end
    if ismember(k,[1,7,35,61,89,120])
        signal=saved.signal; cfg=signal.cfg;
        n=signal.geometry.sensorCount;
        steering=exp(1i*2*pi*1000/cfg.environment.speedOfSound_mps* ...
            signal.geometry.sensorPositions_m*cfg.processing.grid.directionVectors);
        weights=conj(steering)/n;
        truthIndex=repelem((1:12).',32);
        level=7; gain=saved.summary.sourceAmplitudeGain(level);
        observations=signal.cleanCoefficients_Pa(:,truthIndex)*gain+saved.noise{3};
        manual=max(abs(observations.'*weights).^2/2,[],2);
        actual=saved.results{level}.trials.statistic;
        assert(max(abs(manual-actual))/max(1,max(abs(actual)))<1e-12);
        manualH0=max(abs(saved.noise{2}.'*weights).^2/2,[],2);
        assert(max(abs(manualH0-saved.results{level}.evaluationH0Statistics))<1e-12);
    end
end
fprintf('NATIVE_OPERATING_CASES_VERIFIED: %d\n',height(plan.sweepPlan));
fprintf('INDEPENDENT_MANUAL_SCANS_VERIFIED: 6\n');
record.originalNumericPlanHash=plan.planHash;
record.originalPlanCreatedUtc=string(plan.metadata.createdUtc);
record.figureSourceHashIncludesCosmeticChange=true;
record.change='Plot contrast, line styles and keyword alignment only; numerical results unchanged. Re-export saved completed MAT; new scientific run requires fresh directory.';
record.exportedUtc=string(datetime('now',TimeZone='UTC'));
record.plotSource=fileread(fullfile('src','plotWaterOperatingStudy.m'));
file=fopen(fullfile(folder,'figure_export_provenance.json'),'w');
fprintf(file,'%s',jsonencode(record,PrettyPrint=true)); fclose(file);
