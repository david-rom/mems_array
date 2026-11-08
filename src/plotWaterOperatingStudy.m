function plotWaterOperatingStudy(study)
%PLOTWATEROPERATINGSTUDY Frozen-condition curves and oracle clean-gate atlas.
% Bands are min/max across independent noise replicates, NOT confidence
% intervals. Per-replicate conditional Wilson bounds remain in CSV files.
arguments
    study (1,1) struct
end
folder=fullfile(study.outputDirectory,"figures"); if ~isfolder(folder), mkdir(folder); end
s=study.summary; a=study.atlas; levels=study.cfg.operating.sourceReferenceSNRs_dB;
for geometry=unique(s.configurationId,"stable").'
    for frequency=unique(s.frequency_Hz).'
        subset=s(s.configurationId==geometry & s.frequency_Hz==frequency,:);
        conditions=unique(subset.conditionId,"stable");
        metrics=["jointRate","pd","pfa","meanAngularError_deg"];
        yLabels=["Detection AND both-axis success","Detection probability","False-alarm probability","Mean physical angular error (deg)"];
        for metricIndex=1:numel(metrics)
        figureHandle=figure(Visible="off",Color="white",Position=[100,100,1450,850]);
        layout=tiledlayout(2,3,TileSpacing="compact",Padding="compact");
        colors=[0,.35,.65;.8,.25,.05;.1,.5,.25]; styles=["-o","--s",":^"];
        if numel(study.cfg.operating.sweepGateDurations_s)>3
            colors=lines(numel(study.cfg.operating.sweepGateDurations_s));
            styles=repmat("-o",1,size(colors,1));
        end
        for c=1:numel(conditions)
            ax=nexttile(layout); hold(ax,"on");
            set(ax,Color="white",XColor="black",YColor="black",GridColor=[.7,.7,.7]);
            current=subset(subset.conditionId==conditions(c) & ...
                subset.burstDuration_s==max(subset.burstDuration_s) & ...
                subset.gateOffset_s==min(subset.gateOffset_s),:);
            gates=unique(current.gateDuration_s); handles=gobjects(numel(gates),1); labels=strings(size(gates));
            for g=1:numel(gates)
                values=zeros(numel(levels),3);
                for l=1:numel(levels)
                    v=current.(metrics(metricIndex))(current.gateDuration_s==gates(g) & current.sourceReferenceSNR_dB==levels(l));
                    values(l,:)=[mean(v),min(v),max(v)];
                end
                fill(ax,[levels,fliplr(levels)],[values(:,2).',flipud(values(:,3)).'],colors(g,:), ...
                    FaceAlpha=.12,EdgeColor="none",HandleVisibility="off");
                handles(g)=plot(ax,levels,values(:,1),styles(g),Color=colors(g,:),LineWidth=1.5);
                labels(g)=compose("Gate %.1f ms",gates(g)*1000);
            end
            title(ax,conditions(c),Interpreter="none",Color="black"); xlabel(ax,"Source-reference SNR at 1 m (dB)",Color="black");
            ylabel(ax,yLabels(metricIndex),Color="black");
            if metrics(metricIndex)=="meanAngularError_deg"
                ylim(ax,[0,180]);
            elseif metrics(metricIndex)=="pfa"
                ylim(ax,[0,.15]);
            else
                ylim(ax,[0,1]);
            end
            grid(ax,"on");
            legend(ax,handles,labels,Location="northwest",FontSize=8,Color="white",TextColor="black");
        end
        title(layout,[compose("%s | %.0f Hz | SIMULATED",geometry,frequency); ...
            compose("Burst %g ms; gate start %g ms; bands: noise-replicate range", ...
            max(subset.burstDuration_s)*1000,min(subset.gateOffset_s)*1000)],Interpreter="none",Color="black");
        name=compose("level_%s_%s_%gHz",metrics(metricIndex),geometry,frequency);
        exportgraphics(figureHandle,fullfile(folder,name+".png"),Resolution=160);
        exportgraphics(figureHandle,fullfile(folder,name+".pdf"),ContentType="vector"); close(figureHandle);
        end
        figureHandle=figure(Visible="off",Color="white",Position=[100,100,1450,850]);
        layout=tiledlayout(2,3,TileSpacing="compact",Padding="compact");
        subset=a(a.configurationId==geometry & a.frequency_Hz==frequency,:);
        for c=1:numel(conditions)
            ax=nexttile(layout);
            current=subset(subset.conditionId==conditions(c) & subset.burstDuration_s==max(subset.burstDuration_s) & ...
                subset.gateOffset_s==min(subset.gateOffset_s),:);
            gates=unique(current.gateDuration_s); directions=unique(current.directionIndex);
            clean=zeros(numel(directions),numel(gates));
            for g=1:numel(gates)
                for d=1:numel(directions)
                    clean(d,g)=current.cleanAllSensorSampleFraction(current.gateDuration_s==gates(g) & current.directionIndex==directions(d));
                end
            end
            imagesc(ax,1:numel(gates),directions,clean,[0,1]);
            set(ax,Color="white",XColor="black",YColor="black");
            colorHandle=colorbar(ax); colorHandle.Color="black";
            xticks(ax,1:numel(gates)); xticklabels(ax,compose("%g",gates*1000));
            xlabel(ax,"Gate duration (ms)",Color="black"); ylabel(ax,"Declared source direction index",Color="black");
            title(ax,conditions(c),Interpreter="none",Color="black");
        end
        title(layout,[compose("%s | %.0f Hz | SIMULATED clean direct sample fraction",geometry,frequency); ...
            compose("Burst %g ms; gate start %g ms; clean means direct on every sensor, reflection on none", ...
            max(subset.burstDuration_s)*1000,min(subset.gateOffset_s)*1000)],Interpreter="none",Color="black");
        name=compose("timing_atlas_%s_%gHz",geometry,frequency);
        exportgraphics(figureHandle,fullfile(folder,name+".png"),Resolution=160);
        exportgraphics(figureHandle,fullfile(folder,name+".pdf"),ContentType="vector"); close(figureHandle);
    end
end
end
