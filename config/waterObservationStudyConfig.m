function cfg = waterObservationStudyConfig(group,packingCount,activeHeight_m,duration_s)
%WATEROBSERVATIONSTUDYCONFIG Prescribed stationary 1 kHz duration experiment.
arguments
 group (1,1) string {mustBeMember(group,["main","stress"])}
 packingCount (1,1) double {mustBeMember(packingCount,[4,8,16,32])}
 activeHeight_m (1,1) double {mustBeMember(activeHeight_m,[.06,.1,.15])}
 duration_s (1,1) double {mustBeMember(duration_s,[.05,.1,.25,.5,1,2])}
end
cfg=waterHelixStudyConfig(group,packingCount,activeHeight_m);
cfg.signal.frequencies_Hz=1000;cfg.signal.observationDuration_s=duration_s;
cfg.studySize="water-duration-"+group;
durationIndex=find(duration_s==[.05,.1,.25,.5,1,2]);
heightIndex=find(activeHeight_m==[.06,.1,.15]);
cfg.random.seed=1000000000+100000000*durationIndex+10000000*log2(packingCount/4)+1000000*heightIndex+50000000*(group=="stress");
cfg.provenance.observation="Hypothetical stationary continuous 1 kHz tone: exact integer-cycle rectangular projection; no motion, frequency drift or intermittent sound. Longer windows are not field-validated.";
cfg.output.writeFigures=false;
end
