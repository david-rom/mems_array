function plotWaterRobustnessStudy(study)
%PLOTWATERROBUSTNESSSTUDY Reproducible per-condition plots from saved tables.
arguments
    study (1,1) struct
end
t = study.summary;
groups = unique(t(:,["configurationId","frequency_Hz","inputSNR_dB","hardwareRealization"]),"rows","stable");
folder = fullfile(study.outputDirectory,"figures"); if ~isfolder(folder), mkdir(folder); end
for k = 1:height(groups)
    g = groups(k,:);
    subset = t(t.configurationId==g.configurationId & t.frequency_Hz==g.frequency_Hz & ...
        t.inputSNR_dB==g.inputSNR_dB & t.hardwareRealization==g.hardwareRealization,:);
    scenarios = unique(subset.scenarioId,"stable");
    fig = figure(Visible="off",Color="white",Position=[100,100,1200,700]);
    cleanup = onCleanup(@()close(fig));
    layout = tiledlayout(fig,2,ceil(numel(scenarios)/2),TileSpacing="compact");
    for s = scenarios.'
        ax = nexttile(layout); hold(ax,"on");
        set(ax,Color="white",XColor="black",YColor="black",GridColor=[.7,.7,.7], ...
            ColorOrder=[.0,.35,.65;.8,.25,.05;.1,.5,.25]);
        styles = ["-o","--s",":^"];
        for methodIndex = 1:numel(study.cfg.processing.methods)
            method = study.cfg.processing.methods(methodIndex);
            values = sortrows(subset(subset.scenarioId==s & subset.method==method,:),"duration_s");
            label = method;
            if any(~values.approximationValid), label=label+" (outside small-aperture range)"; end
            errorbar(ax,1000*values.duration_s,100*values.bothAxisRate, ...
                100*(values.bothAxisRate-values.bothAxisRateLower95), ...
                100*(values.bothAxisRateUpper95-values.bothAxisRate),styles(methodIndex),DisplayName=label,LineWidth=1.2);
        end
        title(ax,s,Interpreter="none",Color="black");
        xlabel(ax,"Observation (ms)",Color="black"); ylabel(ax,"Both axes within tolerance (%)",Color="black");
        ylim(ax,[0,100]); grid(ax,"on"); set(ax,"XScale","log");
        xlim(ax,[min(1000*values.duration_s)*.8,max(1000*values.duration_s)*1.2]);
        set(ax,XTick=unique(1000*values.duration_s));
        legend(ax,Location="best",Interpreter="none",FontSize=7,Color="white",TextColor="black",EdgeColor=[.7,.7,.7]);
    end
    title(layout,compose("SIMULATED: %s, %.0f Hz, %+.0f dB, hardware %d", ...
        g.configurationId,g.frequency_Hz,g.inputSNR_dB,g.hardwareRealization),Interpreter="none",Color="black");
    file = fullfile(folder,compose("comparison_%s_%gHz_%gdB_hw%d", ...
        g.configurationId,g.frequency_Hz,g.inputSNR_dB,g.hardwareRealization));
    exportgraphics(fig,file+".png",Resolution=150); exportgraphics(fig,file+".pdf",ContentType="vector");
    clear cleanup
end
end
