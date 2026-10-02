root=string(fileparts(fileparts(fileparts(mfilename("fullpath")))));
addpath(fullfile(root,"src"));
sourceDirectory=fullfile(root,"results","stacked_geometry","azimuth_only_smoke");
saved=load(fullfile(sourceDirectory,"detection_study_results.mat"),"results");
results=saved.results; cfg=results.configuration;
outputDirectory=fullfile(sourceDirectory,"reconstructed_components");
if ~isfolder(outputDirectory),mkdir(outputDirectory);end
positions=results.geometry{1}.sensorPositions_m;
numSamples=round(cfg.signal.observationDuration_s*cfg.sampling.sampleRate_Hz);
extent=max(sqrt(sum(positions.^2,2)));
duration=cfg.signal.observationDuration_s+(cfg.source.range_m+extent)/cfg.environment.speedOfSound_mps+2/cfg.sampling.sampleRate_Hz;
[sourceTime,sourcePressure]=generateNarrowbandSource(cfg.sampling.sampleRate_Hz,cfg.signal.frequencies_Hz,duration, ...
 sqrt(2)*cfg.signal.amplitudeRmsAt1m_Pa,cfg.signal.phase_rad);
rows=cell(numel(results.powerAccounting.selectedProcessing),1);
observations=cell(numel(rows),1); phasorRows=cell(numel(rows),1);
for k=1:numel(rows)
 selected=results.powerAccounting.selectedProcessing{k}; context=selected.context;
 sourcePosition=sourcePositionFromAngles(cfg.source.range_m,context.trueAzimuth_deg,cfg.source.elevation_deg);
 [received,~,delays]=propagatePointSourceFreeField(sourceTime,sourcePressure,sourcePosition,positions,cfg.environment.speedOfSound_mps);
 first=ceil(max(delays)*cfg.sampling.sampleRate_Hz)+1;
 clean=received(first:(first+numSamples-1),:);
 noiseRms=cfg.signal.amplitudeRmsAt1m_Pa/10^(context.inputSNR_dB/20);
 [~,noise]=generateDetectionObservation(clean,noiseRms,"H1",context.randomSeed,cfg.noise.model);
 observation=createPressureObservation(clean,noise,cfg.sampling.sampleRate_Hz,positions,struct(randomSeed=context.randomSeed,origin="reconstructed-synthetic"));
 observations{k}=observation;
 [~,fresh]=evaluateDetectionStatistic("beamformed-target-bin",observation.pressure_Pa,cfg.sampling.sampleRate_Hz,context.frequency_Hz,positions,cfg.environment.speedOfSound_mps,cfg.detectors.candidateAzimuths_deg);
 assert(isequaln(fresh.selection.weights,selected.selection.weights),'Reconstructed noisy steering differs from saved steering.');
 power=measureObservationPower(observation,context.frequency_Hz,cfg.environment.speedOfSound_mps,cfg.detectors.candidateAzimuths_deg,cfg.powerAccounting.referenceMicrophone,selected);
 published=results.powerAccounting.trials(results.powerAccounting.trials.observationIndex==k,:);
 assert(isequaln(power,published(:,power.Properties.VariableNames)),'Reconstructed powers differ from published trial data.');
 time_s=(0:(numSamples-1)).'/cfg.sampling.sampleRate_Hz;
 samples=table(time_s);
 for channel=1:size(clean,2)
  samples.(sprintf('clean_mic%02d_Pa',channel))=clean(:,channel);
  samples.(sprintf('noise_mic%02d_Pa',channel))=noise(:,channel);
  samples.(sprintf('mixture_mic%02d_Pa',channel))=observation.pressure_Pa(:,channel);
 end
 stem=compose("observation_%02d_seed_%d",k,context.randomSeed);
 writetable(samples,fullfile(outputDirectory,stem+"_samples.csv"));
 cs=extractFrequencyComponent(clean,cfg.sampling.sampleRate_Hz,"target",context.frequency_Hz);
 cn=extractFrequencyComponent(noise,cfg.sampling.sampleRate_Hz,"target",context.frequency_Hz);
 cx=extractFrequencyComponent(observation.pressure_Pa,cfg.sampling.sampleRate_Hz,"target",context.frequency_Hz);
 phasorRows{k}=[repmat(context,size(clean,2),1),table((1:size(clean,2)).',real(cs),imag(cs),real(cn),imag(cn),real(cx),imag(cx),real(selected.selection.weights),imag(selected.selection.weights), ...
 VariableNames=["channelIndex","cleanPhasorReal_Pa","cleanPhasorImag_Pa","noisePhasorReal_Pa","noisePhasorImag_Pa","mixturePhasorReal_Pa","mixturePhasorImag_Pa","weightReal","weightImag"])];
 rows{k}=[context,table(stem+"_samples.csv",true,true,VariableNames=["samplesFile","weightsExactlyReproduced","powersExactlyReproduced"])];
 if context.trialIndex==1
  fig=figure(Visible="off",Color="white",Position=[100,100,1200,850]); layout=tiledlayout(fig,3,1,TileSpacing="compact");
  for panel=1:3
   ax=nexttile(layout); set(ax,Color="white",XColor="black",YColor="black",GridColor=[0.6,0.6,0.6]);grid(ax,"on");hold(ax,"on");
   if panel==1,y=clean(:,1); label="Clean propagated pressure, mic 1";
   elseif panel==2,y=noise(:,1);label="Independent noise pressure, mic 1";
   else,y=observation.pressure_Pa(:,1);label="Noisy mixture pressure, mic 1";end
   plot(ax,1000*time_s,y,LineWidth=0.7,Color=[0,0.4,0.7]);ylabel(ax,"Pressure (Pa)",Color="black");title(ax,label,Color="black");
  end
  xlabel(layout,"Record-relative time (ms)",Color="black");
  title(layout,compose("Reconstructed observation %d, input %g dB, seed %d; component powers exactly match saved data",k,context.inputSNR_dB,context.randomSeed),Color="black");
  exportgraphics(fig,fullfile(outputDirectory,stem+"_waveforms.png"),Resolution=150);close(fig);
 end
end
reconstructionIndex=vertcat(rows{:});
writetable(reconstructionIndex,fullfile(outputDirectory,"reconstruction_index.csv"));
writetable(vertcat(phasorRows{:}),fullfile(outputDirectory,"target_phasors_and_weights.csv"));
metadata=createRunMetadata(root);
save(fullfile(outputDirectory,"reconstructed_H1_components.mat"),"observations","reconstructionIndex","cfg","metadata","-v7.3");
file=fopen(fullfile(outputDirectory,"README.md"),"w");
fprintf(file,"# Reconstructed synthetic H1 pressure records\n\nAll 16 H1 observations in the stacked azimuth-only smoke run, regenerated from the saved configuration, geometry and seeds. These are reconstructed records, not newly sampled conditions or measured recordings. Each noisy steering vector and every component-power trial value exactly reproduce the saved results.\n\nCSV samples use record-relative seconds and pascals; time begins at the cropped observation, not source emission. The propagation/crop calculation matches runDetectionStudy. Target phasors use the same rectangular mean-removed 2/M projection; weights must be applied with the nonconjugating transpose and divided by N. Original selected azimuths and powers are in the parent folder.\n\nThe two waveform images show the first H1 observation of each configured SNR, without selecting favorable trials. Clean/noise/mixture panels have separate vertical scales to show their actual amplitudes. Raw H0/calibration noise samples and the earlier planar H1 sample arrays are not reconstructed here; their complete saved statistics and seeds remain in the original tables.\n");fclose(file);
fprintf('All %d reconstructed H1 observations exactly reproduce noisy weights and published component powers.\n',numel(rows));
