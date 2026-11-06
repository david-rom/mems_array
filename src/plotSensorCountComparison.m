function plotSensorCountComparison(summary, outputDirectory)
%PLOTSENSORCOUNTCOMPARISON Within-design SNR and cross-design count curves.
%   Ring counts, frequencies, detectors and SNR conditions remain separate.
arguments
    summary table
    outputDirectory (1,1) string
end
withinKeys = ["configurationId","ringCount","frequency_Hz","detectorType"];
within = unique(summary(:,withinKeys),"rows","stable");
for k = 1:height(within)
    c = within(k,:);
    rows = summary(summary.configurationId==c.configurationId & summary.ringCount==c.ringCount & ...
        summary.frequency_Hz==c.frequency_Hz & summary.detectorType==c.detectorType,:);
    rows.seriesLabel = compose("N=%d",rows.sensorCount);
    stem = sprintf("within_%s_K%d_%gHz_%s",c.configurationId,c.ringCount,c.frequency_Hz,c.detectorType);
    heading = sprintf("Simulated: %s, K=%d, %g Hz, %s",c.configurationId,c.ringCount,c.frequency_Hz,c.detectorType);
    drawPanels(rows,"inputSNR_dB","Configured input SNR at 1 m (dB)",heading,fullfile(outputDirectory,stem));
end
acrossKeys = ["frequency_Hz","inputSNR_dB","detectorType"];
across = unique(summary(:,acrossKeys),"rows","stable");
for k = 1:height(across)
    c = across(k,:);
    rows = summary(summary.frequency_Hz==c.frequency_Hz & summary.inputSNR_dB==c.inputSNR_dB & ...
        summary.detectorType==c.detectorType,:);
    rows.seriesLabel = rows.configurationId+compose(" (K=%d)",rows.ringCount);
    stem = sprintf("across_%gHz_%+gdB_%s",c.frequency_Hz,c.inputSNR_dB,c.detectorType);
    heading = sprintf("Simulated: %g Hz, input SNR %g dB, %s",c.frequency_Hz,c.inputSNR_dB,c.detectorType);
    drawPanels(rows,"sensorCount","Total sensors, N",heading,fullfile(outputDirectory,stem));
end
end

function drawPanels(rows, xName, xLabel, heading, stem)
metrics = ["detectionProbability","falseAlarmProbability","allTotalAngularErrorMedian_deg", ...
    "allTotalAngularErrorP95_deg","gainVsReferenceSameBandwidth_dBMedian","detectorRuntimePerEvaluation_s"];
labels = ["Detection probability (Wilson CI)","False-alarm probability (Wilson CI)", ...
    "Total angular error median (deg)","Total angular error p95 (deg)", ...
    "Gain vs reference median (dB)","Detector time per evaluation (s)"];
fig = figure(Visible="off",Color="white",Position=[100,100,1250,900]);
cleanup = onCleanup(@()close(fig));
tiles = tiledlayout(fig,3,2,TileSpacing="compact");
title(tiles,heading,Interpreter="none",Color="black");
subtitle(tiles,"Localization and same-bandwidth gain use all H1 trials",Color="black");
for panel = 1:numel(metrics)
    ax = nexttile(tiles); hold(ax,"on");
    set(ax,Color="white",XColor="black",YColor="black");
    colororder(ax,[0,.447,.741;.85,.325,.098;.466,.674,.188;.494,.184,.556;.301,.745,.933;.635,.078,.184]);
    for name = unique(rows.seriesLabel,"stable").'
        values = sortrows(rows(rows.seriesLabel==name,:),xName);
        if numel(unique(values.(xName)))~=height(values)
            error("memsArray:AmbiguousSensorCountSeries","Series has more than one row at an x value.");
        end
        y = values.(metrics(panel));
        if panel<=2
            prefix = "detection"; if panel==2, prefix = "falseAlarm"; end
            errorbar(ax,values.(xName),y,y-values.(prefix+"LowerBound"), ...
                values.(prefix+"UpperBound")-y,"-o",DisplayName=name);
        else
            plot(ax,values.(xName),y,"-o",DisplayName=name);
        end
    end
    if panel<=2, ylim(ax,[0,1]); end
    if panel==2
        yline(ax,rows.nominalFalseAlarmProbability(1),"k:","Nominal Pfa",HandleVisibility="off");
    end
    xlabel(ax,xLabel,Color="black"); ylabel(ax,labels(panel),Color="black"); grid(ax,"on");
    if xName=="sensorCount", xticks(ax,unique(rows.sensorCount)); end
    if panel==1, legend(ax,Location="best",Interpreter="none",Color="white",TextColor="black"); end
end
exportgraphics(fig,stem+".pdf",ContentType="vector");
exportgraphics(fig,stem+".png",Resolution=160);
end
