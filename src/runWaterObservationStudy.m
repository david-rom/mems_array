function study = runWaterObservationStudy(referenceDirectory,directory)
%RUNWATEROBSERVATIONSTUDY Compare six 1 kHz observation windows in water.
% Reuses immutable 50 ms density-study rows; runs five new durations for all
% 108 geometries. Source snapshots, profiles and per-condition trial data
% are retained. Main and stress results remain separate.
arguments
 referenceDirectory (1,1) string
 directory (1,1) string
end
root=string(fileparts(fileparts(mfilename("fullpath"))));
referenceDirectory=string(resolveProjectPath(root,referenceDirectory));
directory=string(resolveProjectPath(root,directory));
referenceFile=fullfile(referenceDirectory,"completed_water_density_extension.mat");
reference=load(referenceFile,"study");
baselineMain=reference.study.main(reference.study.main.frequency_Hz==1000,:);
baselineStress=reference.study.stress(reference.study.stress.frequency_Hz==1000,:);
if height(baselineMain)~=648 || height(baselineStress)~=216 || ...
 any(baselineMain.observationDuration_s~=.05) || any(baselineMain.speedOfSound_mps~=1480)
 error("memsArray:InvalidDurationReference","Use the completed matched 108-geometry water density study.");
end
[sourceSnapshot,sourceHash]=snapshotSources(root);
profiles={};manifestRows={};profileIndex=0;blockIndex=0;
for h=[.06,.1,.15]
 for p=[4,8,16,32]
  for t=[.1,.25,.5,1,2]
   for group=["main","stress"]
    cfg=waterObservationStudyConfig(group,p,h,t);validateExpandedScreeningConfig(cfg);
    profileIndex=profileIndex+1;profiles{profileIndex}=cfg; %#ok<AGROW>
    localCase=0;
    for id=cfg.comparison.configurations
     for n=cfg.array.sensorCounts
      localCase=localCase+1;snrIndex=0;
      for snr=cfg.noise.inputSNR_dB
       snrIndex=snrIndex+1;blockIndex=blockIndex+1;
       seed=cfg.random.seed+1000*localCase+10*snrIndex;
       manifestRows{blockIndex}=table(group,id,n,p,h,t,1000,snr,seed,profileIndex,blockIndex,...
        VariableNames=["studyGroup","configurationId","sensorCount","packingCount","axialHeight_m","observationDuration_s","frequency_Hz","inputSNR_dB","calibrationSeed","profileIndex","blockIndex"]); %#ok<AGROW>
      end
     end
    end
   end
  end
 end
end
manifest=vertcat(manifestRows{:});
assert(height(manifest)==4320 && numel(unique(manifest.calibrationSeed))==4320);
if ~isfolder(directory),mkdir(directory);end
planFile=fullfile(directory,"prespecified_plan.mat");
referenceHash=fileHash(referenceFile);
if isfile(planFile)
 previous=load(planFile,"profiles","sourceHash","referenceHash");
 if ~isequaln(previous.profiles,profiles) || previous.sourceHash~=sourceHash || previous.referenceHash~=referenceHash
  error("memsArray:IncompatibleDurationPlan","Use a fresh directory after scientific settings, source or reference changes.");
 end
else
 metadata=createRunMetadata(root);
 save(planFile,"profiles","sourceSnapshot","sourceHash","referenceHash","referenceDirectory","manifest","metadata");
end
writetable(manifest,fullfile(directory,"planned_conditions.csv"));
for group=["main","stress"]
 folder=fullfile(directory,group,"checkpoints");if ~isfolder(folder),mkdir(folder);end
end
cases=unique(manifest(:,["configurationId","sensorCount","packingCount","axialHeight_m"]),"rows","stable");
summaries=cell(height(manifest),1);directionRows=summaries;timer=tic;completed=0;
for caseIndex=1:height(cases)
 c=cases(caseIndex,:);
 selected=find(manifest.configurationId==c.configurationId & manifest.sensorCount==c.sensorCount & ...
  manifest.packingCount==c.packingCount & manifest.axialHeight_m==c.axialHeight_m);
 context=prepareWaterDurationCase(profiles{manifest.profileIndex(selected(1))},c.configurationId,c.sensorCount);
 for index=selected.'
  identity=manifest(index,:);cfg=profiles{identity.profileIndex};
  context.numSamples=round(cfg.signal.observationDuration_s*cfg.sampling.sampleRate_Hz);
  checkpoint=fullfile(directory,identity.studyGroup,"checkpoints",compose("block_%05d.mat",index));
  key=struct("identity",identity,"sourceHash",sourceHash,"referenceHash",referenceHash);
  if isfile(checkpoint)
   saved=load(checkpoint,"key","block");
   if ~isequaln(saved.key,key),error("memsArray:IncompatibleDurationCheckpoint","Checkpoint differs from the prespecified plan.");end
   block=saved.block;
  else
   block=runProjectedScreeningBlock(cfg,context,identity.inputSNR_dB,identity.calibrationSeed);
   tempPath=string(tempname(fileparts(checkpoint)))+".mat";
   save(tempPath,"block","key");movefile(tempPath,checkpoint,"f");
  end
  summaries{index}=block.summary;
  directionRows{index}=[repmat(identity,height(block.directionSummary),1),block.directionSummary];
  completed=completed+1;
 end
 fprintf("Duration study geometry %d/%d complete; %d/4320 new conditions; elapsed %.1f s\n",caseIndex,height(cases),completed,toc(timer));
end
newRows=vertcat(summaries{:});newDirections=vertcat(directionRows{:});
study.referenceDirectory=referenceDirectory;study.outputDirectory=directory;
study.durations_s=[.05,.1,.25,.5,1,2];study.sourceHash=sourceHash;
for group=["main","stress"]
 baseline=baselineMain;if group=="stress",baseline=baselineStress;end
 extension=newRows(newRows.studyGroup==group,:);
 baseline.durationResultOrigin=repmat("reused 50 ms density study",height(baseline),1);
 extension.durationResultOrigin=repmat("new stationary duration simulation",height(extension),1);
 combined=[baseline;extension];
 combined.idealProcessingGainVs50ms_dB=10*log10(combined.observationDuration_s/.05);
 study.(group)=sortrows(combined,["configurationId","axialHeight_m","sensorCount","packingCount","observationDuration_s","inputSNR_dB"]);
 writetable(study.(group),fullfile(directory,group,"design_duration_summary.csv"));
 writetable(newDirections(newDirections.studyGroup==group,:),fullfile(directory,group,"new_direction_summary.csv"));
end
study.geometry=reference.study.geometry;
writetable(study.geometry,fullfile(directory,"geometry_summary.csv"));
save(fullfile(directory,"completed_water_observation_study.mat"),"study");
fprintf("WATER OBSERVATION STUDY COMPLETE: %d main and %d stress rows.\n",height(study.main),height(study.stress));
end

function [snapshot,hash]=snapshotSources(root)
files=[dir(fullfile(root,"src","*.m"));dir(fullfile(root,"config","*.m"))];snapshot=cell(numel(files),2);
digest=java.security.MessageDigest.getInstance('SHA-256');
for k=1:numel(files)
 name=erase(string(fullfile(files(k).folder,files(k).name)),root);
 content=string(fileread(fullfile(files(k).folder,files(k).name)));snapshot(k,:)={name,content};
 digest.update(typecast(uint8(unicode2native(char(name+newline+content+newline),'UTF-8')),'int8'));
end
hash=lower(string(reshape(dec2hex(typecast(int8(digest.digest()),'uint8'),2).',1,[])));
end

function hash=fileHash(path)
fid=fopen(path,"rb");if fid<0,error("memsArray:DurationReferenceRead","Cannot read reference.");end
cleanup=onCleanup(@()fclose(fid));
digest=java.security.MessageDigest.getInstance('SHA-256');
while ~feof(fid),digest.update(typecast(fread(fid,1048576,"*uint8"),'int8'));end
hash=lower(string(reshape(dec2hex(typecast(int8(digest.digest()),'uint8'),2).',1,[])));
end
