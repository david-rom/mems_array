function plotArrayRingSweep(results)
%PLOTARRAYRINGSWEEP Discrete total-microphone by stack-ring response maps.
%   One layout/frequency/SNR per figure; no aggregation across conditions.
arguments
    results (1,1) struct
end
[~,pooled]=buildArrayComparisonTables(results);
pooled=pooled(pooled.detectorType=="beamformed-target-bin" & startsWith(pooled.configurationId,"stacked"),:);
conditions=unique(pooled(:,["configurationId","frequency_Hz","inputSNR_dB"]),"rows","stable");
metrics=["detectionProbability","allAzimuthErrorP95_deg","allTotalAngularErrorMedian_deg","gainVsReferenceSameBandwidth_dBMedian"];
labels=["Detection probability","All-H1 azimuth error p95 (deg)","All-H1 total angular error median (deg)","Same-bandwidth SNR gain median (dB)"];
for k=1:height(conditions)
    c=conditions(k,:);
    rows=pooled(pooled.configurationId==c.configurationId & pooled.frequency_Hz==c.frequency_Hz & pooled.inputSNR_dB==c.inputSNR_dB,:);
    if numel(unique(rows.ringCount))<2, continue; end
    counts=unique(rows.sensorCount).'; rings=unique(rows.ringCount).';
    fig=figure(Visible="off",Color="white",Position=[100,100,1100,780]);
    cleanup=onCleanup(@()close(fig));
    tiles=tiledlayout(fig,2,2);
    title(tiles,sprintf("Simulated fixed-envelope ring sweep: %s, %.0f Hz, %+.0f dB",c.configurationId,c.frequency_Hz,c.inputSNR_dB),Interpreter="none",Color="black");
    for panel=1:numel(metrics)
        values=NaN(numel(rings),numel(counts));
        for i=1:numel(rings)
            for j=1:numel(counts)
                match=rows(rows.ringCount==rings(i) & rows.sensorCount==counts(j),:);
                if height(match)~=1
                    error("memsArray:IncompleteRingSweep","Each count/ring combination must have exactly one pooled row.");
                end
                values(i,j)=match.(metrics(panel));
            end
        end
        ax=nexttile(tiles);
        imagesc(ax,1:numel(counts),1:numel(rings),values);
        set(ax,Color="white",XColor="black",YColor="black");
        ax.YDir="normal"; ax.XTick=1:numel(counts); ax.XTickLabel=string(counts);
        ax.YTick=1:numel(rings); ax.YTickLabel=string(rings);
        xlabel(ax,"Total microphones, N",Color="black"); ylabel(ax,"Stack rings, K",Color="black");
        title(ax,labels(panel),Color="black"); scale=colorbar(ax); scale.Color="black";
        if panel==1, clim(ax,[0,1]); end
        for i=1:numel(rings)
            for j=1:numel(counts)
                text(ax,j,i,sprintf("%.3g",values(i,j)),HorizontalAlignment="center",Color="black",BackgroundColor="white",FontSize=10);
            end
        end
    end
    stem=sprintf("ring_sweep_%s_%.0fHz_%+gdB",c.configurationId,c.frequency_Hz,c.inputSNR_dB);
    exportgraphics(fig,fullfile(results.outputDirectory,stem+".pdf"),ContentType="vector");
    exportgraphics(fig,fullfile(results.outputDirectory,stem+".png"),Resolution=160);
    clear cleanup
end
end
