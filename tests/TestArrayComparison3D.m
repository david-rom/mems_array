classdef TestArrayComparison3D < matlab.unittest.TestCase
    % Analytical physics and small deterministic checkpoint integration tests.
    methods (TestClassSetup)
        function paths(testCase)
            root=fileparts(fileparts(mfilename("fullpath")));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root,"src")));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root,"config")));
        end
    end
    methods (Test)
        function gridPolesAndConventions(testCase)
            g=createDirectionGrid([0,90,360],[-90,0,90]);
            testCase.verifySize(g.directionVectors,[3,4]);
            testCase.verifyEqual(sum(g.directionVectors.^2,1),ones(1,4),AbsTol=1e-14);
            testCase.verifyEqual(g.zeniths_deg,90-g.elevations_deg);
            testCase.verifyError(@()createDirectionGrid(0,91),"memsArray:InvalidElevationGrid");
            g.elevations_deg=0;
            testCase.verifyError(@()validateDirectionGrid(g),"memsArray:InvalidDirectionGrid");
        end
        function sphericalErrorsAndPoles(testCase)
            e=calculateDirectionErrors(359,30,1,30);
            testCase.verifyEqual(e.azimuthError_deg,2);
            testCase.verifyEqual(e.verticalError_deg,0);
            testCase.verifyLessThan(e.totalAngularError_deg,2);
            e=calculateDirectionErrors(10,90,200,90);
            testCase.verifyEqual(e.totalAngularError_deg,0,AbsTol=1e-12);
            testCase.verifyTrue(isnan(e.azimuthError_deg));
            e=calculateDirectionErrors(0,-30,0,30);
            testCase.verifyEqual(e.totalAngularError_deg,60,AbsTol=1e-12);
            testCase.verifyEqual(e.mirrorEquivalentError_deg,0,AbsTol=1e-12);
            e=calculateDirectionErrors(0,0,180,0);
            testCase.verifyEqual(e.totalAngularError_deg,180,AbsTol=1e-12);
        end
        function planeWaveRecoveredInBothHemispheres(testCase)
            positions=[0,0,0;.03,0,0;0,.03,0;0,0,.03];
            g=createDirectionGrid([0,90,180,270],[-30,0,30]);
            t=(0:1023).'/8192; frequency=1024;
            for elevation=[-30,30]
                direction=[cosd(elevation);0;sind(elevation)];
                phase=(2*pi*frequency/343)*positions*direction;
                pressure=cos(2*pi*frequency*t+phase.');
                [az,el,response,f]=estimateDirectionDelayAndSum(positions,pressure,8192,343,g);
                testCase.verifyEqual([az,el,f],[0,elevation,frequency]);
                testCase.verifyEqual(max(response),1,AbsTol=1e-12);
            end
        end
        function horizontalModeMatchesLegacy(testCase)
            positions=generateUniformCircularArray(8,.04);
            t=(0:1023).'/8192;
            pressure=cos(2*pi*1024*t+(2*pi*1024/343)*positions(:,1).');
            g=createDirectionGrid(0:15:345,0);
            [oldAz,oldResponse]=estimateAzimuthDelayAndSum(positions,pressure,8192,343,g.azimuths_deg);
            [az,el,response]=estimateDirectionDelayAndSum(positions,pressure,8192,343,g);
            testCase.verifyEqual([az,el],[oldAz,0]);
            testCase.verifyEqual(response,oldResponse);
            old=evaluateDetectionStatistic("beamformed-target-bin",pressure,8192,1024,positions,343,g.azimuths_deg);
            new=evaluateDirectionalDetectionStatistic("beamformed-target-bin",pressure,8192,1024,positions,343,g);
            testCase.verifyEqual(new,old);
        end
        function planarSignAmbiguityIsExact(testCase)
            positions=generateUniformCircularArray(8,.04);
            g=createDirectionGrid([0,90],[-30,30]);
            weights=createPlaneWaveSteering(positions,1000,343,g.directionVectors);
            testCase.verifyEqual(weights(:,1:2),weights(:,3:4));
        end
        function allGeometriesHaveMatchedRadialEnvelope(testCase)
            cfg=arrayComparisonConfig();
            for id=cfg.comparison.configurations
                g=createComparisonGeometry(cfg,id,8);
                testCase.verifyEqual(g.metrics.radialDiameter_m,cfg.comparison.radialDiameter_m,AbsTol=1e-12);
                testCase.verifyEqual(size(g.sensorPositions_m),[8,3]);
                testCase.verifyEqual(g.planarElevationSignAmbiguous,~startsWith(id,"stacked"));
            end
        end
        function resumeSeedsReportsAndInvalidation(testCase)
            fixture=testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            cfg=arrayComparisonConfig();
            cfg.output.directory=string(fixture.Folder); cfg.output.writeFigures=false;
            cfg.signal.frequencies_Hz=1000; cfg.sampling.sampleRate_Hz=8000;
            cfg.signal.observationDuration_s=.01;
            cfg.noise.inputSNR_dB=-10; cfg.source.azimuths_deg=37;
            cfg.detectors.directionGrid=createDirectionGrid(0:90:270,[-30,0,30]);
            cfg.monteCarlo.numCalibrationH0Trials=8;
            cfg.monteCarlo.numEvaluationH0Trials=8;
            cfg.monteCarlo.numH1TrialsPerDirection=2;
            a=runArrayComparisonStudy(cfg);
            b=runArrayComparisonStudy(cfg);
            testCase.verifyTrue(all(b.execution.reusedCheckpoint));
            fields=setdiff(string(a.trials.Properties.VariableNames),"detectorRuntime_s","stable");
            testCase.verifyEqual(b.trials(:,fields),a.trials(:,fields));
            testCase.verifyEqual(b.summary,a.summary);
            testCase.verifyEqual(height(a.summary),4*3*3);
            testCase.verifyEqual(height(a.calibrationTrials),4*3*8);
            testCase.verifyTrue(isfile(fullfile(fixture.Folder,"report.md")));
            for k=1:numel(a.blocks)
                block=a.blocks{k};
                h0=unique(block.trials.randomSeed(block.trials.hypothesis=="H0"));
                h1=unique(block.trials.randomSeed(block.trials.hypothesis=="H1"));
                cal=unique(block.calibrationTrials.randomSeed);
                testCase.verifyEmpty(intersect(cal,h0));
                testCase.verifyEmpty(intersect(cal,h1));
                testCase.verifyEmpty(intersect(h0,h1));
                testCase.verifyLessThan(max(abs(block.powerTrials.reconciliationResidual_Pa2)),1e-10);
                testCase.verifyEqual(block.summary.numH0,repmat(8,height(block.summary),1));
            end
            % Resume one missing block and reproduce its scientific fields.
            delete(fullfile(fixture.Folder,"checkpoints","block_00002.mat"));
            c=runArrayComparisonStudy(cfg);
            testCase.verifyEqual(c.execution.reusedCheckpoint,[true;false;true;true]);
            testCase.verifyEqual(c.trials(:,fields),a.trials(:,fields));
            allSeeds=[];
            for k=1:numel(a.blocks)
                block=a.blocks{k};
                allSeeds=[allSeeds;unique(block.calibrationTrials.randomSeed);unique(block.trials.randomSeed)]; %#ok<AGROW>
            end
            testCase.verifyEqual(numel(unique(allSeeds)),numel(allSeeds));
            path=fullfile(fixture.Folder,"checkpoints","block_00001.mat");
            saved=load(path); key=saved.key; block=saved.block;
            key.sourceSnapshot{1,2}="changed source";
            save(path,"key","block");
            testCase.verifyError(@()runArrayComparisonStudy(cfg),"memsArray:IncompatibleComparisonCheckpoint");
            key=saved.key; block=rmfield(saved.block,"summary");
            save(path,"key","block");
            testCase.verifyError(@()runArrayComparisonStudy(cfg),"memsArray:IncompatibleComparisonCheckpoint");
            block=saved.block; save(path,"key","block");
            cfg.comparison.stackHeight_m=.02;
            testCase.verifyError(@()runArrayComparisonStudy(cfg),"memsArray:IncompatibleComparisonCheckpoint");
        end
        function matrixRequiresBothHemispheres(testCase)
            cfg=arrayComparisonConfig(); cfg.source.elevations_deg=30;
            testCase.verifyError(@()validateArrayComparisonConfig(cfg),"memsArray:ComparisonHemisphereCoverage");
        end
        function badInputsAndFullConfiguration(testCase)
            cfg=arrayComparisonConfig("full");
            directions=validateArrayComparisonConfig(cfg);
            testCase.verifyEqual(numel(directions.azimuths_deg),20);
            g=createDirectionGrid(0,[-30,30]);
            testCase.verifyError(@()estimateDirectionDelayAndSum(zeros(4,3),zeros(16,3),8000,343,g),"memsArray:SensorChannelMismatch");
            testCase.verifyError(@()estimateDirectionDelayAndSum(zeros(4,3),zeros(16,4),8000,343,g),"memsArray:NoSpectralEnergy");
            testCase.verifyError(@()evaluateDirectionalDetectionStatistic("beamformed-target-bin",zeros(16,4),8000,4000,zeros(4,3),343,g),"memsArray:FrequencyAtOrAboveNyquist");
            g.directionVectors(:)=0;
            testCase.verifyError(@()validateDirectionGrid(g),"memsArray:InvalidDirectionGrid");
            cfg.random.seed=double(intmax("uint32"));
            testCase.verifyError(@()runArrayComparisonStudy(cfg),"memsArray:ComparisonSeedRangeExceeded");
        end
    end
end
