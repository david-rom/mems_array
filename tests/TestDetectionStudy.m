classdef TestDetectionStudy < matlab.unittest.TestCase
    %TESTDETECTIONSTUDY Statistical and reproducibility checks.

    methods (TestClassSetup)
        function addProjectPaths(testCase)
            projectRoot = fileparts(fileparts(mfilename("fullpath")));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture( ...
                fullfile(projectRoot, "config")));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture( ...
                fullfile(projectRoot, "src")));
        end
    end

    methods (Test)
        function h0AndH1UseIndependentNoise(testCase)
            cleanPressure_Pa = ones(40, 3);
            [h0Pressure_Pa, h0Noise_Pa] = generateDetectionObservation( ...
                cleanPressure_Pa, 0.1, "H0", 10);
            [h1Pressure_Pa, h1Noise_Pa] = generateDetectionObservation( ...
                cleanPressure_Pa, 0.1, "H1", 20);
            testCase.verifyEqual(h0Pressure_Pa, h0Noise_Pa);
            testCase.verifyEqual(h1Pressure_Pa - cleanPressure_Pa, h1Noise_Pa, ...
                "AbsTol", 10 * eps);
            testCase.verifyNotEqual(h0Noise_Pa, h1Noise_Pa);
        end

        function observationGenerationPreservesGlobalRandomState(testCase)
            rng(912, "twister");
            stateBefore = rng;
            generateDetectionObservation(zeros(20, 2), 1, "H0", 33);
            testCase.verifyEqual(rng, stateBefore);
        end

        function thresholdIncreasesWhenFalseAlarmTargetDecreases(testCase)
            statistics_Pa2 = (1:100).';
            thresholds_Pa2 = calculateDetectionThresholds( ...
                statistics_Pa2, [0.2, 0.05]);
            testCase.verifyLessThan(thresholds_Pa2(1), thresholds_Pa2(2));
        end

        function targetBinStatisticsPreserveRmsPowerUnits(testCase)
            sampleRate_Hz = 1000;
            frequency_Hz = 100;
            time_s = (0:99).' / sampleRate_Hz;
            signal_Pa = sqrt(2) * sin(2 * pi * frequency_Hz * time_s);
            pressure_Pa = repmat(signal_Pa, 1, 2);
            sensorPositions_m = zeros(2, 3);
            targetBinPower_Pa2 = evaluateDetectionStatistic( ...
                "target-bin-energy", pressure_Pa, sampleRate_Hz, ...
                frequency_Hz, sensorPositions_m, 343, 0:90:270);
            beamformedPower_Pa2 = evaluateDetectionStatistic( ...
                "beamformed-target-bin", pressure_Pa, sampleRate_Hz, ...
                frequency_Hz, sensorPositions_m, 343, 0:90:270);
            testCase.verifyEqual(targetBinPower_Pa2, 1, "AbsTol", 1e-12);
            testCase.verifyEqual(beamformedPower_Pa2, 1, "AbsTol", 1e-12);
        end

        function independentNoiseEvaluationMatchesOperatingPoint(testCase)
            numCalibration = 1500;
            numEvaluation = 1500;
            calibration = localNoiseEnergyStatistics(numCalibration, 1000);
            threshold = calculateDetectionThresholds(calibration, 0.1);
            evaluation = localNoiseEnergyStatistics(numEvaluation, 100000);
            observedFalseAlarmProbability = mean(evaluation > threshold);
            % A +/-0.05 bound is more than six binomial standard errors at
            % p=0.1 and N=1500, avoiding a flaky stochastic regression test.
            testCase.verifyLessThan( ...
                abs(observedFalseAlarmProbability - 0.1), 0.05);
        end

        function detectionProbabilityIncreasesWithSignalStrength(testCase)
            numTrials = 300;
            calibration = localNoiseEnergyStatistics(1000, 200000);
            threshold = calculateDetectionThresholds(calibration, 0.05);
            lowDetected = false(numTrials, 1);
            highDetected = false(numTrials, 1);
            for trialIdx = 1:numTrials
                noise_Pa = generateDetectionObservation( ...
                    zeros(64, 2), 1, "H0", 300000 + trialIdx);
                lowDetected(trialIdx) = energyDetectionStatistic( ...
                    noise_Pa + 0.05) > threshold;
                highDetected(trialIdx) = energyDetectionStatistic( ...
                    noise_Pa + 1) > threshold;
            end
            testCase.verifyGreaterThan(mean(highDetected), mean(lowDetected));
        end

        function zeroFalseAlarmsStillHasPositiveUpperBound(testCase)
            metrics = calculateDetectionOperatingMetrics( ...
                zeros(20, 1), 2 * ones(10, 1), 1, ...
                zeros(10, 1), 15, 0.95);
            testCase.verifyEqual(metrics.falseAlarmProbability, 0);
            testCase.verifyGreaterThan(metrics.falseAlarmUpper, 0);
            testCase.verifyGreaterThanOrEqual(metrics.falseAlarmLower, 0);
            testCase.verifyLessThanOrEqual(metrics.falseAlarmUpper, 1);
        end

        function allOperatingConfidenceBoundsRemainProbabilities(testCase)
            metrics = calculateDetectionOperatingMetrics( ...
                [0; 0; 2; 0], [2; 0; 2; 2], 1, [5; 5; 20; 10], 15);
            bounds = [metrics.falseAlarmLower, metrics.falseAlarmUpper, ...
                metrics.detectionLower, metrics.detectionUpper, ...
                metrics.jointSuccessLower, metrics.jointSuccessUpper];
            testCase.verifyGreaterThanOrEqual(bounds, zeros(size(bounds)));
            testCase.verifyLessThanOrEqual(bounds, ones(size(bounds)));
        end

        function noDetectionsProducesUndefinedConditionalLocalization(testCase)
            metrics = calculateDetectionOperatingMetrics( ...
                zeros(5, 1), zeros(4, 1), 1, [1; 2; 3; 4], 15);
            testCase.verifyTrue(isnan( ...
                metrics.medianDetectedLocalizationError_deg));
            testCase.verifyTrue(isnan( ...
                metrics.fractionDetectedWithinTolerance));
            testCase.verifyEqual( ...
                metrics.jointDetectionLocalizationProbability, 0);
        end

        function jointSuccessRequiresDetectionAndLocalization(testCase)
            metrics = calculateDetectionOperatingMetrics(zeros(10, 1), ...
                [2; 2; 0; 2], 1, [5; 20; 5; NaN], 15);
            testCase.verifyEqual(metrics.detectionCount, 3);
            testCase.verifyEqual(metrics.jointSuccessCount, 1);
            testCase.verifyEqual( ...
                metrics.jointDetectionLocalizationProbability, 0.25);
            testCase.verifyEqual(metrics.fractionDetectedWithinTolerance, 0.5);
        end

        function invalidConfigurationValuesAreRejected(testCase)
            cfg = detectionStudyConfig();
            cfg.sampling.sampleRate_Hz = 20e3;
            testCase.verifyError(@() validateDetectionStudyConfig(cfg), ...
                "memsArray:DetectionStudyNyquistViolation");

            cfg = detectionStudyConfig();
            cfg.analysis.falseAlarmProbability = 0;
            testCase.verifyError(@() validateDetectionStudyConfig(cfg), ...
                "memsArray:InvalidDetectionProbability");

            cfg = detectionStudyConfig();
            cfg.monteCarlo.numEvaluationH0Trials = 0;
            testCase.verifyError(@() validateDetectionStudyConfig(cfg), ...
                "memsArray:InvalidDetectionTrialCount");

            cfg = detectionStudyConfig();
            cfg.noise.inputSNR_dB = [0, NaN];
            testCase.verifyError(@() validateDetectionStudyConfig(cfg), ...
                "memsArray:InvalidDetectionSnrGrid");

            cfg = detectionStudyConfig();
            cfg.signal.frequencies_Hz = [1000, -1];
            testCase.verifyError(@() validateDetectionStudyConfig(cfg), ...
                "memsArray:InvalidDetectionFrequencies");
        end

        function smallStudyIsCompleteAndRepeatable(testCase)
            cfg = localSmallStudyConfig();
            first = runDetectionStudy(cfg);
            second = runDetectionStudy(cfg);
            requiredSummaryVariables = ["falseAlarmProbability", ...
                "falseAlarmLowerBound", "falseAlarmUpperBound", ...
                "detectionProbability", "detectionLowerBound", ...
                "detectionUpperBound", "medianDetectedLocalizationError_deg", ...
                "p95DetectedLocalizationError_deg", ...
                "fractionDetectedWithinTolerance", ...
                "jointDetectionLocalizationProbability", ...
                "likelySpatialAliasing", "insufficientAperture"];
            testCase.verifyTrue(all(ismember(requiredSummaryVariables, ...
                string(first.summary.Properties.VariableNames))));
            testCase.verifyEqual(first.calibrationTrials, ...
                second.calibrationTrials);
            testCase.verifyEqual(first.trials, second.trials);
            testCase.verifyEqual(removevars(first.summary, ...
                ["detectorRuntime_s", "conditionRuntime_s"]), ...
                removevars(second.summary, ...
                ["detectorRuntime_s", "conditionRuntime_s"]));
            testCase.verifyEqual(first.roc, second.roc);
        end

        function differentSeedChangesStudyStatistics(testCase)
            firstCfg = localSmallStudyConfig();
            secondCfg = firstCfg;
            secondCfg.random.seed = firstCfg.random.seed + 1;
            first = runDetectionStudy(firstCfg);
            second = runDetectionStudy(secondCfg);
            testCase.verifyNotEqual(first.trials.statistic_Pa2, ...
                second.trials.statistic_Pa2);
        end
    end
end

function statistics_Pa2 = localNoiseEnergyStatistics(numTrials, seedOffset)
statistics_Pa2 = zeros(numTrials, 1);
for trialIdx = 1:numTrials
    noise_Pa = generateDetectionObservation( ...
        zeros(64, 2), 1, "H0", seedOffset + trialIdx);
    statistics_Pa2(trialIdx) = energyDetectionStatistic(noise_Pa);
end
end

function cfg = localSmallStudyConfig()
cfg = detectionStudyConfig("smoke");
cfg.array.shapes = "circular";
cfg.array.sensorCounts = 4;
cfg.signal.frequencies_Hz = 10e3;
cfg.noise.inputSNR_dB = [-30, -15];
cfg.detectors.types = ["multichannel-energy", "target-bin-energy"];
cfg.monteCarlo.numCalibrationH0Trials = 20;
cfg.monteCarlo.numEvaluationH0Trials = 20;
cfg.monteCarlo.numH1TrialsPerCondition = 8;
cfg.detectors.candidateAzimuths_deg = 0:10:350;
end
