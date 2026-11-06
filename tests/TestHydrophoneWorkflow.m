classdef TestHydrophoneWorkflow < matlab.unittest.TestCase
    methods (TestClassSetup)
        function paths(testCase)
            root = fileparts(fileparts(mfilename("fullpath")));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root,"src")));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root,"config")));
        end
    end
    methods (Test)
        function acquisitionOrientationAndMetadata(testCase)
            folder = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            file = string(fullfile(folder.Folder,"recording.mat"));
            hydrophone_1_pa = single(reshape(1:256,2,128));
            hydrophone_2_pa = -hydrophone_1_pa;
            save(file,"hydrophone_1_pa","hydrophone_2_pa","-v7.3");
            h5writeatt(file,"/","raw_sample_rate_hz",8000);
            h5writeatt(file,"/","pressure_unit","Pa");
            h5writeatt(file,"/","gain_setting","old");
            observation = readHydrophoneAcquisition(file,2);
            testCase.verifySize(observation.pressure,[128,2]);
            testCase.verifyEqual(observation.pressure(:,1),double(hydrophone_1_pa(2,:)).');
            testCase.verifyEqual(observation.sampleRate_Hz,8000);
            testCase.verifyEqual(observation.pressureUnit,"Pa");
            testCase.verifyFalse(observation.metadata.calibrationVerified);
            testCase.verifyFalse(observation.metadata.sensorPositionsKnown);
            testCase.verifyError(@()readHydrophoneAcquisition(file,3),"memsArray:InvalidAcquisitionIndex");
            report = inspectHydrophoneRecording(file,string(fullfile(folder.Folder,"assessment")),64);
            testCase.verifyEqual(height(report.levels),4);
            testCase.verifyEqual(report.levels.rmsStoredUnits(2),sqrt(mean(double(hydrophone_1_pa(2,:)).^2)),AbsTol=1e-12);
            testCase.verifyEqual(strlength(report.sourceSHA256),64);
            testCase.verifyEqual(report.segmentCounts,[4;4]);
        end
        function missingRateIsNotInferredFromAcquisitionTimes(testCase)
            folder = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            file = string(fullfile(folder.Folder,"unknown.mat"));
            hydrophone_1_pa = zeros(2,128,'single');
            timestamp_unix_s = [100,101];
            save(file,"hydrophone_1_pa","timestamp_unix_s","-v7.3");
            metadata = hydrophoneRecordingMetadata(file);
            testCase.verifyTrue(isnan(metadata.sampleRate_Hz));
            testCase.verifyEqual(metadata.pressureUnit,"unknown");
        end
        function spectrumNormalizationAndExclusions(testCase)
            t = (0:1023)/8192;
            records = [cos(2*pi*1024*t);cos(2*pi*1024*t)];
            [f,p,count] = calculateRecordingSpectrum(records,8192,1024);
            [~,peak] = max(p);
            testCase.verifyEqual(f(peak),1024);
            testCase.verifyEqual(sum(p)*(f(2)-f(1)),.5,AbsTol=1e-12);
            testCase.verifyEqual(count,2);
            records(2,1) = NaN;
            [~,other,count] = calculateRecordingSpectrum(records,8192,1024);
            testCase.verifyEqual(other,p,AbsTol=1e-14);
            testCase.verifyEqual(count,1);
        end
        function knownToneRejectsStrongerInterferingBin(testCase)
            positions = [0,0,0;.03,0,0;0,.03,0;0,0,.03];
            grid = createDirectionGrid([0,90,180,270],[-30,0,30]);
            t = (0:1023).'/8192;
            direction = [cosd(30);0;sind(30)];
            otherDirection = [0;1;0];
            target = cos(2*pi*1024*t+(2*pi*1024/343*positions*direction).');
            interferer = 3*cos(2*pi*2048*t+(2*pi*2048/343*positions*otherDirection).');
            for elevation = [-30,30]
                wave = cos(2*pi*1024*t+(2*pi*1024/343*positions*[cosd(elevation);0;sind(elevation)]).');
                [az,el] = estimateDirectionDelayAndSum(positions,wave,8192,343,grid,1024);
                testCase.verifyEqual([az,el],[0,elevation]);
            end
            [az,el,~,frequency] = estimateDirectionDelayAndSum(positions,target+interferer,8192,343,grid,1024);
            testCase.verifyEqual([az,el,frequency],[0,30,1024]);
            [~,~,~,blindFrequency] = estimateDirectionDelayAndSum(positions,target+interferer,8192,343,grid);
            testCase.verifyEqual(blindFrequency,2048);
        end
        function pairedModesPreserveDetectorEvidence(testCase)
            folder = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            cfg = arrayComparisonConfig(); cfg.comparison.configurations = "stacked-staggered";
            cfg.array.sensorCounts = 8; cfg.signal.frequencies_Hz = 1000;
            cfg.sampling.sampleRate_Hz = 8000; cfg.signal.observationDuration_s = .01;
            cfg.noise.inputSNR_dB = -10; cfg.source.azimuths_deg = 37;
            cfg.detectors.directionGrid = createDirectionGrid(0:90:270,[-30,0,30]);
            cfg.monteCarlo.numCalibrationH0Trials = 8;
            cfg.monteCarlo.numEvaluationH0Trials = 8;
            cfg.monteCarlo.numH1TrialsPerDirection = 2;
            cfg.output.directory = string(folder.Folder); cfg.output.writeFigures = false;
            report = runLocalizationFrequencyCheck(cfg);
            testCase.verifyTrue(report.pairingVerified);
            testCase.verifyEqual(report.pairedTrials.targetFrequency_Hz,repmat(1000,4,1));
            testCase.verifyEqual(height(report.summary),6);
            cfg.localization.frequencySelection = "unknown";
            testCase.verifyError(@()validateArrayComparisonConfig(cfg),"memsArray:InvalidLocalizationFrequencySelection");
        end
    end
end
