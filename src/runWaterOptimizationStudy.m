function study = runWaterOptimizationStudy(cfg, directory)
%RUNWATEROPTIMIZATIONSTUDY Develop -> freeze -> held-out staged evaluation.
% All source/config text is hashed. Resumption rejects incompatible plans.
% No held-out data are generated before the complete selection is frozen.
% Noise-only covariance fitting on evaluation backgrounds is allowed; no H1
% labels, evaluation scores or evaluation H0 set any hyperparameter.
arguments
    cfg (1,1) struct
    directory (1,1) string
end
preview=validateWaterOptimizationConfig(cfg);
root=string(fileparts(fileparts(mfilename("fullpath"))));
if strlength(directory)==0, error("memsArray:OptimizationDirectoryRequired","Choose a fresh output folder."); end
directory=string(resolveProjectPath(root,directory));
[sourceSnapshot,planHash]=snapshot(root,cfg);
if ~isfolder(directory), mkdir(directory); end
planFile=fullfile(directory,"prespecified_plan.mat");
if isfile(planFile)
    old=load(planFile,"planHash");
    if old.planHash~=planHash
        error("memsArray:IncompatibleOptimizationPlan","Source/config changed; use a fresh directory.");
    end
else
    metadata=createRunMetadata(root); metadata.processingVersion="water-optimization-v1";
    save(planFile,"cfg","preview","sourceSnapshot","planHash","metadata");
end
candidates=createWaterOptimizationCandidates(cfg);
developmentManifest=manifest(cfg,"development"); evaluationManifest=manifest(cfg,"evaluation");
writetable(developmentManifest,fullfile(directory,"development_plan.csv"));
writetable(evaluationManifest,fullfile(directory,"evaluation_plan.csv"));
writetable(struct2table(candidates),fullfile(directory,"prespecified_candidates.csv"));
frozenFile=fullfile(directory,"frozen_selection.mat");
if isfile(frozenFile)
    loaded=load(frozenFile,"frozen"); frozen=loaded.frozen;
    if frozen.planHash~=planHash
        error("memsArray:IncompatibleOptimizationSelection","Frozen selection belongs to another plan.");
    end
else
    developmentRows=cell(height(developmentManifest),1);
    for index=1:height(developmentManifest)
        identity=developmentManifest(index,:);
        data=dataset(cfg,identity,directory,planHash);
        geometry=createWaterRobustnessGeometry(cfg,identity.configurationId);
        scoreFile=fullfile(directory,"development",compose("scores_%04d.mat",index));
        if isfile(scoreFile)
            loaded=load(scoreFile,"scores","planHash");
            if loaded.planHash~=planHash, error("memsArray:IncompatibleOptimizationCheckpoint","Development checkpoint differs."); end
            scores=loaded.scores;
        else
            rows=cell(numel(candidates),1);
            for candidateIndex=1:numel(candidates)
                processor=createWaterOptimizedProcessor(cfg,geometry,identity.frequency_Hz,candidates(candidateIndex),data.noiseFit);
                result=evaluateWaterOptimizedMethod(cfg,data,processor,true);
                rows{candidateIndex}=result.summary;
            end
            scores=vertcat(rows{:}); save(scoreFile,"scores","planHash");
        end
        developmentRows{index}=[repmat(identity,height(scores),1),scores];
        fprintf("Development %d/%d: %s %.0f Hz %s\n",index,height(developmentManifest), ...
            identity.configurationId,identity.frequency_Hz,identity.stageId);
    end
    caseScores=vertcat(developmentRows{:}); scores=aggregate(caseScores,candidates);
    selections=cell(numel(cfg.array.configurations)*numel(cfg.signal.frequencies_Hz)*preview.numMethods,1);
    cursor=0;
    for id=cfg.array.configurations
        for f=cfg.signal.frequencies_Hz
            subset=scores(scores.configurationId==id & scores.frequency_Hz==f,:);
            for method=cfg.comparison.methods
                cursor=cursor+1;
                if ismember(method,["delay-and-sum","fourier-full"])
                    selected=candidates(string({candidates.method})==method);
                else
                    selected=selectWaterOptimizationCandidate(subset,candidates,method,cfg.optimization.tieTolerance_deg);
                end
                index=0; chosenId="not-selected-outside-validity";
                if ~isempty(selected)
                    chosenId=selected.id; index=find(string({candidates.id})==chosenId);
                end
                selections{cursor}=table(id,f,method,index,chosenId,index~=0, ...
                    VariableNames=["configurationId","frequency_Hz","method","candidateIndex","candidateId","eligible"]);
            end
        end
    end
    frozen.selection=vertcat(selections{:}); frozen.developmentScores=scores;
    frozen.planHash=planHash; frozen.createdUtc=datetime("now",TimeZone="UTC");
    frozen.objective=cfg.optimization.objective; frozen.testScoresUsed=false;
    writetable(caseScores,fullfile(directory,"development_case_scores.csv"));
    writetable(scores,fullfile(directory,"development_scores.csv"));
    writetable(frozen.selection,fullfile(directory,"frozen_selection.csv"));
    save(frozenFile,"frozen");
    fprintf("SELECTION FROZEN. Held-out generation begins only after this point.\n");
end
summaryRows=cell(height(evaluationManifest),1); directionRows=summaryRows;
pairedRows=summaryRows; equivalenceRows=summaryRows;
for index=1:height(evaluationManifest)
    identity=evaluationManifest(index,:);
    selected=frozen.selection(frozen.selection.configurationId==identity.configurationId & ...
        frozen.selection.frequency_Hz==identity.frequency_Hz,:);
    file=fullfile(directory,"evaluation",compose("results_%04d.mat",index));
    if isfile(file)
        loaded=load(file,"block","planHash");
        if loaded.planHash~=planHash || ~isequal(loaded.block.identity,identity)
            error("memsArray:IncompatibleOptimizationCheckpoint","Held-out checkpoint identity differs.");
        end
        block=loaded.block;
    else
        data=dataset(cfg,identity,directory,planHash);
        geometry=createWaterRobustnessGeometry(cfg,identity.configurationId);
        results=cell(height(selected),1); rows=results; dirs=results;
        for j=1:height(selected)
            candidateIndex=selected.candidateIndex(j);
            if candidateIndex==0
                candidate=candidates(find(string({candidates.method})==selected.method(j),1));
                candidate.id=selected.candidateId(j);
            else
                candidate=candidates(candidateIndex);
            end
            processor=createWaterOptimizedProcessor(cfg,geometry,identity.frequency_Hz,candidate,data.noiseFit);
            results{j}=evaluateWaterOptimizedMethod(cfg,data,processor,false);
            rows{j}=results{j}.summary;
            if ~isempty(results{j}.directionSummary)
                dirs{j}=[repmat(table(candidate.method,VariableNames="method"), ...
                    height(results{j}.directionSummary),1),results{j}.directionSummary];
            else
                dirs{j}=table;
            end
        end
        block.identity=identity; block.results=results;
        block.summary=vertcat(rows{:}); block.directionSummary=vertcat(dirs{:});
        block.pairedComparisons=paired(results); block.fullBasisEquivalence=equivalence(results);
        block.evaluationCreatedUtc=data.createdUtc; block.selectionFrozenUtc=frozen.createdUtc;
        if block.evaluationCreatedUtc<frozen.createdUtc
            error("memsArray:OptimizationEvaluationLeakage","Evaluation data predate the frozen settings.");
        end
        save(file,"block","planHash");
    end
    summaryRows{index}=attach(identity,block.summary); directionRows{index}=attach(identity,block.directionSummary);
    pairedRows{index}=attach(identity,block.pairedComparisons); equivalenceRows{index}=attach(identity,block.fullBasisEquivalence);
    fprintf("Held-out %d/%d: %s %.0f Hz %s hardware %d\n",index,height(evaluationManifest), ...
        identity.configurationId,identity.frequency_Hz,identity.stageId,identity.hardwareId);
end
study.summary=vertcat(summaryRows{:}); study.directionSummary=vertcat(directionRows{:});
study.pairedComparisons=vertcat(pairedRows{:}); study.fullBasisEquivalence=vertcat(equivalenceRows{:});
study.selection=frozen.selection; study.developmentScores=frozen.developmentScores;
study.cfg=cfg; study.planHash=planHash; study.preview=preview;
study.outputDirectory=directory;
study.selectionFrozenUtc=frozen.createdUtc;
writetable(study.summary,fullfile(directory,"heldout_summary.csv"));
writetable(study.directionSummary,fullfile(directory,"heldout_directions.csv"));
writetable(study.pairedComparisons,fullfile(directory,"heldout_paired_comparisons.csv"));
writetable(study.fullBasisEquivalence,fullfile(directory,"full_basis_equivalence.csv"));
save(fullfile(directory,"completed_water_optimization.mat"),"study");
end

function rows=manifest(cfg,partition)
settings=cfg.(partition); total=numel(cfg.array.configurations)*numel(cfg.signal.frequencies_Hz)* ...
    numel(settings.scenarios)*numel(settings.hardwareIds);
values=cell(total,1); count=0;
for id=cfg.array.configurations
    for f=cfg.signal.frequencies_Hz
        for stage=1:numel(settings.scenarios)
            for hardware=settings.hardwareIds
                count=count+1; seed=settings.noiseSeedBase+4*(count-1);
                values{count}=table(partition,count,id,f,settings.scenarios(stage).id,stage,hardware, ...
                    seed,seed+1,seed+2,seed+3,VariableNames=["partition","datasetIndex", ...
                    "configurationId","frequency_Hz","stageId","stageIndex","hardwareId", ...
                    "noiseFitSeed","calibrationSeed","evaluationH0Seed","h1Seed"]);
            end
        end
    end
end
rows=vertcat(values{:});
end

function data=dataset(cfg,identity,directory,planHash)
folder=fullfile(directory,identity.partition); if ~isfolder(folder), mkdir(folder); end
file=fullfile(folder,compose("dataset_%04d.mat",identity.datasetIndex));
if isfile(file)
    saved=load(file,"data","planHash","identity");
    if saved.planHash~=planHash || ~isequal(saved.identity,identity)
        error("memsArray:IncompatibleOptimizationDataset","Recording identity differs.");
    end
    data=saved.data;
else
    geometry=createWaterRobustnessGeometry(cfg,identity.configurationId);
    settings=cfg.(identity.partition); stage=settings.scenarios(identity.stageIndex);
    data=createWaterOptimizationDataset(cfg,geometry,identity.frequency_Hz,stage, ...
        identity.partition,identity.hardwareId,identity.noiseFitSeed);
    data.createdUtc=datetime("now",TimeZone="UTC");
    save(file,"data","planHash","identity");
end
end

function scores=aggregate(cases,candidates)
groups=unique(cases(:,["configurationId","frequency_Hz"]),"rows","stable");
rows=cell(height(groups)*numel(candidates),1); count=0;
for g=1:height(groups)
    for candidate=candidates.'
        subset=cases(cases.configurationId==groups.configurationId(g) & ...
            cases.frequency_Hz==groups.frequency_Hz(g) & cases.candidateId==candidate.id,:);
        count=count+1; eligible=all(subset.eligible); meanError=NaN; minGain=NaN;
        if eligible
            meanError=mean(subset.meanAngularError_deg); minGain=min(subset.minimumWhiteNoiseGain_dB);
        end
        rows{count}=table(groups.configurationId(g),groups.frequency_Hz(g),candidate.method,candidate.id, ...
            eligible,meanError,minGain,height(subset),sum(subset.numEvaluatedH1), ...
            VariableNames=["configurationId","frequency_Hz","method","candidateId", ...
            "eligible","meanAngularError_deg","minimumWhiteNoiseGain_dB","numDevelopmentCases","numDevelopmentH1"]);
    end
end
scores=vertcat(rows{:});
end

function result=attach(identity,values)
if isempty(values), result=table; else, result=[repmat(identity,height(values),1),values]; end
end

function tableOut=paired(results)
reference=results{1}.trials; rows=cell(numel(results)-1,1); count=0;
for j=2:numel(results)
    current=results{j}.trials; if isempty(current), continue; end
    count=count+1; differences=current.totalAngularError_deg-reference.totalAngularError_deg;
    rows{count}=table(results{j}.summary.method,mean(differences), ...
        mean(double(current.bothAxisSuccess)-double(reference.bothAxisSuccess)), ...
        sum(current.bothAxisSuccess & ~reference.bothAxisSuccess), ...
        sum(~current.bothAxisSuccess & reference.bothAxisSuccess), ...
        VariableNames=["method","pairedMeanAngularDifference_deg","pairedBothAxisRateDifference", ...
        "methodOnlySuccessCount","referenceOnlySuccessCount"]);
end
tableOut=table; if count>0, tableOut=vertcat(rows{1:count}); end
end

function row=equivalence(results)
a=results{1}.trials; b=results{2}.trials;
relative=max(abs(a.statistic-b.statistic))/max(1,max(abs(a.statistic)));
same=isequal(a.estimatedAzimuth_deg,b.estimatedAzimuth_deg) && ...
    isequal(a.estimatedElevation_deg,b.estimatedElevation_deg);
% Equal response vectors are the invariant. Exact ties can select a
% different equivalent grid point after floating-point basis conversion.
row=table(relative,same,VariableNames=["maximumRelativeStatisticDifference","identicalSelectedDirections"]);
if relative>1e-10, error("memsArray:FailedCompleteFourierEquivalence","Complete basis changed scan statistics."); end
end

function [sources,hash]=snapshot(root,cfg)
files=[dir(fullfile(root,"src","*.m"));dir(fullfile(root,"config","*.m"))];
sources=cell(numel(files),2); digest=java.security.MessageDigest.getInstance('SHA-256');
digest.update(typecast(uint8(unicode2native(jsonencode(cfg),'UTF-8')),'int8'));
for k=1:numel(files)
    name=erase(string(fullfile(files(k).folder,files(k).name)),root);
    content=string(fileread(fullfile(files(k).folder,files(k).name))); sources(k,:)={name,content};
    digest.update(typecast(uint8(unicode2native(char(name+newline+content+newline),'UTF-8')),'int8'));
end
hash=lower(string(reshape(dec2hex(typecast(int8(digest.digest()),'uint8'),2).',1,[])));
end
