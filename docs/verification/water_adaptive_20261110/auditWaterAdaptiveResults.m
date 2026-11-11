function audit = auditWaterAdaptiveResults(root, folder)
%AUDITWATERADAPTIVERESULTS Independent frozen-run artifact/equation audit.
arguments
    root (1,1) string
    folder (1,1) string
end
loaded=load(fullfile(folder,"study.mat")); study=loaded.study;
t=study.summary; trials=study.trials; cfg=study.configuration;
assert(height(t)==28*numel(cfg.adaptive.methods));
assert(numel(unique(t.datasetId))==28);
assert(all(t.jointSuccess<=t.detectionProbability));
assert(all(t.jointSuccess<=t.localizationSuccess));
for j=1:height(t)
    r=trials(trials.datasetId==t.datasetId(j) & trials.method==t.method(j),:);
    h1=r.hypothesis=="H1"; h0=~h1;
    assert(sum(h1)==t.evaluationH1Count(j) && sum(h0)==t.evaluationH0Count(j));
    assert(all(r.detected==(r.statistic>t.threshold(j))));
    assert(abs(mean(r.detected(h1))-t.detectionProbability(j))<1e-14);
    assert(abs(mean(r.detected(h0))-t.falseAlarmProbability(j))<1e-14);
    assert(abs(mean(r.detected(h1)&r.localizationSuccess(h1))-t.jointSuccess(j))<1e-14);
    if ismember(t.method(j),["music-known","music-mdl"])
        assert(all(isnan(r.outputSnr_dB)) && all(isnan(r.outputSinr_dB)));
    end
    if ismember(t.method(j),["music-known","music-mvdr"])
        assert(isscalar(unique(r.sourceCountUsed)));
        assert(all(r.sourceCountMode=="declared-arrival-count"));
    end
end
fourierError=0; seeds=[];
for id=unique(t.datasetId).'
    a=trials(trials.datasetId==id & trials.method=="delay-and-sum",:);
    b=trials(trials.datasetId==id & trials.method=="fourier-full",:);
    fourierError=max(fourierError,max(abs(a.statistic-b.statistic)./max(abs(a.statistic),realmin)));
    assert(all(a.selectedIndex==b.selectedIndex));
end
assert(fourierError<1e-12);
datasets=dir(fullfile(folder,"datasets","*.mat"));
for j=1:numel(datasets)
    d=load(fullfile(datasets(j).folder,datasets(j).name),"data","createdUtc");
    seeds=[seeds,d.data.seeds]; %#ok<AGROW>
    if d.data.partition=="evaluation", assert(d.createdUtc>=study.freezeTimeUtc); end
    assert(~isequal(d.data.full{1}(:,1),d.data.full{4}(:,1,1)));
end
assert(numel(unique(seeds))==numel(seeds));
manifest=readtable(fullfile(folder,"source_manifest.csv"),TextType="string",ReadVariableNames=true,Delimiter=",");
for j=1:height(manifest)
    path=fullfile(root,manifest.path(j));
    fid=fopen(path,"rb"); assert(fid>=0); bytes=fread(fid,Inf,"*uint8"); fclose(fid);
    digest=java.security.MessageDigest.getInstance("SHA-256"); digest.update(bytes);
    actual=lower(join(compose("%02x",typecast(digest.digest(),"uint8")),""));
    assert(actual==manifest.sha256(j));
end
% Direct formula audit of one MVDR/Capon record, without either scanner.
saved=load(fullfile(folder,"datasets","evaluation_001.mat"));
data=saved.data; g=saved.geometry; x=data.full{4}(:,:,1);
a=exp(1i*2*pi*1000/1480*g.sensorPositions_m*cfg.processing.grid.directionVectors);
c=study.frozen(string({study.frozen.method})=="mvdr");
r=data.full{1}*data.full{1}'/size(data.full{1},2);
r=(r+r')/2+c.loading*real(trace(r))/64*eye(64);
v=r\a; w=v./real(sum(conj(a).*v,1));
scores=mean(abs(w'*x).^2,2).'./real(sum(conj(w).*(r*w),1));
[mvdrScore,mvdrIndex]=max(scores);
row=trials(trials.datasetId=="evaluation_001" & trials.method=="mvdr" & trials.hypothesis=="H1",:);
assert(mvdrIndex==row.selectedIndex(1)); assert(abs(mvdrScore-row.statistic(1))<1e-10*max(1,mvdrScore));
c=study.frozen(string({study.frozen.method})=="capon");
r=x*x'/size(x,2); r=(r+r')/2+c.loading*real(trace(r))/64*eye(64);
[caponScore,caponIndex]=max(1./real(sum(conj(a).*(r\a),1))/2);
row=trials(trials.datasetId=="evaluation_001" & trials.method=="capon" & trials.hypothesis=="H1",:);
assert(caponIndex==row.selectedIndex(1)); assert(abs(caponScore-row.statistic(1))<1e-10*max(1,caponScore));
audit=struct(passed=true,summaryRows=height(t),trialRows=height(trials), ...
    datasetCount=numel(datasets),uniqueSeeds=numel(unique(seeds)), ...
    maximumFourierRelativeScoreError=fourierError,sourceHashCount=height(manifest), ...
    checkedUtc=datetime("now",TimeZone="UTC"));
save(fullfile(folder,"independent_audit.mat"),"audit");
disp(audit);
end
