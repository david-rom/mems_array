function details = describeWaterBurstGate(cfg,paths,frequency_Hz,duration_s,stage,hardware)
%DESCRIBEWATERBURSTGATE Sample support and conservative all-sensor clean gate.
% Single finite pulse only. Source emission is t=0; gate starts relative to
% direct center arrival. Half-open gates/pulses, actual rounded sample count.
% A clean sample has direct sound on EVERY channel and no reflected sound
% on ANY channel; this describes oracle timing, not estimated arrivals.
arguments
    cfg (1,1) struct
    paths (1,1) struct
    frequency_Hz (1,1) double {mustBeFinite,mustBePositive}
    duration_s (1,1) double {mustBeFinite,mustBePositive}
    stage (1,1) struct
    hardware (1,1) struct
end
if stage.numBursts~=1 || ~isfinite(stage.burstDuration_s) || stage.burstDuration_s<=0
    error("memsArray:OperatingSingleBurstRequired","Use one positive finite burst.");
end
fs=cfg.sampling.sampleRate_Hz; count=round(duration_s*fs);
if count<4, error("memsArray:InsufficientSamples","At least four samples are needed."); end
start=paths.centerArrival_s+cfg.observation.offsetAfterCenterArrival_s;
time=start+(0:count-1).'/fs;
delays=paths.delay_s+hardware.delay_s.';
active=time>=delays(1,:) & time<delays(1,:)+stage.burstDuration_s;
reflected=false(count,1);
for p=2:size(delays,1)
    reflected=reflected | any(time>=delays(p,:) & time<delays(p,:)+stage.burstDuration_s,2);
end
fullDirect=all(active,2); anyDirect=any(active,2);
latestDirect=max(delays(1,:)); earliestDirectEnd=min(delays(1,:))+stage.burstDuration_s;
firstReflection=Inf;
if size(delays,1)>1, firstReflection=min(delays(2:end,:),[],"all"); end
cleanStart=max(start,latestDirect);
cleanEnd=min([start+count/fs,earliestDirectEnd,firstReflection]);
details.actualDuration_s=count/fs; details.actualCycles=count/fs*frequency_Hz;
details.gateStartAfterCenter_s=cfg.observation.offsetAfterCenterArrival_s;
details.latestDirectAfterCenter_s=latestDirect-paths.centerArrival_s;
details.firstReflectionAfterCenter_s=firstReflection-paths.centerArrival_s;
details.availableCleanInterval_s=max(0,min(earliestDirectEnd,firstReflection)-latestDirect);
details.cleanPrefixOverlap_s=max(0,cleanEnd-cleanStart);
details.cleanPrefixCycles=details.cleanPrefixOverlap_s*frequency_Hz;
details.fullDirectSampleFraction=mean(fullDirect);
details.anyDirectSampleFraction=mean(anyDirect);
details.reflectedSampleFraction=mean(reflected);
details.cleanAllSensorSampleFraction=mean(fullDirect & ~reflected);
details.fullyCleanGate=all(fullDirect & ~reflected);
details.echoOnlySampleFraction=mean(reflected & ~anyDirect);
details.noSignalSampleFraction=mean(~reflected & ~anyDirect);
end
