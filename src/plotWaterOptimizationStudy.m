function plotWaterOptimizationStudy(study)
%PLOTWATEROPTIMIZATIONSTUDY Held-out averages and device ranges, not pooled CIs.
arguments
    study (1,1) struct
end
t=study.summary; cfg=study.cfg;
groups=unique(t(:,["configurationId","frequency_Hz"]),"rows","stable");
folder=fullfile(study.outputDirectory,"figures"); if ~isfolder(folder), mkdir(folder); end
stages=string({cfg.evaluation.scenarios.id});
shortLabels=replace(stages,["plane-noiseless","plane-white","point-white", ...
    "point-hardware-correlated","point-echo","tank-first-order"], ...
    ["Plane clean","Plane + noise","Point + noise","Channel + corr.","Echo","Tank"]);
methods=cfg.comparison.methods(cfg.comparison.methods~="fourier-full");
colors=[0,.35,.65;.8,.25,.05;.1,.5,.25;.55,.2,.65;.4,.4,.1];
styles=["-o","--s",":^","-.d","-v"];
for k=1:height(groups)
    g=groups(k,:);
    fig=figure(Visible="off",Color="white",Position=[100,100,1200,800]);
    cleanup=onCleanup(@()close(fig));
    layout=tiledlayout(fig,2,1,TileSpacing="compact");
    for panel=1:2
        ax=nexttile(layout); hold(ax,"on");
        set(ax,Color="white",XColor="black",YColor="black",GridColor=[.7,.7,.7]);
        for j=1:numel(methods)
            meanValues=nan(1,numel(stages)); lower=meanValues; upper=meanValues;
            for s=1:numel(stages)
                rows=t(t.configurationId==g.configurationId & t.frequency_Hz==g.frequency_Hz & ...
                    t.stageId==stages(s) & t.method==methods(j) & t.eligible,:);
                if isempty(rows), continue; end
                values=rows.meanAngularError_deg;
                if panel==2, values=100*rows.bothAxisRate; end
                meanValues(s)=mean(values); lower(s)=mean(values)-min(values); upper(s)=max(values)-mean(values);
            end
            if all(isnan(meanValues)), continue; end
            errorbar(ax,1:numel(stages),meanValues,lower,upper,styles(j), ...
                Color=colors(j,:),DisplayName=methods(j),LineWidth=1.1);
        end
        set(ax,XTick=1:numel(stages),XTickLabel=shortLabels,XTickLabelRotation=15);
        grid(ax,"on"); xlim(ax,[.8,numel(stages)+.2]);
        if panel==1, ylabel(ax,"Mean physical angular error (deg)",Color="black");
        else, ylabel(ax,"Both-axis success (%)",Color="black"); ylim(ax,[0,100]); end
        legend(ax,Location="best",Interpreter="none",Color="white",TextColor="black",FontSize=8);
    end
    title(layout,compose("HELD-OUT SIMULATION: %s, %.0f Hz; bars are device ranges", ...
        g.configurationId,g.frequency_Hz),Interpreter="none",Color="black");
    file=fullfile(folder,compose("heldout_%s_%gHz",g.configurationId,g.frequency_Hz));
    exportgraphics(fig,file+".png",Resolution=150); exportgraphics(fig,file+".pdf",ContentType="vector");
    clear cleanup
end
end
