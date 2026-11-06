classdef TestExpandedScreening < matlab.unittest.TestCase
    methods (TestClassSetup)
        function paths(testCase)
            root = fileparts(fileparts(mfilename("fullpath")));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root,"src")));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root,"config")));
        end
    end
    methods (Test)
        function prescribedMatrixAndBoundaries(testCase)
            main = expandedScreeningConfig("main"); stress = expandedScreeningConfig("stress");
            validateExpandedScreeningConfig(main); validateExpandedScreeningConfig(stress);
            testCase.verifyEqual(main.signal.frequencies_Hz,[100,1000,5000,10000,20000,40000,60000]);
            testCase.verifyEqual(main.noise.inputSNR_dB,[-25,-20,-15,-10,0,10]);
            testCase.verifyEqual(stress.noise.inputSNR_dB,[-35,-30]);
            testCase.verifyEqual(numel(main.comparison.configurations),5);
            testCase.verifyEqual(main.signal.observationDuration_s,.05);
            main.signal.frequencies_Hz = 101;
            testCase.verifyError(@()validateExpandedScreeningConfig(main),"memsArray:NonintegralScreeningTone");
            main = expandedScreeningConfig("main"); main.noise.inputSNR_dB = -30;
            testCase.verifyError(@()validateExpandedScreeningConfig(main),"memsArray:MixedScreeningGroups");
        end
        function exactScanMatchesExistingWaveformProcessing(testCase)
            positions = [0,0,0;.03,0,0;0,.03,0;0,0,.03];
            grid = createDirectionGrid(0:30:330,[-30,0,30]);
            stream = RandStream("mt19937ar","Seed",53422);
            pressure = randn(stream,2048,4);
            [expected,processing] = evaluateDirectionalDetectionStatistic("beamformed-target-bin",pressure,8192,1024,positions,343,grid);
            coefficients = extractFrequencyComponent(pressure,8192,"target",1024);
            steering = createPlaneWaveSteering(positions,1024,343,grid.directionVectors);
            [statistic,index] = scanKnownToneCoefficients(coefficients,steering);
            testCase.verifyEqual(statistic,expected,AbsTol=1e-14);
            testCase.verifyEqual(index,processing.selection.index);
            [az,el] = estimateDirectionDelayAndSum(positions,pressure,8192,343,grid,1024);
            testCase.verifyEqual([grid.azimuths_deg(index),grid.elevations_deg(index)],[az,el]);
            t = (0:2047).'/8192;
            for elevation = [-30,30]
                wave = cos(2*pi*1024*t+(2*pi*1024/343*positions*[cosd(elevation);0;sind(elevation)]).');
                c = extractFrequencyComponent(wave,8192,"target",1024);
                [~,index] = scanKnownToneCoefficients(c,steering);
                testCase.verifyEqual([grid.azimuths_deg(index),grid.elevations_deg(index)],[0,elevation]);
            end
        end
        function gaussianProjectionVarianceMatchesRealWaveforms(testCase)
            samples = 2048; trials = 3000;
            stream = RandStream("mt19937ar","Seed",61821);
            noise = randn(stream,samples,trials);
            coefficients = extractFrequencyComponent(noise,8192,"target",1024);
            expectedVariance = 2/samples;
            testCase.verifyEqual(var(real(coefficients),1),expectedVariance,RelTol=.1);
            testCase.verifyEqual(var(imag(coefficients),1),expectedVariance,RelTol=.1);
            testCase.verifyLessThan(abs(mean(real(coefficients).*imag(coefficients))),.1*expectedVariance);
        end
        function checkpointsGroupsGeometryAndPowerAreAuditable(testCase)
            folder = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            profiles = {expandedScreeningConfig("main"),expandedScreeningConfig("stress")};
            for k = 1:2
                cfg = profiles{k}; cfg.array.sensorCounts = [8,16]; cfg.signal.frequencies_Hz = 1000;
                cfg.source.azimuths_deg = 37; cfg.source.elevations_deg = [-30,30];
                cfg.detectors.directionGrid = createDirectionGrid(0:90:270,[-30,0,30]);
                cfg.monteCarlo.numCalibrationH0Trials = 8; cfg.monteCarlo.numEvaluationH0Trials = 8;
                cfg.monteCarlo.numH1TrialsPerDirection = 2; cfg.output.writeFigures = false;
                if k==1, cfg.noise.inputSNR_dB = [-25,0]; end
                profiles{k} = cfg;
            end
            state = rng;
            a = runExpandedScreeningStudy(string(folder.Folder),profiles);
            testCase.verifyEqual(rng,state);
            b = runExpandedScreeningStudy(string(folder.Folder),profiles);
            testCase.verifyEqual(a.main,b.main); testCase.verifyEqual(a.stress,b.stress);
            testCase.verifyEqual(height(a.main),20); testCase.verifyEqual(height(a.stress),20);
            testCase.verifyFalse(any(ismember(a.main.inputSNR_dB,[-30,-35])));
            testCase.verifyTrue(all(ismember(a.stress.inputSNR_dB,[-30,-35])));
            testCase.verifyLessThan(max(a.main.maxPowerReconciliationResidual_Pa2),1e-10);
            testCase.verifyLessThan(max(a.stress.maxPowerReconciliationResidual_Pa2),1e-10);
            seeds = [a.manifest.calibrationSeed;a.manifest.calibrationSeed+1;a.manifest.calibrationSeed+2];
            testCase.verifyEqual(numel(unique(seeds)),numel(seeds));
            g = readtable(fullfile(folder.Folder,"geometry_summary.csv"));
            testCase.verifyEqual(height(g),10);
            testCase.verifyEqual(g.ringCount(g.configurationId=="linear"),[0;0]);
            testCase.verifyEqual(g.radialDiameter_m,repmat(profiles{1}.comparison.radialDiameter_m,10,1),AbsTol=1e-12);
            testCase.verifyTrue(isfile(fullfile(folder.Folder,"noise_free_reference.csv")));
            testCase.verifyTrue(isfile(fullfile(folder.Folder,"main","adjacent_sensor_changes.csv")));
            selected = a.main(a.main.configurationId=="stacked-staggered",:);
            plotExpandedScreening(selected,string(fullfile(folder.Folder,"preview")));
            testCase.verifyTrue(isfile(fullfile(folder.Folder,"preview","within_stacked-staggered_1000Hz.pdf")));
            testCase.verifyTrue(isfile(fullfile(folder.Folder,"preview","across_1000Hz_-25dB.png")));
            profiles{1}.noise.inputSNR_dB = [-25,-15];
            testCase.verifyError(@()runExpandedScreeningStudy(string(folder.Folder),profiles),"memsArray:IncompatibleScreeningPlan");
        end
    end
end
