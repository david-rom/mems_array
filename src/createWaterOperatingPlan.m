function plan = createWaterOperatingPlan(cfg,kind)
%CREATEWATEROPERATINGPLAN Fixed factorial design; no outcome-based gate choice.
arguments
    cfg (1,1) struct
    kind (1,1) string {mustBeMember(kind,["atlas","sweep"])}
end
o=cfg.operating;
validateattributes(o.noiseRms_Pa,"double",{"scalar","positive","finite"});
validateattributes(o.referenceSourceRmsAt1m_Pa,"double",{"scalar","positive","finite"});
validateattributes(o.sourceReferenceSNRs_dB,"double",{"vector","real","finite","increasing"});
validateattributes(o.noiseReplicateIds,"double",{"vector","integer","positive"});
if numel(unique(o.noiseReplicateIds))~=numel(o.noiseReplicateIds)
    error("memsArray:OperatingDuplicateReplicate","Noise replicate IDs must be unique.");
end
validateattributes(o.numH1PerDirection,"double",{"scalar","integer","positive"});
for value=[o.targets.pdLower95,o.targets.jointLower95,o.targets.pfaUpper95,cfg.detection.falseAlarmProbability]
    validateattributes(value,"double",{"scalar",">",0,"<",1});
end
validateDirectionGrid(cfg.processing.grid);
bursts=o.(kind+"BurstDurations_s"); gates=o.(kind+"GateDurations_s"); offsets=o.(kind+"Offsets_s");
validateattributes(bursts,"double",{"vector","positive","finite"});
validateattributes(gates,"double",{"vector","positive","finite"});
validateattributes(offsets,"double",{"vector","real","finite"});
validateattributes(o.seedBase,"double",{"scalar","integer","nonnegative"});
if any(round(gates*cfg.sampling.sampleRate_Hz)<4)
    error("memsArray:InsufficientSamples","Every gate needs at least four samples.");
end
replicates=0; if kind=="sweep", replicates=o.noiseReplicateIds; end
total=numel(cfg.array.configurations)*numel(cfg.signal.frequencies_Hz)*numel(o.conditions)* ...
    numel(bursts)*numel(gates)*numel(offsets)*numel(replicates);
rows=cell(total,1); cursor=0;
for geometry=cfg.array.configurations
    for f=cfg.signal.frequencies_Hz
        validateattributes(f,"double",{"scalar","positive","finite","<",cfg.sampling.sampleRate_Hz/2});
        for c=1:numel(o.conditions)
            condition=o.conditions(c);
            validateattributes(condition.range_m,"double",{"scalar","positive","finite"});
            if condition.stage.numBursts~=1 || condition.stage.noiseless || ...
                    any([condition.stage.gainStd_dB,condition.stage.phaseStd_deg, ...
                    condition.stage.timingStd_s,condition.stage.positionStd_m,condition.stage.frequencyOffset_Hz]~=0)
                error("memsArray:OperatingNominalChannelsRequired","This study isolates gate/level effects with nominal channels and one pulse.");
            end
            for burst=bursts
                for gate=gates
                    for offset=offsets
                        for replicate=replicates
                            cursor=cursor+1; seed=o.seedBase+4*(cursor-1);
                            rows{cursor}=table(cursor,geometry,f,c,condition.id,condition.range_m,burst,gate,offset, ...
                                replicate,seed,seed+1,seed+2,VariableNames=["caseIndex","configurationId", ...
                                "frequency_Hz","conditionIndex","conditionId","range_m","burstDuration_s", ...
                                "gateDuration_s","gateOffset_s","noiseReplicateId","calibrationSeed", ...
                                "evaluationH0Seed","h1NoiseSeed"]);
                        end
                    end
                end
            end
        end
    end
end
plan=vertcat(rows{:});
if max(plan.h1NoiseSeed)>2^32-1, error("memsArray:OperatingSeedOverflow","Seeds exceed supported range."); end
end
