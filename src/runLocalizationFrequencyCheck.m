function report = runLocalizationFrequencyCheck(cfg)
%RUNLOCALIZATIONFREQUENCYCHECK Compare known-tone and blind selection, paired seeds.
%   Both runs retain original physical assumptions and identical conditions.
%   Known frequency is a diagnostic/known-tone benchmark, never a blind claim.
arguments
    cfg (1,1) struct
end
root = string(fileparts(fileparts(mfilename("fullpath"))));
outputDirectory = string(resolveProjectPath(root,string(cfg.output.directory)));
if ~isfolder(outputDirectory), mkdir(outputDirectory); end
requestedFigures = cfg.output.writeFigures;
modes = ["dominant","target"]; runs = cell(2,1); tables = cell(2,1);
for k = 1:2
    modeCfg = cfg; modeCfg.localization.frequencySelection = modes(k);
    modeCfg.output.directory = fullfile(outputDirectory,modes(k));
    modeCfg.output.writeFigures = false;
    runs{k} = runArrayComparisonStudy(modeCfg);
    [~,tables{k}] = buildArrayComparisonTables(runs{k});
    tables{k}.frequencySelection = repmat(modes(k),height(tables{k}),1);
end
% Any seed/statistic change invalidates the intended paired comparison.
pairingKeys = ["blockIndex","detectorType","hypothesis","randomSeed","trialIndex","trueAzimuth_deg","trueElevation_deg"];
if ~isequaln(runs{1}.trials(:,pairingKeys),runs{2}.trials(:,pairingKeys)) || ...
        ~isequaln(runs{1}.calibrationTrials,runs{2}.calibrationTrials) || ...
        ~isequaln(runs{1}.trials.statistic_Pa2,runs{2}.trials.statistic_Pa2) || ...
        ~isequaln(runs{1}.trials.detected,runs{2}.trials.detected)
    error("memsArray:UnpairedLocalizationCheck","Frequency modes did not receive identical detector observations.");
end
report.summary = vertcat(tables{:});
report.pairingVerified = true;
trialKeys = [pairingKeys,"configurationId","sensorCount","ringCount","frequency_Hz","inputSNR_dB"];
mask = runs{1}.trials.hypothesis=="H1" & runs{1}.trials.detectorType=="beamformed-target-bin";
paired = runs{1}.trials(mask,trialKeys);
paired.dominantFrequency_Hz = runs{1}.trials.estimatedFrequency_Hz(mask);
paired.targetFrequency_Hz = runs{2}.trials.estimatedFrequency_Hz(mask);
paired.dominantError_deg = runs{1}.trials.totalAngularError_deg(mask);
paired.targetError_deg = runs{2}.trials.totalAngularError_deg(mask);
paired.errorReduction_deg = paired.dominantError_deg-paired.targetError_deg;
paired.dominantSelectedWrongFrequency = abs(paired.dominantFrequency_Hz-paired.frequency_Hz)>1e-9;
report.pairedTrials = paired;
groups = unique(paired(:,["configurationId","sensorCount","ringCount","frequency_Hz","inputSNR_dB"]),"rows","stable");
groups.numTrials = zeros(height(groups),1);
groups.wrongFrequencyCount = zeros(height(groups),1);
for k = 1:height(groups)
    g = groups(k,:);
    selected = paired.configurationId==g.configurationId & paired.sensorCount==g.sensorCount & ...
        paired.ringCount==g.ringCount & paired.frequency_Hz==g.frequency_Hz & paired.inputSNR_dB==g.inputSNR_dB;
    groups.numTrials(k) = sum(selected);
    groups.wrongFrequencyCount(k) = sum(paired.dominantSelectedWrongFrequency(selected));
end
groups.wrongFrequencyRate = groups.wrongFrequencyCount./groups.numTrials;
report.frequencyFailures = groups;
report.configuration = cfg;
writetable(report.summary,fullfile(outputDirectory,"frequency_mode_summary.csv"));
writetable(paired,fullfile(outputDirectory,"paired_localization_trials.csv"));
writetable(groups,fullfile(outputDirectory,"frequency_selection_failures.csv"));
save(fullfile(outputDirectory,"frequency_mode_check.mat"),"report");
if requestedFigures, plotFrequencyModes(report.summary,outputDirectory); end
fid = fopen(fullfile(outputDirectory,"READ_ME.md"),"w");
if fid<0, error("memsArray:LocalizationCheckReport","Cannot write diagnostic report."); end
cleanup = onCleanup(@()fclose(fid));
fprintf(fid,"# Localization frequency-selection check\n\nPaired synthetic observations: detector calibration trials, statistics, decisions and random seeds verified identical between modes. Only localization frequency selection changes.\n\n");
fprintf(fid,"dominant selects the strongest aggregate non-DC FFT bin; target uses the explicitly known simulated tone. Target is an engineering benchmark when the frequency is known, not measured or blind-frequency performance. All physical, geometry and noise settings remain unchanged.\n\n");
fprintf(fid,"frequency_mode_summary.csv keeps every detector and condition. Paired trials contain one shared localization result per signal-present observation (beamformed detector rows only, avoiding triple counting). Frequency-selection failures are counted separately. Median/p95 errors are sample summaries, not confidence limits or acceptance labels. This is a bounded diagnostic; do not equate its trial resolution with a full hardware validation.\n\n");
fprintf(fid,"The SNR grid is synthetic and remains a stress test; this run does not derive an operating SNR range from the hydrophone recording. Missing source/background labels prevent that inference. Planar elevation ambiguity and other model limitations remain.\n");
end

function plotFrequencyModes(summary,directory)
summary = summary(summary.detectorType=="beamformed-target-bin",:);
conditions = unique(summary(:,["configurationId","ringCount","frequency_Hz"]),"rows","stable");
for k = 1:height(conditions)
    c = conditions(k,:);
    rows = summary(summary.configurationId==c.configurationId & summary.ringCount==c.ringCount & summary.frequency_Hz==c.frequency_Hz,:);
    fig = figure(Visible="off",Color="white",Position=[100,100,1200,560]);
    cleanup = onCleanup(@()close(fig));
    tiles = tiledlayout(fig,1,2);
    title(tiles,sprintf("Synthetic frequency-selection check: %s, K=%d, %g Hz",c.configurationId,c.ringCount,c.frequency_Hz),Interpreter="none",Color="black");
    subtitle(tiles,"Same observations; solid = known tone, dashed = strongest FFT bin",Color="black");
    counts = unique(rows.sensorCount); palette = lines(numel(counts));
    metrics = ["allTotalAngularErrorMedian_deg","allTotalAngularErrorP95_deg"];
    labels = ["Total angular error median (deg)","Total angular error p95 (deg)"];
    for panel = 1:2
        ax = nexttile(tiles); hold(ax,"on"); set(ax,Color="white",XColor="black",YColor="black");
        for n = 1:numel(counts)
            for mode = ["target","dominant"]
                selected = sortrows(rows(rows.sensorCount==counts(n) & rows.frequencySelection==mode,:),"inputSNR_dB");
                style = "-o"; if mode=="dominant", style = "--s"; end
                plot(ax,selected.inputSNR_dB,selected.(metrics(panel)),style,Color=palette(n,:),DisplayName=compose("N=%d, %s",counts(n),mode));
            end
        end
        xlabel(ax,"Configured input SNR (dB)"); ylabel(ax,labels(panel)); grid(ax,"on");
        if panel==1, legend(ax,Location="best",Interpreter="none",FontSize=8,Color="white",TextColor="black"); end
    end
    stem = sprintf("frequency_check_%s_K%d_%gHz",c.configurationId,c.ringCount,c.frequency_Hz);
    exportgraphics(fig,fullfile(directory,stem+".png"),Resolution=160);
    exportgraphics(fig,fullfile(directory,stem+".pdf"),ContentType="vector");
    clear cleanup
end
end
