function plotArrayComparisonSlice(ax, rows, metric)
%PLOTARRAYCOMPARISONSLICE One matched condition, one row per configuration.
%   No averaging across frequencies, directions, counts, SNRs or detectors.
arguments
    ax (1,1) matlab.graphics.axis.Axes
    rows table
    metric (1,1) string {mustBeMember(metric,["detection","false-alarm","vertical","total","gain","output-snr"])}
end
cla(ax);
if isempty(rows), title(ax,"No rows match the selected conditions"); return; end
keys=["sensorCount","frequency_Hz","inputSNR_dB","detectorType","scope"];
if ~all(rows.scope=="fixed-direction-mixture")
    keys=[keys,"trueAzimuth_deg","trueElevation_deg"];
end
if height(unique(rows(:,keys),"rows"))~=1 || height(unique(rows(:,intersect(["configurationId","ringCount"],string(rows.Properties.VariableNames),"stable")),"rows"))~=height(rows)
    error("memsArray:AmbiguousChartSlice","Choose one count, frequency, SNR, direction and detector for a fair chart.");
end
names=replace(rows.configurationId,"-"," ");
if ismember("ringCount",string(rows.Properties.VariableNames))
    names=names+compose(" (K=%d)",rows.ringCount);
end
x=1:height(rows);
if metric=="detection" || metric=="false-alarm"
    prefix="detection"; label="Signals detected (%)";
    if metric=="false-alarm", prefix="falseAlarm"; label="False alarms (%)"; end
    y=100*rows.(prefix+"Probability");
    bar(ax,x,y); hold(ax,"on");
    errorbar(ax,x,y,100*(rows.(prefix+"Probability")-rows.(prefix+"LowerBound")),...
        100*(rows.(prefix+"UpperBound")-rows.(prefix+"Probability")),".",Color=[.5,.5,.5]);
    hold(ax,"off"); ylim(ax,[0,100]); ylabel(ax,label);
    title(ax,"Simulated rates with Wilson confidence intervals");
elseif metric=="vertical" || metric=="total"
    prefix="allVerticalError"; label="Vertical direction error (deg)";
    if metric=="total", prefix="allTotalAngularError"; label="Total angular error (deg)"; end
    y=[rows.(prefix+"Median_deg"),rows.(prefix+"P95_deg")];
    bar(ax,x,y);
    ylabel(ax,label); legend(ax,["Median","95th percentile"],Location="best");
    title(ax,"All signal-present trials; lower errors are better");
else
    field="gainVsReferenceSameBandwidth_dBMedian"; label="Gain vs same-bandwidth reference (dB)";
    if metric=="output-snr", field="outputSNR_dBMedian"; label="Output SNR median (dB)"; end
    y=rows.(field);bar(ax,x,y); ylabel(ax,label);
    title(ax,"All signal-present trials; finite-value median");
end
ax.XTick=x; ax.XTickLabel=cellstr(names); ax.XTickLabelRotation=15;
xlabel(ax,"Array layout"); grid(ax,"on");
hold(ax,"on");
for i=1:size(y,1)
    for j=1:size(y,2)
        value=y(i,j);offset=0;prefix="";
        if size(y,2)==2
            offset=(j-1.5)*.36;prefix="Median ";if j==2,prefix="p95 ";end
            unit=string(char(176));
        elseif metric=="detection" || metric=="false-alarm",unit="%";
        else,unit=" dB";
        end
        if ~isfinite(value)
            label=prefix+"N/A";position=0;
        elseif value==0
            label=prefix+"0"+unit;position=0;
            color=[.3,.65,.95];if j==2,color=[.95,.55,.15];end
            plot(ax,x(i)+offset,0,"o",Color=color,MarkerSize=5,HandleVisibility="off");
        elseif abs(value)<1e-3
            label=prefix+string(sprintf('%.6g',value))+unit;position=value;
        else
            continue
        end
        text(ax,x(i)+offset,position,label,HorizontalAlignment="center",...
            VerticalAlignment="bottom",FontSize=9,Interpreter="none");
    end
end
if ~any(isfinite(y),"all"),title(ax,"Matching rows exist, but this metric is unavailable (N/A)");end
hold(ax,"off");
end
