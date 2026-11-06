classdef TestArrayRingSweep < matlab.unittest.TestCase
    % Fixed-envelope geometry, independent cases, resume and legacy readback.
    methods (TestClassSetup)
        function paths(testCase)
            root=fileparts(fileparts(mfilename("fullpath")));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root,"src")));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root,"config")));
        end
    end
    methods (Test)
        function manifestAndEnvelope(testCase)
            cfg=arrayComparisonAppConfig("ring-sweep");
            cfg.array.sensorCounts=[16,32];cfg.signal.frequencies_Hz=1000;cfg.noise.inputSNR_dB=-10;
            preview=previewArrayComparisonStudy(cfg);
            testCase.verifyEqual(preview.numBlocks,16);
            testCase.verifyEqual(height(unique(preview.blocks(:,["configurationId","sensorCount","ringCount"]),"rows")),16);
            stacked=startsWith(preview.blocks.configurationId,"stacked");
            testCase.verifyEqual(preview.blocks.axialHeight_m(stacked),repmat(cfg.comparison.stackHeight_m,sum(stacked),1),AbsTol=1e-12);
            testCase.verifyEqual(preview.blocks.radialDiameter_m,repmat(cfg.comparison.radialDiameter_m,16,1),AbsTol=1e-12);
            for k=1:height(preview.blocks)
                row=preview.blocks(k,:);
                g=createComparisonGeometry(cfg,row.configurationId,row.sensorCount,row.ringCount);
                testCase.verifySize(g.sensorPositions_m,[row.sensorCount,3]);
                if startsWith(row.configurationId,"stacked")
                    testCase.verifyEqual(height(g.layout.rings),row.ringCount);
                    testCase.verifyEqual(sum(g.layout.rings.sensorCount),row.sensorCount);
                    testCase.verifyEqual(g.layout.axialSeparation_m,cfg.comparison.stackHeight_m/(row.ringCount-1),AbsTol=1e-12);
                end
            end
        end
        function validationAndUnevenAllocation(testCase)
            cfg=arrayComparisonAppConfig("ring-sweep");cfg.comparison.numRings=[2,2];
            testCase.verifyError(@()validateArrayComparisonConfig(cfg),"memsArray:DuplicateComparisonConditions");
            cfg.comparison.numRings=[2,8];cfg.array.sensorCounts=8;
            testCase.verifyError(@()validateArrayComparisonConfig(cfg),"memsArray:InsufficientStackSensors");
            cfg.comparison.numRings=[2,4];cfg.array.sensorCounts=10;
            validateArrayComparisonConfig(cfg);
            g=createComparisonGeometry(cfg,"stacked-staggered",10,4);
            testCase.verifyEqual(g.layout.rings.sensorCount,[3;3;2;2]);
            testCase.verifyError(@()createComparisonGeometry(cfg,"stacked-aligned",10),"memsArray:RingCountRequired");
        end
        function ringListSettingsRoundTrip(testCase)
            folder=testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            cfg=arrayComparisonAppConfig("ring-sweep");
            file=string(fullfile(folder.Folder,"settings.json"));
            saveArrayComparisonConfiguration(cfg,file);
            testCase.verifyEqual(loadArrayComparisonConfiguration(file),cfg);
            app=ArrayComparisonApp(Visible="off");cleanup=onCleanup(@()delete(app));
            app.setConfiguration(cfg);testCase.verifyEqual(app.getConfiguration(),cfg);
            app.Controls.rings.Value="2:2:4";restored=app.getConfiguration();
            testCase.verifyEqual(restored.comparison.numRings,[2,4]);
            clear cleanup
        end
        function ringCasesRemainSeparateAndResume(testCase)
            folder=testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            cfg=arrayComparisonConfig();cfg.comparison.configurations="stacked-staggered";
            cfg.comparison.numRings=[2,4];cfg.array.sensorCounts=[8,12];
            cfg.output.directory=string(folder.Folder);cfg.output.writeFigures=false;
            cfg.signal.frequencies_Hz=1000;cfg.sampling.sampleRate_Hz=8000;
            cfg.signal.observationDuration_s=.01;cfg.noise.inputSNR_dB=-10;
            cfg.source.azimuths_deg=37;cfg.source.elevations_deg=[-30,30];
            cfg.detectors.directionGrid=createDirectionGrid(0:90:270,[-30,0,30]);
            cfg.monteCarlo.numCalibrationH0Trials=8;cfg.monteCarlo.numEvaluationH0Trials=8;cfg.monteCarlo.numH1TrialsPerDirection=2;
            a=runArrayComparisonStudy(cfg);b=runArrayComparisonStudy(cfg);
            testCase.verifyTrue(all(b.execution.reusedCheckpoint));
            testCase.verifyEqual(a.execution.ringCount,[2;4;2;4]);
            testCase.verifyEqual(a.summary,b.summary);
            [master,pooled]=buildArrayComparisonTables(a);
            testCase.verifyEqual(height(master),4*2*3);testCase.verifyEqual(height(pooled),4*3);
            chosen=filterArrayComparisonTable(pooled,struct(sensorCount=8,detectorType="beamformed-target-bin"));
            testCase.verifyEqual(sort(chosen.ringCount),[2;4]);
            testCase.verifyEqual(height(filterArrayComparisonTable(master,struct(ringCount=4))),12);
            fig=figure(Visible="off");cleanup=onCleanup(@()close(fig));ax=axes(fig);
            plotArrayComparisonSlice(ax,chosen,"total");
            testCase.verifyTrue(all(contains(string(ax.XTickLabel),["K=2";"K=4"])));
            clear cleanup
            ids=[];
            for k=1:numel(a.blocks)
                block=a.blocks{k};
                ids=[ids;unique(block.trials.randomSeed);unique(block.calibrationTrials.randomSeed)]; %#ok<AGROW>
                testCase.verifyEqual(block.geometry.ringCount,block.identity.ringCount);
            end
            testCase.verifyEqual(numel(unique(ids)),numel(ids));
            legacy=a;legacy.configuration.comparison.numRings=2;
            legacy.summary=legacy.summary(legacy.summary.ringCount==2,:);
            legacy.summary.ringCount=[];
            [oldMaster,~]=buildArrayComparisonTables(legacy);
            testCase.verifyEqual(unique(oldMaster.ringCount),2);
            plotArrayRingSweep(a);
            testCase.verifyTrue(isfile(fullfile(folder.Folder,"ring_sweep_stacked-staggered_1000Hz_-10dB.pdf")));
            exported=readtable(fullfile(folder.Folder,"master_comparison.csv"));
            testCase.verifyEqual(sort(unique(exported.ringCount)),[2;4]);
            html=fileread(fullfile(folder.Folder,"dashboard.html"));
            testCase.verifyTrue(contains(html,"'ringCount','Rings'"));
        end
    end
end
