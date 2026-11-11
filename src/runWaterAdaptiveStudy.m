function study = runWaterAdaptiveStudy(cfg, outputDirectory)
%RUNWATERADAPTIVESTUDY Frozen development search and paired held-out records.
% Fresh output folder only. Records are saved before processing. No archive
% is migrated. All methods see identical full/gated realizations per case.
arguments
    cfg (1,1) struct
    outputDirectory (1,1) string
end
validateWaterAdaptiveConfig(cfg);
if isfolder(outputDirectory) || isfile(outputDirectory) || strlength(outputDirectory)==0
    error("memsArray:AdaptiveFreshDirectory","Use a new, nonempty output directory.");
end
mkdir(outputDirectory); mkdir(fullfile(outputDirectory,"datasets"));
directoryObject=java.io.File(char(outputDirectory));
if ~directoryObject.isAbsolute()
    directoryObject=java.io.File(char(fullfile(pwd,outputDirectory)));
end
outputDirectory=string(directoryObject.getCanonicalPath()); % portable manifest root
projectRoot=string(fileparts(fileparts(which("waterRobustnessConfig"))));
metadata=createRunMetadata(projectRoot); metadata.processingVersion=cfg.algorithmVersion;
save(fullfile(outputDirectory,"configuration.mat"),"cfg","metadata");
snapshotSources(projectRoot,outputDirectory);
candidates=makeCandidates(cfg); nCandidates=numel(candidates);
loss=zeros(nCandidates,1); observations=zeros(nCandidates,1);
development=table; evaluation=table; trials=table;
for partition=["development","evaluation"]
    if partition=="evaluation"
        frozen=selectCandidates(cfg,candidates,loss,observations);
        freezeTimeUtc=datetime("now",TimeZone="UTC");
        save(fullfile(outputDirectory,"frozen.mat"),"frozen","freezeTimeUtc");
        writetable(struct2table(frozen),fullfile(outputDirectory,"frozen.csv"));
    end
    settings=cfg.(partition); caseId=0;
    for g=1:numel(cfg.array.configurations)
        geometry=createWaterRobustnessGeometry(cfg,cfg.array.configurations(g));
        smoothing=checkWaterSpatialSmoothing(geometry);
        for s=1:numel(settings.scenarios)
            stage=settings.scenarios(s);
            for kIndex=1:numel(cfg.snapshot.counts)
                for deviceId=settings.deviceIds
                    caseId=caseId+1;
                    % Reserve ten consecutive seeds per cell, with geometry,
                    % stage, K and device blocks disjoint in both partitions.
                    seed=settings.seedBase+g*100000+s*4000+kIndex*200+deviceId*10;
                    data=createWaterSnapshotDataset(cfg,geometry,stage,partition,deviceId,cfg.snapshot.counts(kIndex),seed);
                    actualGeometry=geometry;
                    actualGeometry.sensorPositions_m=geometry.sensorPositions_m+data.hardware.positionError_m;
                    smoothing.actualPositionCheck=checkWaterSpatialSmoothing(actualGeometry);
                    createdUtc=datetime("now",TimeZone="UTC");
                    datasetId=partition+compose("_%03d",caseId);
                    save(fullfile(outputDirectory,"datasets",datasetId+".mat"), ...
                        "data","geometry","stage","createdUtc","seed","smoothing","-v7.3");
                    fprintf("%s: %s, K=%d, device=%d\n",datasetId,stage.id,data.snapshotCount,deviceId);
                    if partition=="development"
                        for c=1:nCandidates
                            p=fitWaterAdaptiveProcessor(cfg,geometry,candidates(c),data.full{1},data.gate{1});
                            [caseLoss,count]=developmentLoss(data,p);
                            loss(c)=loss(c)+caseLoss; observations(c)=observations(c)+count;
                            row=table(datasetId,string(candidates(c).id),caseLoss/count, ...
                                VariableNames=["datasetId","candidateId","meanAngularLoss_deg"]);
                            development=[development;row]; %#ok<AGROW>
                        end
                    else
                        for c=1:numel(frozen)
                            fitClock=tic;
                            p=fitWaterAdaptiveProcessor(cfg,geometry,frozen(c),data.full{1},data.gate{1});
                            fitRuntime=toc(fitClock);
                            [summary,recordRows]=evaluateCase(cfg,data,p);
                            summary.datasetId=datasetId; summary.geometry=geometry.configurationId;
                            summary.stage=stage.id; summary.snapshotCount=data.snapshotCount;
                            summary.deviceId=deviceId; summary.method=frozen(c).method;
                            summary.fitRuntime_s=fitRuntime;
                            summary.gateCleanFraction=mean(data.gateBeforeReflection);
                            summary.snapshotDuration_s=cfg.snapshot.duration_s;
                            summary.gateDuration_s=cfg.snapshot.gateDuration_s;
                            summary.totalBurstObservation_s=(data.snapshotCount-1)*cfg.snapshot.period_s+cfg.snapshot.duration_s;
                            summary.wavelength_m=cfg.environment.speedOfSound_mps/cfg.signal.frequencies_Hz;
                            summary.maximumAxialSpacingOverWavelength=max(diff(geometry.rings.z_m))/summary.wavelength_m;
                            summary.maximumRingSpacingOverWavelength=geometry.diameter_m ...
                                *sin(pi/cfg.array.sensorsPerRing)/summary.wavelength_m;
                            evaluation=[evaluation;struct2table(summary)]; %#ok<AGROW>
                            recordRows.datasetId=repmat(datasetId,height(recordRows),1);
                            recordRows.method=repmat(frozen(c).method,height(recordRows),1);
                            trials=[trials;recordRows]; %#ok<AGROW>
                        end
                    end
                    % Per-case progress artifacts survive interruption. A new
                    % run always requires a fresh folder, not silent resume.
                    writetable(development,fullfile(outputDirectory,"development.csv"));
                    if ~isempty(evaluation)
                        writetable(evaluation,fullfile(outputDirectory,"summary.csv"));
                        writetable(trials,fullfile(outputDirectory,"trials.csv"));
                    end
                end
            end
        end
    end
end
candidateScores=struct2table(candidates);
candidateScores.meanAngularLoss_deg=loss./observations;
writetable(candidateScores,fullfile(outputDirectory,"candidate_scores.csv"));
study=struct(configuration=cfg,metadata=metadata,frozen=frozen, ...
    freezeTimeUtc=freezeTimeUtc,development=development,summary=evaluation,trials=trials, ...
    completedUtc=datetime("now",TimeZone="UTC"));
save(fullfile(outputDirectory,"study.mat"),"study","-v7.3");
writeWaterAdaptiveReport(study,outputDirectory);
end

function candidates=makeCandidates(cfg)
base=struct(id="",method="",loading=.5,fourierOrder=Inf);
candidates=repmat(base,0,1);
for method=cfg.adaptive.methods
    loadings=cfg.adaptive.loadings;
    if ismember(method,["delay-and-sum","gated-delay-and-sum","fourier-full","differential"]), loadings=.5; end
    orders=Inf; if method=="fourier-mvdr", orders=cfg.adaptive.fourierOrders; end
    for loading=loadings
        for order=orders
            item=base; item.method=method; item.loading=loading; item.fourierOrder=order;
            item.id=compose("%s_l%g_o%g",method,loading,order);
            candidates(end+1,1)=item; %#ok<AGROW>
        end
    end
end
end

function frozen=selectCandidates(cfg,candidates,loss,count)
frozen=repmat(candidates(1),numel(cfg.adaptive.methods),1);
for j=1:numel(cfg.adaptive.methods)
    indices=find(string({candidates.method})==cfg.adaptive.methods(j));
    [~,best]=min(loss(indices)./count(indices));
    frozen(j)=candidates(indices(best)); % exact ties use prespecified order
end
end

function [loss,count]=developmentLoss(data,p)
loss=0; count=numel(data.truthIndex);
for r=1:count
    output=scanWaterAdaptiveProcessor(data.full{4}(:,:,r),data.gate{4}(:,:,r),p,data.assumedArrivalCount);
    angle=angularError(output.index,p.grid,data.directions_deg(data.truthIndex(r),:));
    if isnan(angle), angle=180; end
    loss=loss+angle;
end
end

function [summary,rows]=evaluateCase(cfg,data,p)
calCount=size(data.full{2},3); h0Count=size(data.full{3},3); h1Count=numel(data.truthIndex);
cal=zeros(calCount,1);
for r=1:calCount
    output=scanWaterAdaptiveProcessor(data.full{2}(:,:,r),data.gate{2}(:,:,r),p,data.assumedArrivalCount);
    cal(r)=output.statistic;
end
sorted=sort(cal); rank=ceil((calCount+1)*(1-cfg.detection.falseAlarmProbability));
threshold=Inf; if rank<=calCount, threshold=sorted(rank); end
% Strict > with the finite-sample upper order statistic; small calibration
% sets can legitimately yield an infinite threshold and no detections.
total=h0Count+h1Count;
hypothesis=[repmat("H0",h0Count,1);repmat("H1",h1Count,1)];
statistic=zeros(total,1); angle=nan(total,1); index=angle; q=angle;
outputSinr_dB=angle; outputSnr_dB=angle;
peakContainsTarget=false(total,1); peakContainsNuisance=false(total,1);
trueAzimuth_deg=angle; trueElevation_deg=angle;
runtime=zeros(total,1); estimatedAzimuth_deg=angle; estimatedElevation_deg=angle;
for r=1:total
    role=3; record=r; if r>h0Count, role=4; record=r-h0Count; end
    output=scanWaterAdaptiveProcessor(data.full{role}(:,:,record),data.gate{role}(:,:,record),p,data.assumedArrivalCount);
    statistic(r)=output.statistic; index(r)=output.index; q(r)=output.sourceCount; runtime(r)=output.runtime_s;
    if isfinite(output.index)
        estimatedAzimuth_deg(r)=p.grid.azimuths_deg(output.index);
        estimatedElevation_deg(r)=p.grid.elevations_deg(output.index);
    end
    if role==4
        d=data.truthIndex(record); truth=data.directions_deg(d,:);
        trueAzimuth_deg(r)=truth(1); trueElevation_deg(r)=truth(2);
        angle(r)=angularError(output.index,p.grid,truth);
        for peak=output.peakIndices
            peakContainsTarget(r)=peakContainsTarget(r) || angularError(peak,p.grid,truth)<=cfg.analysis.angularTolerance_deg;
            peakContainsNuisance(r)=peakContainsNuisance(r) || (data.hasNuisance && ...
                angularError(peak,p.grid,data.nuisanceDirection_deg)<=cfg.analysis.angularTolerance_deg);
        end
        if output.hasOutput
            direct=data.directFull(:,d); echo=data.echoFull(:,d); background=data.backgroundFull(:,:,record);
            if ismember(p.candidate.method,["gated-mvdr","gated-delay-and-sum"])
                direct=data.directGate(:,d); echo=data.echoGate(:,d); background=data.backgroundGate(:,:,record);
            end
            desired=abs(output.weights'*direct)^2/2;
            undesired=mean(abs(output.weights'*(background+echo)).^2)/2;
            outputSinr_dB(r)=10*log10(max(desired,realmin)/max(undesired,realmin));
            backgroundPower=mean(abs(output.weights'*background).^2)/2;
            outputSnr_dB(r)=10*log10(max(desired,realmin)/max(backgroundPower,realmin));
        end
    end
end
detected=statistic>threshold; success=isfinite(angle) & angle<=cfg.analysis.angularTolerance_deg;
rows=table(hypothesis,statistic,index,estimatedAzimuth_deg,estimatedElevation_deg,q,angle, ...
    detected,success,outputSnr_dB,outputSinr_dB,peakContainsTarget,peakContainsNuisance,runtime, ...
    VariableNames=["hypothesis","statistic","selectedIndex","estimatedAzimuth_deg", ...
    "estimatedElevation_deg","sourceCountUsed","angularError_deg","detected", ...
    "localizationSuccess","outputSnr_dB","outputSinr_dB","targetInMusicPeaks","nuisanceInMusicPeaks","runtime_s"]);
rows.trueAzimuth_deg=trueAzimuth_deg; rows.trueElevation_deg=trueElevation_deg;
countMode="not-applicable";
if ismember(p.candidate.method,["music-known","music-mvdr"]), countMode="declared-arrival-count"; end
if p.candidate.method=="music-mdl", countMode="estimated-mdl"; end
rows.sourceCountMode=repmat(countMode,total,1);
h1=h0Count+(1:h1Count); valid=isfinite(angle(h1)); errors=angle(h1); errors(~valid)=180;
summary=struct(threshold=threshold,calibrationH0Count=calCount,evaluationH0Count=h0Count, ...
    evaluationH1Count=h1Count,detectionProbability=mean(detected(h1)), ...
    falseAlarmProbability=mean(detected(1:h0Count)),localizationSuccess=mean(success(h1)), ...
    jointSuccess=mean(detected(h1)&success(h1)),noDirectionFraction=mean(~valid), ...
    meanAngularLoss_deg=mean(errors),validMedianAngularError_deg=median(angle(h1),"omitnan"), ...
    angularLossP95_deg=percentile95(errors),outputSnrMedian_dB=median(outputSnr_dB(h1),"omitnan"), ...
    outputSinrMedian_dB=median(outputSinr_dB(h1),"omitnan"), ...
    musicTargetInPeaksFraction=mean(peakContainsTarget(h1)), ...
    musicBothSourcesInPeaksFraction=mean(peakContainsTarget(h1)&peakContainsNuisance(h1)), ...
    medianRuntime_s=median(runtime),totalScanRuntime_s=sum(runtime));
summary.timingMode="known-nominal-direct-arrival";
[summary.pdLower95,summary.pdUpper95]=calculateWilsonInterval(sum(detected(h1)),h1Count);
[summary.pfaLower95,summary.pfaUpper95]=calculateWilsonInterval(sum(detected(1:h0Count)),h0Count);
[summary.jointLower95,summary.jointUpper95]=calculateWilsonInterval(sum(detected(h1)&success(h1)),h1Count);
end

function value=percentile95(values)
values=sort(values); value=values(ceil(.95*numel(values)));
end

function angle=angularError(index,grid,truth)
angle=NaN; if ~isfinite(index), return; end
u=[cosd(truth(2))*cosd(truth(1));cosd(truth(2))*sind(truth(1));sind(truth(2))];
angle=acosd(max(-1,min(1,u'*grid.directionVectors(:,index))));
end

function snapshotSources(projectRoot,folder)
% Include all legacy dependencies and new source/config/tests, including
% staged implementations during development. Hash exact saved source bytes.
destination=fullfile(folder,"source_snapshot"); mkdir(destination);
for section=["src","config","tests","simulations"]
    mkdir(fullfile(destination,section));
    files=dir(fullfile(projectRoot,section,"*.m"));
    for j=1:numel(files), copyfile(fullfile(files(j).folder,files(j).name),fullfile(destination,section)); end
end
extensionRoot=string(fileparts(fileparts(mfilename("fullpath"))));
if extensionRoot~=projectRoot
    for section=["src","config","tests","simulations"]
        files=dir(fullfile(extensionRoot,section,"*.m"));
        for j=1:numel(files), copyfile(fullfile(files(j).folder,files(j).name),fullfile(destination,section)); end
    end
end
files=dir(fullfile(destination,"**","*.m")); names=strings(numel(files),1); hashes=names;
for j=1:numel(files)
    path=fullfile(files(j).folder,files(j).name); names(j)=erase(string(path),string(destination)+filesep);
    fid=fopen(path,"rb"); cleanup=onCleanup(@()fclose(fid)); bytes=fread(fid,Inf,"*uint8");
    digest=java.security.MessageDigest.getInstance("SHA-256"); digest.update(bytes);
    hashes(j)=lower(join(compose("%02x",typecast(digest.digest(),"uint8")),""));
    clear cleanup;
end
writetable(table(names,hashes,VariableNames=["path","sha256"]),fullfile(folder,"source_manifest.csv"));
end
