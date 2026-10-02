classdef TestDesignStudy < matlab.unittest.TestCase
    %TESTDESIGNSTUDY Focused tests for the bounded comparison study.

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
        function farrowDelayMatchesAnalyticalSinusoid(testCase)
            sampleRate_Hz = 192e3;
            frequency_Hz = 60e3;
            speedOfSound_mps = 343;
            delaySamples = 17.35;
            distance_m = delaySamples * speedOfSound_mps / sampleRate_Hz;
            time_s = (0:1999).' / sampleRate_Hz;
            source_Pa = sin(2 * pi * frequency_Hz * time_s);
            received_Pa = propagatePointSourceFreeField(time_s, source_Pa, ...
                [distance_m, 0, 0], [0, 0, 0], speedOfSound_mps, "farrow");
            expected_Pa = sin(2 * pi * frequency_Hz * ...
                (time_s - delaySamples / sampleRate_Hz)) / distance_m;
            comparisonRows = 100:numel(time_s);
            errorValues = received_Pa(comparisonRows) - ...
                expected_Pa(comparisonRows);
            relativeRmsError = sqrt(mean(errorValues.^2)) / ...
                sqrt(mean(expected_Pa(comparisonRows).^2));
            % The 12-tap Farrow realization stays well below the much larger
            % high-frequency phase error of linear interpolation.
            testCase.verifyLessThan(relativeRmsError, 0.04);
        end

        function scanMetricsMatchSyntheticResponse(testCase)
            angles_deg = 0:359;
            response = zeros(size(angles_deg));
            response(181) = 1;
            response([180, 182]) = 0.6;
            response(61) = 0.25;
            metrics = calculateAzimuthScanMetrics(response, angles_deg, 5);
            testCase.verifyEqual(metrics.normalizedPeak, 1);
            testCase.verifyEqual(metrics.secondHighestDistinctPeak, 0.25);
            testCase.verifyEqual(metrics.peakToSidelobeRatio_dB, ...
                10 * log10(4), "AbsTol", 1e-12);
            testCase.verifyEqual(metrics.beamwidth3dB_deg, 3);
        end

        function studyGeometryUsesConsistentDiameter(testCase)
            cfg = designStudyConfig();
            for shape = cfg.array.shapes
                for count = cfg.array.sensorCounts
                    positions_m = generateArrayGeometry(shape, count, ...
                        cfg.array.maxDiameter_m);
                    testCase.verifyLessThanOrEqual( ...
                        validateArrayDiameter(positions_m, ...
                        cfg.array.maxDiameter_m), ...
                        cfg.array.maxDiameter_m + 1e-12);
                end
            end
        end

        function smallStudyIsCompleteAndRepeatable(testCase)
            cfg = smallStudyConfig();
            first = runDesignStudy(cfg);
            second = runDesignStudy(cfg);
            expectedTrials = 3 * 5 * 1 * 1 * 2 * 1;
            testCase.verifyEqual(height(first.trials), expectedTrials);
            requiredVariables = ["arrayShape", "sensorCount", ...
                "frequency_Hz", "inputSNR_dB", "trueAzimuth_deg", ...
                "estimatedAzimuth_deg", "circularAngularError_deg", ...
                "detected", "detectionStatistic_Pa2", ...
                "detectionThreshold_Pa2", "normalizedBeamformerPeak", ...
                "secondHighestDistinctPeak", "peakToSidelobeRatio_dB", ...
                "beamwidth3dB_deg", "spatialAliasingFlag", ...
                "insufficientApertureFlag", "runtime_s", "randomSeed"];
            testCase.verifyTrue(all(ismember(requiredVariables, ...
                string(first.trials.Properties.VariableNames))));
            requiredSummaryVariables = ["detectionProbabilityLower95", ...
                "detectionProbabilityUpper95", "p25AngularError_deg", ...
                "p75AngularError_deg", "p95AngularError_deg"];
            testCase.verifyTrue(all(ismember(requiredSummaryVariables, ...
                string(first.summary.Properties.VariableNames))));
            testCase.verifyEqual(removevars(first.trials, "runtime_s"), ...
                removevars(second.trials, "runtime_s"));
            testCase.verifyEqual(removevars(first.summary, ...
                ["totalRuntime_s", "runtimePerTrial_s"]), ...
                removevars(second.summary, ...
                ["totalRuntime_s", "runtimePerTrial_s"]));
            testCase.verifyEqual(removevars(first.marginalReturns, ...
                "runtimeCostIncrease_s"), removevars(second.marginalReturns, ...
                "runtimeCostIncrease_s"));
        end

        function checkpointsRequireCurrentAlgorithmVersion(testCase)
            cfg = smallStudyConfig();
            cfg.execution.resumeFromCheckpoints = true;
            first = runDesignStudy(cfg);
            second = runDesignStudy(cfg);
            testCase.verifyEqual(first.metadata.numLoadedCheckpoints, 0);
            testCase.verifyEqual(second.metadata.numLoadedCheckpoints, 15);
            testCase.verifyEqual(first.trials, second.trials);
            checkpointPath = fullfile(cfg.output.directory, "checkpoints", ...
                "checkpoint_circular_4_shared_processing_v1.mat");
            checkpointAlgorithmVersion = "obsolete-verification";
            save(checkpointPath, "checkpointAlgorithmVersion", "-append");
            legacyMarker = 42;
            legacyPath = fullfile(cfg.output.directory, "checkpoints", "checkpoint_circular_4.mat");
            save(legacyPath, "legacyMarker");
            third = runDesignStudy(cfg);
            testCase.verifyEqual(third.metadata.numLoadedCheckpoints, 14);
            testCase.verifyEqual(removevars(first.trials, "runtime_s"), ...
                removevars(third.trials, "runtime_s"));
            legacy = load(legacyPath, "legacyMarker");
            testCase.verifyEqual(legacy.legacyMarker, 42);
        end

        function differentSeedChangesStochasticResults(testCase)
            firstCfg = smallStudyConfig();
            secondCfg = firstCfg;
            secondCfg.random.seed = firstCfg.random.seed + 1;
            first = runDesignStudy(firstCfg);
            second = runDesignStudy(secondCfg);
            testCase.verifyNotEqual(first.trials.detectionStatistic_Pa2, ...
                second.trials.detectionStatistic_Pa2);
        end
    end
end

function cfg = smallStudyConfig()
cfg = designStudyConfig();
cfg.signal.frequencies_Hz = 10e3;
cfg.noise.inputSNR_dB = 0;
cfg.source.azimuths_deg = [0, 180];
cfg.monteCarlo.noiseRealizationsPerAzimuth = 1;
cfg.execution.resumeFromCheckpoints = false;
cfg.output.directory = tempname;
end
