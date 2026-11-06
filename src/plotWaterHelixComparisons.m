function plotWaterHelixComparisons(summary, directory)
%PLOTWATERHELIXCOMPARISONS Separate azimuth/zenith and joint success by packing.
arguments
    summary table
    directory (1,1) string
end
if numel(unique(summary.studyGroup))~=1
    error("memsArray:MixedScreeningGroups","Plot main and stress separately.");
end
if max(summary.axialHeight_m)-min(summary.axialHeight_m)>1e-12
    error("memsArray:MixedWaterHeights","Plot each active height separately.");
end
if ~isfolder(directory), mkdir(directory); end
conditions = unique(summary(:,["frequency_Hz","inputSNR_dB"]),"rows","stable");
metrics = ["allAzimuthErrorP95_deg","allVerticalErrorP95_deg","withinBothAxisProbability","jointDetectionLocalizationProbability","detectionProbability","falseAlarmProbability"];
labels = ["Azimuth error p95 (deg)","Zenith error p95 (deg)","Both axes within tolerance (all H1)","Detected and both axes within tolerance (all H1)","Detection probability (Wilson CI)","False-alarm probability (Wilson CI)"];
for k = 1:height(conditions)
    c = conditions(k,:);
    rows = summary(summary.frequency_Hz==c.frequency_Hz & summary.inputSNR_dB==c.inputSNR_dB,:);
    fig = figure(Visible="off",Color="white",Position=[100,100,1400,1200]);
    cleanup = onCleanup(@()close(fig));
    tiles = tiledlayout(fig,3,2,TileSpacing="compact");
    title(tiles,compose("Nominal water / %s: H=%g mm, %g Hz, %g dB",rows.studyGroup(1),1000*rows.axialHeight_m(1),c.frequency_Hz,c.inputSNR_dB),Color="black");
    subtitle(tiles,"Packing = sensors/ring for stacks; samples/turn/PER STRAND for helices; fixed diameter and height",Color="black");
    ids = unique(rows.configurationId,"stable"); colors = lines(numel(ids));
    for panel = 1:6
        ax = nexttile(tiles); hold(ax,"on");
        for j = 1:numel(ids)
            for packing = unique(rows.packingCount).'
                v = sortrows(rows(rows.configurationId==ids(j) & rows.packingCount==packing,:),"sensorCount");
                style = "-o"; if packing==8, style = "--s"; end
                if packing==16, style = ":^"; end
                if packing==32, style = "-.d"; end
                name = compose("%s P%d",ids(j),packing);
                y = v.(metrics(panel));
                if panel<=2
                    plot(ax,v.sensorCount,y,style,Color=colors(j,:),DisplayName=name);
                else
                    prefix = "withinBothAxis";
                    if panel==4, prefix = "jointDetectionLocalization"; end
                    if panel==5, prefix = "detection"; end
                    if panel==6, prefix = "falseAlarm"; end
                    errorbar(ax,v.sensorCount,y,y-v.(prefix+"LowerBound"),v.(prefix+"UpperBound")-y,style,Color=colors(j,:),DisplayName=name);
                    ylim(ax,[0,1]);
                end
            end
        end
        if panel==6, yline(ax,rows.nominalFalseAlarmProbability(1),"k:",HandleVisibility="off"); end
        if panel<=2
            yline(ax,rows.axisTolerance_deg(1),"k:",HandleVisibility="off");
            ylim(ax,[0,180]);
        end
        set(ax,Color="white",XColor="black",YColor="black");
        xticks(ax,unique(rows.sensorCount)); xlabel(ax,"Total microphones"); ylabel(ax,labels(panel)); grid(ax,"on");
        if panel==1, legend(ax,Location="best",Interpreter="none",FontSize=7,Color="white",TextColor="black"); end
    end
    stem = fullfile(directory,compose("axis_comparison_%gHz_%+gdB",c.frequency_Hz,c.inputSNR_dB));
    exportgraphics(fig,stem+".pdf",ContentType="vector"); exportgraphics(fig,stem+".png",Resolution=160);
    clear cleanup
end
end
