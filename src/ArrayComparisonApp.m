classdef ArrayComparisonApp < handle
    %ARRAYCOMPARISONAPP Code-based study configuration, execution and inspection.
    % UI state is separate from scientific configuration and saved results.
    properties (SetAccess=private)
        Figure
        Controls = struct()
        Configuration = struct()
        Results = struct()
        MasterTable = table()
        PooledTable = table()
        Running = false
        StatusText = "Ready"
    end
    properties (Access=private)
        CancelRequested = false
        CloseRequested = false
        FilterFields = ["sensorCount","frequency_Hz","inputSNR_dB","detectorType","trueAzimuth_deg","trueElevation_deg","ringCount"]
        FilterControls
        MasterUI
        PooledUI
        PreviewUI
        PreviewText
        StatusUI
        ChartAxes
        ChartControls
        ChartDirection
        ChartMetric
        ConfigWidgets = {}
    end
    methods
        function app=ArrayComparisonApp(options)
            arguments
                options.Visible (1,1) string {mustBeMember(options.Visible,["on","off"])} = "on"
            end
            app.Figure=uifigure(Name="MEMS array study",Position=[70,60,1380,880],Visible="off",...
                CloseRequestFcn=@(~,~)app.closeApp());
            outer=uigridlayout(app.Figure,[1,2],ColumnWidth={375,'1x'});
            app.buildConfigurationPanel(outer);
            app.buildResultsPanel(outer);
            app.setConfiguration(arrayComparisonAppConfig("small"));
            app.previewStudy();
            app.Figure.Visible=options.Visible;
        end

        function delete(app)
            if ~isempty(app.Figure) && isvalid(app.Figure), delete(app.Figure); end
        end

        function setConfiguration(app,cfg)
            if app.Running, error("memsArray:AppBusy","Stop the active study before changing settings."); end
            validateArrayComparisonConfig(cfg);
            app.Configuration=cfg;
            app.Controls.layouts.Value=cellstr(cfg.comparison.configurations);
            vectorFields={"counts",cfg.array.sensorCounts;"frequencies",cfg.signal.frequencies_Hz;...
                "snrs",cfg.noise.inputSNR_dB;"azimuths",cfg.source.azimuths_deg;"elevations",cfg.source.elevations_deg};
            for k=1:size(vectorFields,1)
                app.Controls.(vectorFields{k,1}).Value=char(strjoin(compose("%.17g",vectorFields{k,2})," "));
            end
            app.Controls.rings.Value=char(strjoin(compose("%.17g",cfg.comparison.numRings)," "));
            app.Controls.height.Value=cfg.comparison.stackHeight_m*1000;
            app.Controls.diameter.Value=cfg.comparison.radialDiameter_m*1000;
            app.Controls.calibration.Value=cfg.monteCarlo.numCalibrationH0Trials;
            app.Controls.h0.Value=cfg.monteCarlo.numEvaluationH0Trials;
            app.Controls.h1.Value=cfg.monteCarlo.numH1TrialsPerDirection;
            app.Controls.seed.Value=cfg.random.seed;
            app.Controls.output.Value=char(cfg.output.directory);
            app.Controls.figures.Value=cfg.output.writeFigures;
            app.Controls.scanAzimuth.Value=char(strjoin(compose("%.17g",unique(cfg.detectors.directionGrid.azimuths_deg,"stable"))," "));
            app.Controls.scanElevation.Value=char(strjoin(compose("%.17g",unique(cfg.detectors.directionGrid.elevations_deg,"stable"))," "));
            if ismember(string(cfg.studySize),["small","medium","ring-sweep"]), app.Controls.preset.Value=char(cfg.studySize); else, app.Controls.preset.Value="custom"; end
        end

        function cfg=getConfiguration(app)
            cfg=app.Configuration;
            cfg.studySize=string(app.Controls.preset.Value);
            cfg.comparison.configurations=reshape(string(app.Controls.layouts.Value),1,[]);
            cfg.array.sensorCounts=parseStudyNumericList(string(app.Controls.counts.Value));
            cfg.signal.frequencies_Hz=parseStudyNumericList(string(app.Controls.frequencies.Value));
            cfg.noise.inputSNR_dB=parseStudyNumericList(string(app.Controls.snrs.Value));
            cfg.source.azimuths_deg=parseStudyNumericList(string(app.Controls.azimuths.Value));
            cfg.source.elevations_deg=parseStudyNumericList(string(app.Controls.elevations.Value));
            cfg.comparison.numRings=parseStudyNumericList(string(app.Controls.rings.Value));
            cfg.comparison.stackHeight_m=app.Controls.height.Value/1000;
            cfg.comparison.radialDiameter_m=app.Controls.diameter.Value/1000;
            cfg.monteCarlo.numCalibrationH0Trials=app.Controls.calibration.Value;
            cfg.monteCarlo.numEvaluationH0Trials=app.Controls.h0.Value;
            cfg.monteCarlo.numH1TrialsPerDirection=app.Controls.h1.Value;
            cfg.random.seed=app.Controls.seed.Value;
            cfg.output.directory=string(app.Controls.output.Value);
            cfg.output.writeFigures=logical(app.Controls.figures.Value);
            oldGrid=cfg.detectors.directionGrid;
            az=parseStudyNumericList(string(app.Controls.scanAzimuth.Value));
            el=parseStudyNumericList(string(app.Controls.scanElevation.Value));
            % Preserve a loaded paired-grid order if its displayed axes were not edited.
            if ~isequal(az,unique(oldGrid.azimuths_deg,"stable")) || ~isequal(el,unique(oldGrid.elevations_deg,"stable"))
                cfg.detectors.directionGrid=createDirectionGrid(az,el);
            end
            validateArrayComparisonConfig(cfg);
        end

        function preview=previewStudy(app)
            cfg=app.getConfiguration();
            preview=previewArrayComparisonStudy(cfg);
            app.PreviewUI.Data=preview.blocks;
            app.Controls.tabs.SelectedTab=app.Controls.previewTab;
            app.PreviewText.Value={sprintf('%d blocks; %d source directions; %d scan directions.',preview.numBlocks,preview.numDirections,preview.numScanDirections),...
                sprintf('Independent observations: %d calibration H0 + %d evaluation H0 + %d H1 = %d.',preview.numCalibrationObservations,preview.numH0Observations,preview.numH1Observations,preview.numTotalObservations),...
                sprintf('%d direction-specific comparison rows; detector/channel rows are not independent trials.',preview.numDirectionRows),...
                'Counts mean total microphones. Stack ring counts vary within fixed diameter and overall height.',...
                'Both hemispheres are required. Planar above/below ambiguity remains. H0 is shared across direction summaries.'};
            app.setStatus("Validated. Review the workload preview, then Run or Resume.");
        end

        function saveConfiguration(app,path)
            saveArrayComparisonConfiguration(app.getConfiguration(),string(path));
        end

        function loadConfiguration(app,path)
            app.setConfiguration(loadArrayComparisonConfiguration(string(path)));
            app.previewStudy();
        end

        function results=runStudy(app,resume)
            arguments
                app
                resume (1,1) logical = false
            end
            if app.Running, error("memsArray:AppBusy","A study is already running."); end
            cfg=app.getConfiguration();
            app.previewStudy();
            root=string(fileparts(fileparts(mfilename("fullpath"))));
            directory=fullfile(root,cfg.output.directory);
            if startsWith(cfg.output.directory,["/","\"]) || ~isempty(regexp(char(cfg.output.directory),'^[A-Za-z]:[\\/]','once')), directory=cfg.output.directory; end
            if ~resume && (~isempty(dir(fullfile(directory,"checkpoints","block_*.mat"))) || isfile(fullfile(directory,"array_comparison.mat")))
                error("memsArray:AppOutputExists","Results already exist here. Use Resume or choose a new output folder.");
            end
            cfg.execution.resumeFromCheckpoints=resume;
            app.Running=true; app.CancelRequested=false;
            app.enableConfiguration(false);
            cleanup=onCleanup(@()app.finishRun());
            app.setStatus("Starting study...");
            callbacks=struct(ProgressFcn=@(event)app.showProgress(event),CancelFcn=@()app.CancelRequested);
            try
                results=runArrayComparisonStudy(cfg,callbacks);
                app.setResults(results);
                app.setStatus("Completed. Master table, pooled summaries, CSV and HTML dashboard saved.");
            catch exception
                app.setStatus(string(exception.message));
                rethrow(exception);
            end
            clear cleanup
        end

        function requestStop(app)
            if app.Running
                app.CancelRequested=true;
                app.setStatus("Stopping at the next observation boundary; completed checkpoints are retained.");
            end
        end

        function setResults(app,results)
            [master,pooled]=buildArrayComparisonTables(results);
            app.Results=results; app.MasterTable=master; app.PooledTable=pooled;
            for k=1:numel(app.FilterFields)
                field=app.FilterFields(k);
                values=unique(master.(field),"stable");
                if isnumeric(values), values=compose("%.17g",values);else,values=string(values);end
                items=["All";values];
                app.FilterControls(k).Items=cellstr(items); app.FilterControls(k).Value="All";
            end
            if ismember("beamformed-target-bin",string(app.FilterControls(4).Items))
                app.FilterControls(4).Value="beamformed-target-bin";
            end
            app.Controls.displayMode.Value="Benchtop";
            app.refreshTables();
            chartFields=["sensorCount","frequency_Hz","inputSNR_dB","detectorType"];
            for k=1:4
                values=unique(master.(chartFields(k)),"stable");
                if isnumeric(values), items=compose("%.17g",values);else,items=string(values);end
                app.ChartControls(k).Items=cellstr(items); app.ChartControls(k).Value=char(items(1));
            end
            if ismember("beamformed-target-bin",string(app.ChartControls(4).Items)), app.ChartControls(4).Value="beamformed-target-bin"; end
            dirs=unique(master(:,["trueAzimuth_deg","trueElevation_deg"]),"rows","stable");
            items="Pooled";
            for k=1:height(dirs), items(end+1)=sprintf('%.17g az / %.17g el',dirs.trueAzimuth_deg(k),dirs.trueElevation_deg(k)); end %#ok<AGROW> exact UI keys
            app.ChartDirection.Items=cellstr(items); app.ChartDirection.Value="Pooled";
            app.refreshChart();
            app.Controls.tabs.SelectedTab=app.Controls.masterTab;
        end

        function loadResults(app,path)
            if app.Running, error("memsArray:AppBusy","Cannot replace results during a study."); end
            saved=load(string(path),"results");
            if ~isfield(saved,"results"), error("memsArray:InvalidComparisonResults","MAT file must contain results."); end
            app.setResults(saved.results);
            app.setStatus("Loaded saved results. Study settings are unchanged; load their saved configuration separately to rerun.");
        end

        function [master,pooled]=getFilteredTables(app)
            filters=struct();
            for k=1:numel(app.FilterFields)
                value=string(app.FilterControls(k).Value);
                if value=="All", continue; end
                field=app.FilterFields(k);
                if field=="detectorType", filters.(field)=value; else, filters.(field)=str2double(value); end
            end
            master=filterArrayComparisonTable(app.MasterTable,filters);
            pooledFilters=filters;
            for field=["trueAzimuth_deg","trueElevation_deg"]
                if isfield(pooledFilters,field), pooledFilters=rmfield(pooledFilters,field); end
            end
            pooled=filterArrayComparisonTable(app.PooledTable,pooledFilters);
        end

        function exportCSV(app,path,scope)
            arguments
                app
                path (1,1) string
                scope (1,1) string {mustBeMember(scope,["master","pooled"])} = "master"
            end
            [master,pooled]=app.getFilteredTables();
            data=master; if scope=="pooled", data=pooled; end
            writetable(data,path);
        end

        function exportHTML(app,path)
            if isempty(app.MasterTable), error("memsArray:NoComparisonResults","Run or load a study first."); end
            writeArrayComparisonDashboard(app.Results,string(path));
        end
    end
    methods (Access=private)
        function buildConfigurationPanel(app,parent)
            panel=uipanel(parent,Title="Study settings");
            sidebar=uigridlayout(panel,[2,1],RowHeight={'1x',255},Padding=[4,4,4,4],RowSpacing=5);
            grid=uigridlayout(sidebar,[19,2],ColumnWidth={155,'1x'},Scrollable="on",Padding=[5,5,5,5],RowSpacing=5);
            grid.RowHeight=[repmat({28},1,2),{90},repmat({28},1,16)];
            app.addField(grid,1,"Preset","preset","dropdown",{'small','medium','ring-sweep','custom'});
            app.Controls.preset.ValueChangedFcn=@(~,~)app.changePreset();
            app.addField(grid,2,"Number/range syntax","hint","label","8 16 or 8:8:32");
            app.addField(grid,3,"Array layouts","layouts","listbox",{'circular','multiple-ring','stacked-aligned','stacked-staggered'});
            app.addField(grid,4,"Total microphone counts","counts","text","");
            app.addField(grid,5,"Radial diameter (mm)","diameter","numeric",42.926);
            app.addField(grid,6,"Stack ring counts","rings","text","2");
            app.addField(grid,7,"Stack height (mm)","height","numeric",30);
            app.addField(grid,8,"Frequencies (Hz)","frequencies","text","");
            app.addField(grid,9,"Input SNRs (dB)","snrs","text","");
            app.addField(grid,10,"Source azimuths (deg)","azimuths","text","");
            app.addField(grid,11,"Source elevations (deg)","elevations","text","");
            app.addField(grid,12,"Scan azimuths (deg)","scanAzimuth","text","");
            app.addField(grid,13,"Scan elevations (deg)","scanElevation","text","");
            app.addField(grid,14,"Calibration H0 trials","calibration","numeric",40);
            app.addField(grid,15,"Evaluation H0 trials","h0","numeric",40);
            app.addField(grid,16,"H1 trials / direction","h1","numeric",4);
            app.addField(grid,17,"Random seed","seed","numeric",91000);
            app.addField(grid,18,"Output folder","output","text","");
            app.addField(grid,19,"Write PDF figures","figures","checkbox",true);
            actions=uigridlayout(sidebar,[6,2],ColumnWidth={'1x','1x'},RowHeight={28,28,28,28,30,'1x'},Padding=[5,5,5,5],RowSpacing=5);
            browse=uibutton(actions,Text="Choose output folder",ButtonPushedFcn=@(~,~)app.guard(@()app.chooseOutput())); browse.Layout.Row=1; browse.Layout.Column=[1,2];
            preview=uibutton(actions,Text="Validate / preview",ButtonPushedFcn=@(~,~)app.guard(@()app.previewStudy())); preview.Layout.Row=2;preview.Layout.Column=[1,2];
            save=uibutton(actions,Text="Save settings",ButtonPushedFcn=@(~,~)app.guard(@()app.chooseSaveConfiguration()));save.Layout.Row=3;save.Layout.Column=1;
            load=uibutton(actions,Text="Load settings",ButtonPushedFcn=@(~,~)app.guard(@()app.chooseLoadConfiguration()));load.Layout.Row=3;load.Layout.Column=2;
            run=uibutton(actions,Text="Run new study",ButtonPushedFcn=@(~,~)app.guard(@()app.runStudy(false)));run.Layout.Row=4;run.Layout.Column=1;
            resume=uibutton(actions,Text="Resume",ButtonPushedFcn=@(~,~)app.guard(@()app.runStudy(true)));resume.Layout.Row=4;resume.Layout.Column=2;
            stop=uibutton(actions,Text="Stop",Enable="off",ButtonPushedFcn=@(~,~)app.requestStop());stop.Layout.Row=5;stop.Layout.Column=1;
            app.Controls.stop=stop;
            app.ConfigWidgets=[app.ConfigWidgets,{browse,preview,save,load,run,resume}];
            help=uilabel(actions,Text="Both hemispheres required.",WordWrap="on");help.Layout.Row=5;help.Layout.Column=2;
            app.StatusUI=uitextarea(actions,Editable="off",Value={'Ready'});app.StatusUI.Layout.Row=6;app.StatusUI.Layout.Column=[1,2];
        end

        function addField(app,grid,row,label,key,type,value)
            caption=uilabel(grid,Text=label);caption.Layout.Row=row;caption.Layout.Column=1;
            switch type
                case "dropdown", widget=uidropdown(grid,Items=value);
                case "listbox", widget=uilistbox(grid,Items=value,Multiselect="on");
                case "numeric", widget=uieditfield(grid,"numeric",Value=value);
                case "checkbox", widget=uicheckbox(grid,Text="",Value=value);
                case "label", widget=uilabel(grid,Text=value);
                otherwise, widget=uieditfield(grid,"text",Value=char(value));
            end
            widget.Layout.Row=row;widget.Layout.Column=2;app.Controls.(key)=widget;
            if type~="label",app.ConfigWidgets{end+1}=widget;end
        end

        function buildResultsPanel(app,parent)
            grid=uigridlayout(parent,[5,1],RowHeight={36,60,30,110,'1x'});
            actions=uigridlayout(grid,[1,4],ColumnWidth={'1x','1x','1x','1x'},Padding=[0,0,0,0]);
            uibutton(actions,Text="Load results MAT",ButtonPushedFcn=@(~,~)app.guard(@()app.chooseLoadResults()));
            uibutton(actions,Text="Export direction CSV",ButtonPushedFcn=@(~,~)app.guard(@()app.chooseCSV("master")));
            uibutton(actions,Text="Export pooled CSV",ButtonPushedFcn=@(~,~)app.guard(@()app.chooseCSV("pooled")));
            uibutton(actions,Text="Export / open HTML",ButtonPushedFcn=@(~,~)app.guard(@()app.chooseHTML()));
            filters=uigridlayout(grid,[2,7],RowHeight={22,28},Padding=[0,0,0,0],RowSpacing=5);
            labels=["Total microphones","Frequency (Hz)","Input SNR (dB)","Detector","Azimuth (deg)","Elevation (deg)","Rings"];
            app.FilterControls=gobjects(1,7);
            for k=1:7
                label=uilabel(filters,Text=labels(k));label.Layout.Row=1;label.Layout.Column=k;
                control=uidropdown(filters,Items={'All'},ValueChangedFcn=@(~,~)app.refreshTables());
                control.Layout.Row=2;control.Layout.Column=k;app.FilterControls(k)=control;
                app.Controls.("filter_"+app.FilterFields(k))=control;
            end
            modes=uigridlayout(grid,[1,2],ColumnWidth={110,'1x'},Padding=[0,0,0,0]);
            uilabel(modes,Text="Display mode");
            app.Controls.displayMode=uidropdown(modes,Items={'Benchtop','Detection','All columns'},ValueChangedFcn=@(~,~)app.refreshTables());
            app.Controls.studySummary=uitextarea(grid,Editable="off",Value={'Load or run a study to inspect results.'});
            tabs=uitabgroup(grid);
            app.Controls.tabs=tabs;
            direction=uitab(tabs,Title="Master direction table");
            pooled=uitab(tabs,Title="Pooled summaries");
            charts=uitab(tabs,Title="Comparison charts");
            preview=uitab(tabs,Title="Workload preview");
            app.Controls.masterTab=direction;app.Controls.previewTab=preview;
            dg=uigridlayout(direction,[2,1],RowHeight={48,'1x'});
            uilabel(dg,Text="Direction estimates are shared across detectors. Gain is for the selected processing method, relative to the same-bandwidth reference. H0 counts repeat; do not add them.",WordWrap="on");
            app.MasterUI=uitable(dg,ColumnSortable=true,ColumnEditable=false);
            app.Controls.masterTable=app.MasterUI;
            pg=uigridlayout(pooled,[2,1],RowHeight={48,'1x'});
            uilabel(pg,Text="Fixed source-direction mixture. Direction filters do not apply here. Do not combine these rows with the direction table.",WordWrap="on");
            app.PooledUI=uitable(pg,ColumnSortable=true,ColumnEditable=false);
            app.Controls.pooledTable=app.PooledUI;
            vg=uigridlayout(preview,[2,1],RowHeight={145,'1x'});
            app.PreviewText=uitextarea(vg,Editable="off");app.PreviewUI=uitable(vg,ColumnSortable=true);
            cg=uigridlayout(charts,[4,1],RowHeight={65,36,'1x',48});
            selectors=uigridlayout(cg,[2,5],RowHeight={22,28},Padding=[0,0,0,0],RowSpacing=5);
            labels=["Microphones","Frequency (Hz)","Input SNR (dB)","Detector","Source direction"];
            app.ChartControls=gobjects(1,4);
            for k=1:5
                label=uilabel(selectors,Text=labels(k));label.Layout.Row=1;label.Layout.Column=k;
                control=uidropdown(selectors,Items={'Not loaded'},ValueChangedFcn=@(~,~)app.refreshChart());
                control.Layout.Row=2;control.Layout.Column=k;
                if k<=4, app.ChartControls(k)=control;else,app.ChartDirection=control;end
            end
            app.ChartMetric=uidropdown(cg,Items={'Vertical error','Total angular error','Signals detected','False alarms','SNR improvement','Output SNR'},...
                ItemsData={'vertical','total','detection','false-alarm','gain','output-snr'},ValueChangedFcn=@(~,~)app.refreshChart());
            app.ChartAxes=uiaxes(cg);
            app.Controls.chartMetric=app.ChartMetric;
            app.Controls.chartDirection=app.ChartDirection;
            app.Controls.chartAxes=app.ChartAxes;
            uilabel(cg,Text="Charts compare one matched condition at a time. Median/p95 are trial distributions, not confidence bounds. The known-frequency detector and strongest-bin direction estimator are separate.",WordWrap="on");
        end

        function refreshTables(app)
            if isempty(app.MasterTable),return;end
            [master,pooled]=app.getFilteredTables();
            mode=string(app.Controls.displayMode.Value);
            tables={arrayComparisonDisplayTable(master,mode),arrayComparisonDisplayTable(pooled,mode)};
            views=[app.MasterUI,app.PooledUI];
            for idx=1:2
                ui=views(idx);display=tables{idx};ui.Data=table2cell(display);
                ui.ColumnName=cellstr(arrayComparisonColumnLabels(string(display.Properties.VariableNames)));
                formats=repmat({'long g'},1,width(display));
                for k=1:width(display)
                    value=display.(display.Properties.VariableNames{k});
                    if iscellstr(value) || isstring(value),formats{k}='char';elseif islogical(value),formats{k}='logical';end
                end
                ui.ColumnFormat=formats;
            end
            geometry=unique(master(:,["configurationId","sensorCount","ringCount","radialDiameter_m","axialHeight_m","aperture_m"]),"rows","stable");
            lines="Active filters: ";
            for k=1:numel(app.FilterFields),lines=lines+app.FilterFields(k)+"="+string(app.FilterControls(k).Value)+"; ";end
            lines=[lines;"Calibration H0="+app.Results.configuration.monteCarlo.numCalibrationH0Trials+...
                "; evaluation H0="+app.Results.configuration.monteCarlo.numEvaluationH0Trials+...
                "; H1 per direction="+app.Results.configuration.monteCarlo.numH1TrialsPerDirection+" (per block). H0 is shared."];
            if isempty(master),lines(end+1)="No rows match the direction filters; pooled rows ignore angle filters.";end
            for k=1:height(geometry)
                lines(end+1)=sprintf('%s N=%d K=%d: diameter %.6g mm; height %.6g mm; aperture %.6g mm.',...
                    geometry.configurationId(k),geometry.sensorCount(k),geometry.ringCount(k),1000*geometry.radialDiameter_m(k),1000*geometry.axialHeight_m(k),1000*geometry.aperture_m(k)); %#ok<AGROW> compact summary
            end
            lines(end+1)="N/A = unavailable/undefined. Pooled angles have no single value; detected-only errors are N/A when no eligible finite estimates exist. Zero is a numeric result.";
            app.Controls.studySummary.Value=cellstr(lines);
        end

        function refreshChart(app)
            if isempty(app.MasterTable),return;end
            fields=["sensorCount","frequency_Hz","inputSNR_dB","detectorType"]; filters=struct();
            for k=1:4
                value=string(app.ChartControls(k).Value);
                if k==4, filters.(fields(k))=value;else,filters.(fields(k))=str2double(value);end
            end
            if string(app.ChartDirection.Value)=="Pooled"
                rows=filterArrayComparisonTable(app.PooledTable,filters);
            else
                angles=sscanf(app.ChartDirection.Value,'%g az / %g el');
                filters.trueAzimuth_deg=angles(1);filters.trueElevation_deg=angles(2);
                rows=filterArrayComparisonTable(app.MasterTable,filters);
            end
            plotArrayComparisonSlice(app.ChartAxes,rows,string(app.ChartMetric.Value));
        end

        function changePreset(app)
            value=string(app.Controls.preset.Value);
            if value=="custom",return;end
            app.guard(@()app.setConfiguration(arrayComparisonAppConfig(value)));
            app.guard(@()app.previewStudy());
        end

        function showProgress(app,event)
            app.setStatus(sprintf('%s: block %d/%d; %.1f%% total. %s',event.phase,event.blockIndex,event.numBlocks,100*event.fractionComplete,event.message));
        end

        function setStatus(app,text)
            app.StatusText=string(text);
            if isvalid(app.Figure),app.StatusUI.Value=cellstr(app.StatusText);end
        end

        function enableConfiguration(app,enabled)
            state="off";if enabled,state="on";end
            for k=1:numel(app.ConfigWidgets),app.ConfigWidgets{k}.Enable=state;end
            if enabled,app.Controls.stop.Enable="off";else,app.Controls.stop.Enable="on";end
        end

        function finishRun(app)
            app.Running=false;
            if isvalid(app.Figure),app.enableConfiguration(true);end
            if app.CloseRequested,delete(app);end
        end

        function closeApp(app)
            if app.Running,app.CloseRequested=true;app.requestStop();else,delete(app);end
        end

        function guard(app,action)
            try
                action();
            catch exception
                if ~isvalid(app),return;end
                app.setStatus(string(exception.message));
                if isvalid(app.Figure) && app.Figure.Visible=="on" && string(exception.identifier)~="memsArray:StudyCancelled"
                    uialert(app.Figure,exception.message,"Study action could not complete");
                end
            end
        end

        function chooseOutput(app)
            folder=uigetdir(pwd,"Choose study output folder");if ~isequal(folder,0),app.Controls.output.Value=folder;end
        end
        function chooseSaveConfiguration(app)
            [name,folder]=uiputfile('*.json','Save study settings');if ~isequal(name,0),app.saveConfiguration(fullfile(folder,name));end
        end
        function chooseLoadConfiguration(app)
            [name,folder]=uigetfile('*.json','Load study settings');if ~isequal(name,0),app.loadConfiguration(fullfile(folder,name));end
        end
        function chooseLoadResults(app)
            [name,folder]=uigetfile('*.mat','Load comparison results');if ~isequal(name,0),app.loadResults(fullfile(folder,name));end
        end
        function chooseCSV(app,scope)
            if isempty(app.MasterTable),error("memsArray:NoComparisonResults","Run or load results first.");end
            [name,folder]=uiputfile('*.csv','Export filtered '+scope+' table');if ~isequal(name,0),app.exportCSV(string(fullfile(folder,name)),scope);end
        end
        function chooseHTML(app)
            [name,folder]=uiputfile('*.html','Export offline results viewer');
            if ~isequal(name,0),path=string(fullfile(folder,name));app.exportHTML(path);web(path,'-browser');end
        end
    end
end
