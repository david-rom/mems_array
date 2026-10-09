classdef TestArrayComparisonApp < matlab.unittest.TestCase
    % Configuration fidelity, UI execution and reporting integrity, small only.
    methods (TestClassSetup)
        function paths(testCase)
            root=fileparts(fileparts(mfilename("fullpath")));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root,"src")));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root,"config")));
        end
    end
    methods (Test)
        function safeNumericLists(testCase)
            testCase.verifyEqual(parseStudyNumericList("[8, 16 24:8:40]"),[8,16,24,32,40]);
            testCase.verifyEqual(parseStudyNumericList("-30:5:-15"),[-30,-25,-20,-15]);
            testCase.verifyEqual(parseStudyNumericList("1e3 .5 -2"),[1000,.5,-2]);
            testCase.verifyError(@()parseStudyNumericList("system('bad')"),"memsArray:InvalidNumericList");
            testCase.verifyError(@()parseStudyNumericList("1i"),"memsArray:InvalidNumericList");
            testCase.verifyError(@()parseStudyNumericList("1:0:4"),"memsArray:InvalidNumericRange");
            testCase.verifyError(@()parseStudyNumericList("1:20000"),"memsArray:InvalidNumericRange");
        end
        function configRoundTripAndPreview(testCase)
            folder=testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            cfg=arrayComparisonAppConfig("medium");
            cfg.source.range_m=1.234567890123456;
            path=string(fullfile(folder.Folder,"settings.json"));
            saveArrayComparisonConfiguration(cfg,path);
            restored=loadArrayComparisonConfiguration(path);
            testCase.verifyEqual(restored,cfg);
            preview=previewArrayComparisonStudy(restored);
            testCase.verifyEqual(preview.numBlocks,48);
            testCase.verifyEqual(preview.numTotalObservations,48*(200+200+4*20));
            testCase.verifyFalse(isfolder(fullfile(folder.Folder,"checkpoints")));
        end
        function appSettingsAndInvalidControls(testCase)
            app=ArrayComparisonApp(Visible="off");cleanup=onCleanup(@()delete(app));
            cfg=arrayComparisonAppConfig("small");app.setConfiguration(cfg);
            testCase.verifyEqual(app.getConfiguration(),cfg);
            app.Controls.counts.Value="8 16";
            preview=app.previewStudy();testCase.verifyEqual(preview.numBlocks,32);
            testCase.verifyEqual(app.Controls.tabs.SelectedTab,app.Controls.previewTab);
            app.Controls.elevations.Value="30";
            testCase.verifyError(@()app.previewStudy(),"memsArray:ComparisonHemisphereCoverage");
            clear cleanup
        end
        function appRunResumeExportsAndMasterIntegrity(testCase)
            folder=testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            cfg=testCase.smallConfiguration(string(folder.Folder));
            app=ArrayComparisonApp(Visible="off");cleanup=onCleanup(@()delete(app));
            app.setConfiguration(cfg);a=app.runStudy(false);
            testCase.verifyFalse(app.Running);
            testCase.verifyEqual(app.Controls.tabs.SelectedTab,app.Controls.masterTab);
            [master,pooled]=buildArrayComparisonTables(a);
            testCase.verifyEqual(height(master),4*2*3);
            testCase.verifyEqual(height(pooled),4*3);
            testCase.verifyEqual(app.MasterTable,master);
            keys=["configurationId","sensorCount","frequency_Hz","inputSNR_dB","trueAzimuth_deg","trueElevation_deg","detectorType"];
            original=sortrows(a.summary(a.summary.scope=="noise-trials-at-fixed-direction",:),keys);
            copied=master(:,original.Properties.VariableNames);
            copied.Properties.Description=original.Properties.Description;
            testCase.verifyEqual(copied,original);
            testCase.verifyError(@()app.runStudy(false),"memsArray:AppOutputExists");
            b=app.runStudy(true);testCase.verifyTrue(all(b.execution.reusedCheckpoint));
            fields=setdiff(string(a.trials.Properties.VariableNames),"detectorRuntime_s","stable");
            testCase.verifyEqual(a.trials(:,fields),b.trials(:,fields));
            filters=struct(detectorType="beamformed-target-bin",trueElevation_deg=-30);
            selected=filterArrayComparisonTable(master,filters);
            testCase.verifyEqual(height(selected),4);
            testCase.verifyEqual(selected.allVerticalErrorMedian_deg,master.allVerticalErrorMedian_deg(master.detectorType=="beamformed-target-bin" & master.trueElevation_deg==-30));
            app.Controls.filter_detectorType.Value="beamformed-target-bin";
            app.Controls.filter_trueElevation_deg.Value="-30";
            control=app.Controls.filter_detectorType;control.ValueChangedFcn(control,[]);
            [shown,shownPooled]=app.getFilteredTables();
            testCase.verifyEqual(shown,selected);
            testCase.verifyEqual(height(shownPooled),4);
            testCase.verifyEqual(app.Controls.masterTable.Data,table2cell(arrayComparisonDisplayTable(selected,"Benchtop")));
            testCase.verifyEqual(string(app.Controls.displayMode.Value),"Benchtop");
            testCase.verifyEqual(string(app.Controls.filter_detectorType.Value),"beamformed-target-bin");
            for mode=["Detection","All columns","Benchtop"]
                app.Controls.displayMode.Value=char(mode);
                control=app.Controls.displayMode;control.ValueChangedFcn(control,[]);
                testCase.verifyEqual(app.Controls.masterTable.Data,table2cell(arrayComparisonDisplayTable(selected,mode)));
            end
            testCase.verifyTrue(all(app.Controls.masterTable.ColumnSortable));
            app.Controls.chartMetric.Value="detection";
            control=app.Controls.chartMetric;control.ValueChangedFcn(control,[]);
            app.exportCSV(string(fullfile(folder.Folder,"app-export.csv")));
            app.exportHTML(string(fullfile(folder.Folder,"app-dashboard.html")));
            text=fileread(fullfile(folder.Folder,"app-dashboard.html"));
            testCase.verifyFalse(contains(text,"__STUDY_PAYLOAD__"));
            testCase.verifyFalse(contains(text,'src="http'));
            payload=regexp(text,'<script id="study-data" type="application/json">(.*?)</script>','tokens','once');
            decoded=jsondecode(payload{1});
            testCase.verifyEqual(numel(decoded.master),height(master));
            testCase.verifyEqual(decoded.master(1).allVerticalErrorMedian_deg,master.allVerticalErrorMedian_deg(1));
            testCase.verifyTrue(isfile(fullfile(folder.Folder,"master_comparison.csv")));
            app.loadResults(fullfile(folder.Folder,"array_comparison.mat"));
            testCase.verifyEqual(app.MasterTable,master);
            % Synthetic decimal keys exercise exact GUI filters without rerunning science.
            decimal=a;
            decimal.summary.frequency_Hz(:)=1000.1234567890123;
            decimal.summary.inputSNR_dB(:)=-10.1234567890123;
            decimal.summary.trueAzimuth_deg(decimal.summary.scope=="noise-trials-at-fixed-direction")=37.1234567890123;
            app.setResults(decimal);
            app.Controls.filter_frequency_Hz.Value=char(compose("%.17g",1000.1234567890123));
            app.Controls.filter_trueAzimuth_deg.Value=char(compose("%.17g",37.1234567890123));
            [shown,~]=app.getFilteredTables();testCase.verifyEqual(height(shown),8);
            testCase.verifyEqual(shown.frequency_Hz,repmat(1000.1234567890123,8,1));
            app.Controls.chartDirection.Value=char(compose("%.17g az / %.17g el",37.1234567890123,-30));
            control=app.Controls.chartDirection;control.ValueChangedFcn(control,[]);
            bars=findobj(app.Controls.chartAxes,"Type","Bar");
            testCase.verifyEqual(numel(bars),1);
            testCase.verifyEqual(numel(bars.XData),4);
            clear cleanup
        end
        function zeroMissingAndTinyDisplay(testCase)
            rows=table(["circular";"stacked-aligned";"stacked-staggered"],repmat(8,3,1),repmat(1000,3,1),...
                repmat(-20,3,1),repmat("beamformed-target-bin",3,1),repmat("noise-trials-at-fixed-direction",3,1),...
                repmat(37,3,1),repmat(30,3,1),[0;NaN;1e-12],[0;NaN;1e-12],...
                VariableNames=["configurationId","sensorCount","frequency_Hz","inputSNR_dB","detectorType","scope",...
                "trueAzimuth_deg","trueElevation_deg","allVerticalErrorMedian_deg","allVerticalErrorP95_deg"]);
            displayed=arrayComparisonDisplayTable(rows,"Benchtop");
            testCase.verifyEqual(displayed.allVerticalErrorMedian_deg,{0;'N/A';1e-12});
            testCase.verifyTrue(isnan(rows.allVerticalErrorMedian_deg(2)));
            fig=uifigure(Visible="off");cleanup=onCleanup(@()delete(fig));ax=uiaxes(fig);
            plotArrayComparisonSlice(ax,rows,"vertical");
            labels=string({findobj(ax,"Type","Text").String});
            testCase.verifyTrue(any(contains(labels,"Median 0")));
            testCase.verifyTrue(any(contains(labels,"p95 0")));
            testCase.verifyTrue(any(contains(labels,"N/A")));
            testCase.verifyTrue(any(contains(labels,"1e-12")));
            plotArrayComparisonSlice(ax,rows([],:),"vertical");
            testCase.verifyEqual(string(ax.Title.String),"No rows match the selected conditions");
            rows.allVerticalErrorMedian_deg(:)=NaN;rows.allVerticalErrorP95_deg(:)=NaN;
            plotArrayComparisonSlice(ax,rows,"vertical");
            testCase.verifyTrue(contains(string(ax.Title.String),"metric is unavailable"));
            clear cleanup
        end
        function progressCancellationAndResume(testCase)
            folder=testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            cfg=testCase.smallConfiguration(string(folder.Folder));
            eventCount=0;stop=false;
            callbacks=struct(ProgressFcn=@progress,CancelFcn=@cancel);
            testCase.verifyError(@()runArrayComparisonStudy(cfg,callbacks),"memsArray:StudyCancelled");
            testCase.verifyGreaterThan(eventCount,1);
            testCase.verifyTrue(isfile(fullfile(folder.Folder,"checkpoints","block_00001.mat")));
            testCase.verifyFalse(isfile(fullfile(folder.Folder,"checkpoints","block_00002.mat")));
            cfg.execution.resumeFromCheckpoints=true;
            resumed=runArrayComparisonStudy(cfg);
            testCase.verifyEqual(resumed.execution.reusedCheckpoint,[true;false;false;false]);
            function progress(event)
                eventCount=eventCount+1;
                if event.blockIndex==2,stop=true;end
            end
            function flag=cancel()
                flag=stop;
            end
        end
        function duplicateSummaryIsRejected(testCase)
            results.configuration=arrayComparisonAppConfig();
            results.summary=table([1;1],["circular";"circular"],[8;8],[1000;1000],[-10;-10],...
                ["beamformed-target-bin";"beamformed-target-bin"],repmat("noise-trials-at-fixed-direction",2,1),...
                [37;37],[-30;-30],VariableNames=["blockIndex","configurationId","sensorCount","frequency_Hz",...
                "inputSNR_dB","detectorType","scope","trueAzimuth_deg","trueElevation_deg"]);
            testCase.verifyError(@()buildArrayComparisonTables(results),"memsArray:DuplicateMasterRows");
        end
        function appStopProcessesPendingCallbacks(testCase)
            folder=testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            app=ArrayComparisonApp(Visible="off");cleanup=onCleanup(@()delete(app));
            cfg=testCase.smallConfiguration(string(folder.Folder));
            cfg.monteCarlo.numCalibrationH0Trials=200;
            app.setConfiguration(cfg);
            stopTimer=timer(StartDelay=.1,ExecutionMode="singleShot",TimerFcn=@(~,~)app.requestStop());
            timerCleanup=onCleanup(@()delete(stopTimer));
            start(stopTimer);
            testCase.verifyError(@()app.runStudy(false),"memsArray:StudyCancelled");
            testCase.verifyFalse(app.Running);
            testCase.verifyEqual(string(app.Controls.stop.Enable),"off");
            clear timerCleanup cleanup
        end
    end
    methods (Static,Access=private)
        function cfg=smallConfiguration(folder)
            cfg=arrayComparisonAppConfig("small");
            cfg.output.directory=folder;cfg.output.writeFigures=false;
            cfg.sampling.sampleRate_Hz=8000;cfg.signal.frequencies_Hz=1000;
            cfg.signal.observationDuration_s=.01;cfg.noise.inputSNR_dB=-10;
            cfg.source.azimuths_deg=37;cfg.source.elevations_deg=[-30,30];
            cfg.detectors.directionGrid=createDirectionGrid(0:90:270,[-30,0,30]);
            cfg.monteCarlo.numCalibrationH0Trials=8;cfg.monteCarlo.numEvaluationH0Trials=8;
            cfg.monteCarlo.numH1TrialsPerDirection=2;
        end
    end
end
