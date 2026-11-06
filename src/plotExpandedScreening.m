function plotExpandedScreening(summary, directory)
%PLOTEXPANDEDSCREENING Four performance metrics; main/stress never mixed.
arguments
    summary table
    directory (1,1) string
end
if numel(unique(summary.studyGroup))~=1, error("memsArray:MixedScreeningGroups","Plot main and stress separately."); end
if ~isfolder(directory), mkdir(directory); end
within = unique(summary(:,["configurationId","frequency_Hz"]),"rows","stable");
for k = 1:height(within)
    c = within(k,:);
    rows = summary(summary.configurationId==c.configurationId & summary.frequency_Hz==c.frequency_Hz,:);
    rows.seriesLabel = compose("N=%d",rows.sensorCount);
    stem = sprintf("within_%s_%gHz",c.configurationId,c.frequency_Hz);
    heading = sprintf("Simulated %s / %s: %s, %g Hz",rows.mediumName(1),rows.studyGroup(1),c.configurationId,c.frequency_Hz);
    panels(rows,"inputSNR_dB","Configured input SNR (dB)",heading,fullfile(directory,stem));
end
across = unique(summary(:,["frequency_Hz","inputSNR_dB"]),"rows","stable");
for k = 1:height(across)
    c = across(k,:);
    rows = summary(summary.frequency_Hz==c.frequency_Hz & summary.inputSNR_dB==c.inputSNR_dB,:);
    rows.seriesLabel = rows.configurationId;
    stem = sprintf("across_%gHz_%+gdB",c.frequency_Hz,c.inputSNR_dB);
    heading = sprintf("Simulated %s / %s: %g Hz, input SNR %g dB",rows.mediumName(1),rows.studyGroup(1),c.frequency_Hz,c.inputSNR_dB);
    panels(rows,"sensorCount","Total sensors, N",heading,fullfile(directory,stem));
end
end

function panels(rows,xName,xLabel,heading,stem)
metrics = ["detectionProbability","falseAlarmProbability","allTotalAngularErrorMedian_deg","allTotalAngularErrorP95_deg"];
labels = ["Detection probability (Wilson CI)","False-alarm probability (Wilson CI)","Total angular error median (deg)","Total angular error p95 (deg)"];
fig = figure(Visible="off",Color="white",Position=[100,100,1200,780]);
cleanup = onCleanup(@()close(fig));
tiles = tiledlayout(fig,2,2,TileSpacing="compact"); title(tiles,heading,Interpreter="none",Color="black");
subtitle(tiles,sprintf("Known tone; all signal-present trials; observation %.0f ms",1000*rows.observationDuration_s(1)),Color="black");
palette = [0,.447,.741;.85,.325,.098;.466,.674,.188;.494,.184,.556;.635,.078,.184;.301,.745,.933];
for panel = 1:4
    ax = nexttile(tiles); hold(ax,"on"); colororder(ax,palette);
    set(ax,Color="white",XColor="black",YColor="black");
    for label = unique(rows.seriesLabel,"stable").'
        values = sortrows(rows(rows.seriesLabel==label,:),xName);
        if numel(unique(values.(xName)))~=height(values), error("memsArray:AmbiguousScreeningPlot","Series has duplicate x coordinates."); end
        y = values.(metrics(panel));
        if panel<=2
            prefix = "detection"; if panel==2, prefix = "falseAlarm"; end
            errorbar(ax,values.(xName),y,y-values.(prefix+"LowerBound"),values.(prefix+"UpperBound")-y,"-o",DisplayName=label);
            ylim(ax,[0,1]);
        else
            plot(ax,values.(xName),y,"-o",DisplayName=label);
        end
    end
    if panel==2, yline(ax,rows.nominalFalseAlarmProbability(1),"k:","Nominal Pfa",HandleVisibility="off"); end
    xlabel(ax,xLabel,Color="black"); ylabel(ax,labels(panel),Color="black"); grid(ax,"on");
    if xName=="sensorCount", xticks(ax,unique(rows.sensorCount)); end
    if panel==1, legend(ax,Location="best",Interpreter="none",Color="white",TextColor="black"); end
end
exportgraphics(fig,stem+".pdf",ContentType="vector");
exportgraphics(fig,stem+".png",Resolution=160);
end
