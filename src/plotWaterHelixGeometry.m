function plotWaterHelixGeometry(g, stem)
%PLOTWATERHELIXGEOMETRY Sensor coordinates; connection lines are guides only.
arguments
    g (1,1) struct
    stem (1,1) string
end
p = 1000*g.sensorPositions_m;
fig = figure(Visible="off",Color="white",Position=[100,100,1000,750]);
cleanup = onCleanup(@()close(fig));
ax = axes(fig); hold(ax,"on");
if g.strandCount>0
    for strand = 1:g.strandCount
        mask = g.layout.channels.strandIndex==strand;
        plot3(ax,p(mask,1),p(mask,2),p(mask,3),"-o",LineWidth=1.3,DisplayName=compose("Strand %d",strand));
    end
else
    for ring = 1:g.ringCount
        mask = g.layout.channels.ringIndex==ring;
        q = p(mask,:); closed = [q;q(1,:)];
        plot3(ax,closed(:,1),closed(:,2),closed(:,3),"-o",DisplayName=compose("Ring %d",ring));
    end
end
axis(ax,"equal"); grid(ax,"on"); view(ax,35,25);
set(ax,Color="white",XColor="black",YColor="black",ZColor="black");
xlabel(ax,"x (mm)"); ylabel(ax,"y (mm)"); zlabel(ax,"z (mm)");
title(ax,compose("%s: N=%d, packing=%d",g.configurationId,g.sensorCount,g.packingCount),Interpreter="none",Color="black");
subtitle(ax,compose("Sensor diameter %.3f mm; active height %.3f mm; guide lines are not acoustic paths",1000*g.metrics.radialDiameter_m,1000*g.metrics.axialHeight_m),Color="black");
legend(ax,Location="eastoutside",TextColor="black",Color="white");
exportgraphics(fig,stem+".pdf",ContentType="vector");
exportgraphics(fig,stem+".png",Resolution=160);
end
