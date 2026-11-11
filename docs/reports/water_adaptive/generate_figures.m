function generate_figures
%GENERATE_FIGURES Reproduce vector report figures from saved case metrics.
root=fileparts(mfilename("fullpath"));
t=readtable(fullfile(root,"data","summary.csv"),TextType="string");
stages=["direct","echo-2ms","echo-strong-1ms","tank-first-order", ...
    "channel-mismatch","independent-source","strong-interference"];
labels=["Direct","Echo: 2 ms","Echo: 1 ms, strong","Tank: first order", ...
    "Channel mismatch","Independent source","Strong interference"];
methods=["delay-and-sum","gated-delay-and-sum","gated-mvdr"];
names=["Full DAS (5 ms)","Gated DAS (1 ms)","Gated MVDR (1 ms)"];
colors=[.17,.25,.35;.00,.48,.53;.79,.39,.13];
f=figure(Visible="off",Color="w",Units="inches",Position=[1,1,7,3.7]);
ax=axes(f); hold(ax,"on");
for j=1:numel(methods)
    values=zeros(numel(stages),1);
    for s=1:numel(stages)
        rows=t.stage==stages(s) & t.method==methods(j);
        values(s)=100*mean(t.jointSuccess(rows));
    end
    y=(1:numel(stages)).'+(j-2)*.18;
    plot(ax,values,y,"o",Color=colors(j,:),MarkerFaceColor=colors(j,:), ...
        MarkerSize=5.5,DisplayName=names(j));
end
set(ax,YTick=1:numel(stages),YTickLabel=labels,YDir="reverse", ...
    FontName="Arial",FontSize=10,Box="off",TickDir="out", ...
    Color="white",XColor=[.16,.2,.25],YColor=[.16,.2,.25],GridColor=[.5,.5,.5]);
xlim(ax,[-3,103]); ylim(ax,[.5,7.5]); xticks(ax,0:20:100);
xlabel(ax,"Joint detection/localization success (%)");
grid(ax,"on"); ax.YGrid="off"; ax.GridAlpha=.12;
legend(ax,Location="southoutside",Orientation="horizontal",Box="off",FontSize=9,TextColor=[.16,.2,.25]);
ax.Position=[.27,.21,.69,.74];
exportgraphics(f,fullfile(root,"figures","gating_by_condition.pdf"),ContentType="vector");
close(f);

f=figure(Visible="off",Color="w",Units="inches",Position=[1,1,7,3.4]);
layout=tiledlayout(f,1,2,TileSpacing="compact",Padding="compact");
selected=["delay-and-sum","gated-delay-and-sum","mvdr","music-known","music-mdl"];
short=["DAS","Gated DAS","MVDR","MUSIC: declared","MUSIC: MDL"];
lineColors=[.17,.25,.35;.00,.48,.53;.79,.39,.13;.43,.35,.62;.34,.50,.32];
for panel=1:2
    ax=nexttile(layout); hold(ax,"on");
    for j=1:numel(selected)
        values=zeros(1,2);
        for ki=1:2
            count=[8,64]; rows=t.method==selected(j) & t.snapshotCount==count(ki);
            if panel==1, values(ki)=mean(t.meanAngularLoss_deg(rows));
            else, values(ki)=100*mean(t.jointSuccess(rows)); end
        end
        plot(ax,1:2,values,"-o",LineWidth=1.3,MarkerSize=4,DisplayName=short(j),Color=lineColors(j,:));
    end
    set(ax,XTick=1:2,XTickLabel=["8","64"],FontName="Arial",FontSize=9,Box="off",TickDir="out", ...
        Color="white",XColor=[.16,.2,.25],YColor=[.16,.2,.25],GridColor=[.5,.5,.5]);
    xlim(ax,[.85,2.15]); xlabel(ax,"Snapshots per record");
    if panel==1, ylabel(ax,"Mean angular loss (deg)"); ylim(ax,[25,40]);
    else, ylabel(ax,"Joint success (%)"); ylim(ax,[0,75]); end
    grid(ax,"on"); ax.GridAlpha=.12;
end
lg=legend(ax,Orientation="horizontal",NumColumns=3,FontSize=8,Box="off",TextColor=[.16,.2,.25]);
lg.Layout.Tile="south";
exportgraphics(f,fullfile(root,"figures","snapshot_comparison.pdf"),ContentType="vector");
close(f);
end
