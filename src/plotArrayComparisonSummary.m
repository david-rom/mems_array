function plotArrayComparisonSummary(results)
%PLOTARRAYCOMPARISONSUMMARY Fixed-direction-mixture comparison by count/frequency.
%   Detection error bars are Wilson intervals; localization lines are medians.
arguments
    results (1,1) struct
end
[~,pooled]=buildArrayComparisonTables(results);
summary = pooled(pooled.detectorType=="beamformed-target-bin",:);
for n=unique(summary.sensorCount).'
    for f=unique(summary.frequency_Hz).'
        selected = summary(summary.sensorCount==n & summary.frequency_Hz==f,:);
        fig = figure(Visible="off",Color="white",Position=[100,100,1100,750]);
        cleanup = onCleanup(@()close(fig));
        layout = tiledlayout(fig,2,2);
        title(layout,sprintf("Simulated 3D comparison: N=%d, %.0f Hz",n,f),Color="black");
        metrics=["detectionProbability","allVerticalErrorMedian_deg","allTotalAngularErrorMedian_deg","gainVsReferenceSameBandwidth_dBMedian"];
        labels=["Detection probability (Wilson intervals)","All-H1 vertical error median (deg)","All-H1 total angular error median (deg)","All-H1 gain vs target reference median (dB)"];
        for panel=1:4
            ax=nexttile(layout); hold(ax,"on");
            set(ax,Color="white",XColor="black",YColor="black",GridColor=[.5,.5,.5]);
            colororder(ax,[0,.447,.741;.85,.325,.098;.466,.674,.188;.494,.184,.556]);
            for id=results.configuration.comparison.configurations
                for ringCount=unique(selected.ringCount(selected.configurationId==id)).'
                    rows=sortrows(selected(selected.configurationId==id & selected.ringCount==ringCount,:),"inputSNR_dB");
                    seriesName=id+compose(" (K=%d)",ringCount);
                    y=rows.(metrics(panel));
                    if panel==1
                        errorbar(ax,rows.inputSNR_dB,y,y-rows.detectionLowerBound,rows.detectionUpperBound-y,"-o",DisplayName=seriesName);
                    else
                        plot(ax,rows.inputSNR_dB,y,"-o",DisplayName=seriesName);
                    end
                end
            end
            xlabel(ax,"Configured input SNR at 1 m (dB)",Color="black"); ylabel(ax,labels(panel),Color="black"); grid(ax,"on");
            if panel==1
                ylim(ax,[0,1]);
                legend(ax,Location="best",Interpreter="none",Color="white",TextColor="black",EdgeColor=[.3,.3,.3]);
            end
        end
        exportgraphics(fig,fullfile(results.outputDirectory,sprintf("comparison_N%d_%.0fHz.pdf",n,f)),ContentType="vector");
        clear cleanup
    end
end
end
