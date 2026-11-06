classdef TestSensorCountComparison < matlab.unittest.TestCase
    methods (TestClassSetup)
        function paths(testCase)
            root = fileparts(fileparts(mfilename("fullpath")));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root,"src")));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root,"config")));
        end
    end
    methods (Test)
        function presetsCoverEveryDesignAndCount(testCase)
            for size = ["smoke","full"]
                cfg = sensorCountComparisonConfig(size);
                p = previewArrayComparisonStudy(cfg);
                testCase.verifyEqual(numel(unique(p.blocks.configurationId)),4);
                testCase.verifyEqual(sort(unique(p.blocks.sensorCount)).',cfg.array.sensorCounts);
                testCase.verifyEqual(p.numBlocks,4*numel(cfg.array.sensorCounts)* ...
                    numel(cfg.signal.frequencies_Hz)*numel(cfg.noise.inputSNR_dB));
                testCase.verifyEqual(p.blocks.radialDiameter_m, ...
                    repmat(cfg.comparison.radialDiameter_m,p.numBlocks,1),AbsTol=1e-12);
                stacked = startsWith(p.blocks.configurationId,"stacked");
                testCase.verifyEqual(p.blocks.axialHeight_m(stacked), ...
                    repmat(cfg.comparison.stackHeight_m,sum(stacked),1),AbsTol=1e-12);
            end
        end
        function invalidStackIsRejected(testCase)
            cfg = sensorCountComparisonConfig();
            cfg.comparison.numRings = 8;
            testCase.verifyError(@()previewArrayComparisonStudy(cfg),"memsArray:InsufficientStackSensors");
        end
        function endToEndExportsAndMatchedDeltas(testCase)
            folder = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            cfg = sensorCountComparisonConfig();
            cfg.array.sensorCounts = [8,16]; cfg.comparison.numRings = [2,4];
            cfg.signal.frequencies_Hz = 1000; cfg.sampling.sampleRate_Hz = 8000;
            cfg.signal.observationDuration_s = .01; cfg.noise.inputSNR_dB = -10;
            cfg.source.azimuths_deg = 37; cfg.source.elevations_deg = [-30,30];
            cfg.detectors.directionGrid = createDirectionGrid(0:90:270,[-30,0,30]);
            cfg.monteCarlo.numCalibrationH0Trials = 8;
            cfg.monteCarlo.numEvaluationH0Trials = 8;
            cfg.monteCarlo.numH1TrialsPerDirection = 2;
            cfg.output.directory = string(folder.Folder); cfg.output.writeFigures = false;
            results = runSensorCountComparison(cfg);
            [summary,marginal] = buildSensorCountHandoff(results);
            testCase.verifyEqual(height(summary),12*3);
            testCase.verifyEqual(height(marginal),6*3);
            testCase.verifyEqual(marginal.previousSensorCount,repmat(8,height(marginal),1));
            testCase.verifyEqual(marginal.sensorCount,repmat(16,height(marginal),1));
            testCase.verifyTrue(all(summary.minimumSpacing_m>0));
            testCase.verifyTrue(all(summary.localizationMissingRate>=0 & summary.localizationMissingRate<=1));
            for k = 1:height(marginal)
                r = marginal(k,:);
                group = summary(summary.configurationId==r.configurationId & summary.ringCount==r.ringCount & ...
                    summary.detectorType==r.detectorType,:);
                group = sortrows(group,"sensorCount");
                testCase.verifyEqual(r.detectionChange_pp,100*diff(group.detectionProbability),AbsTol=1e-12);
            end
            other = results.summary; other.frequency_Hz(:) = 2000;
            doubled = results; doubled.summary = [results.summary;other];
            [~,deltas] = buildSensorCountHandoff(doubled);
            testCase.verifyEqual(height(deltas),2*height(marginal));
            out = fullfile(folder.Folder,"hardware_handoff");
            exported = readtable(fullfile(out,"design_sensor_summary.csv"));
            testCase.verifyEqual(height(exported),height(summary));
            coordinates = readtable(fullfile(out,"stacked-staggered_N16_K4_coordinates.csv"));
            g = createComparisonGeometry(cfg,"stacked-staggered",16,4);
            testCase.verifyEqual(coordinates{:,{'x_m','y_m','z_m'}},g.sensorPositions_m,AbsTol=1e-14);
            rings = readtable(fullfile(out,"stacked-staggered_N16_K4_rings.csv"));
            testCase.verifyEqual(rings.sensorCount,[4;4;4;4]);
            testCase.verifyTrue(isfile(fullfile(out,"configuration_and_provenance.mat")));
            notes = fileread(fullfile(out,"READ_ME.md"));
            testCase.verifyTrue(contains(notes,"unpaired"));
            selected = summary(summary.configurationId=="stacked-staggered" & summary.ringCount==2 & ...
                summary.detectorType=="beamformed-target-bin",:);
            plotSensorCountComparison(selected,string(out));
            testCase.verifyTrue(isfile(fullfile(out,"within_stacked-staggered_K2_1000Hz_beamformed-target-bin.pdf")));
            testCase.verifyTrue(isfile(fullfile(out,"within_stacked-staggered_K2_1000Hz_beamformed-target-bin.png")));
            testCase.verifyTrue(isfile(fullfile(out,"across_1000Hz_-10dB_beamformed-target-bin.pdf")));
            testCase.verifyTrue(isfile(fullfile(out,"across_1000Hz_-10dB_beamformed-target-bin.png")));
            selected = [selected;selected(1,:)];
            testCase.verifyError(@()plotSensorCountComparison(selected,string(out)),"memsArray:AmbiguousSensorCountSeries");
        end
    end
end
