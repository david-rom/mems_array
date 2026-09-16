classdef TestCustomerBenchmark < matlab.unittest.TestCase
    %TESTCUSTOMERBENCHMARK Unit and analytical checks for iteration two.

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
        function splConversionUsesAmplitudeDecibels(testCase)
            referencePressure_Pa = 20e-6;
            testCase.verifyEqual(convertSPLToRmsPressure(0, referencePressure_Pa), ...
                referencePressure_Pa, "AbsTol", eps(referencePressure_Pa));
            testCase.verifyEqual(convertSPLToRmsPressure(20, referencePressure_Pa), ...
                10 * referencePressure_Pa, ...
                "AbsTol", 10 * eps(10 * referencePressure_Pa));
        end

        function circularArrayIsCenteredAndDiameterLimited(testCase)
            diameter_m = 0.042926;
            positions_m = generateUniformCircularArray(8, diameter_m);
            testCase.verifySize(positions_m, [8, 3]);
            testCase.verifyEqual(mean(positions_m, 1), zeros(1, 3), ...
                "AbsTol", 1e-14);
            testCase.verifyLessThanOrEqual( ...
                validateArrayDiameter(positions_m, diameter_m), diameter_m + 1e-12);
        end

        function multipleRingArrayIsDeterministicAndUnique(testCase)
            firstPositions_m = generateConcentricRingArray(16, 0.042926);
            secondPositions_m = generateConcentricRingArray(16, 0.042926);
            testCase.verifyEqual(firstPositions_m, secondPositions_m);
            testCase.verifySize(firstPositions_m, [16, 3]);
            testCase.verifyEqual(mean(firstPositions_m, 1), zeros(1, 3), ...
                "AbsTol", 1e-14);
            roundedPositions_m = round(firstPositions_m, 12);
            testCase.verifyEqual(size(unique(roundedPositions_m, "rows"), 1), 16);
        end

        function geometrySelectorSupportsAllRequiredShapes(testCase)
            for shape = ["linear", "circular", "multiple-ring"]
                positions_m = generateArrayGeometry(shape, 8, 0.042926);
                testCase.verifySize(positions_m, [8, 3]);
            end
        end

        function diameterViolationIsRejected(testCase)
            positions_m = [-0.03, 0, 0; 0.03, 0, 0];
            testCase.verifyError( ...
                @() validateArrayDiameter(positions_m, 0.042926), ...
                "memsArray:ArrayDiameterExceeded");
        end

        function sensorNoiseIsReproducibleAndHasRequestedLevel(testCase)
            cleanPressure_Pa = zeros(50000, 3);
            noiseLevel_dBSPL = 60;
            referencePressure_Pa = 20e-6;
            expectedRms_Pa = convertSPLToRmsPressure( ...
                noiseLevel_dBSPL, referencePressure_Pa);
            [firstNoisy_Pa, firstNoise_Pa] = addIndependentSensorNoise( ...
                cleanPressure_Pa, "spl", noiseLevel_dBSPL, ...
                referencePressure_Pa, 123);
            [secondNoisy_Pa, secondNoise_Pa] = addIndependentSensorNoise( ...
                cleanPressure_Pa, "spl", noiseLevel_dBSPL, ...
                referencePressure_Pa, 123);
            testCase.verifyEqual(firstNoisy_Pa, secondNoisy_Pa);
            testCase.verifyEqual(firstNoise_Pa, secondNoise_Pa);
            measuredRms_Pa = sqrt(mean(firstNoise_Pa.^2, "all"));
            testCase.verifyEqual(measuredRms_Pa, expectedRms_Pa, "RelTol", 0.02);
        end

        function circularAngularErrorWrapsAt360(testCase)
            testCase.verifyEqual(circularAngularError(2, 358), 4);
            testCase.verifyEqual(circularAngularError(350, 10), 20);
        end

        function knownAzimuthsAreRecoveredInNoiseFreeCase(testCase)
            sampleRate_Hz = 96e3;
            frequency_Hz = 8e3;
            speedOfSound_mps = 343;
            sensorPositions_m = generateUniformCircularArray(16, 0.042926);
            [time_s, sourcePressure_Pa] = generateNarrowbandSource( ...
                sampleRate_Hz, frequency_Hz, 20e-3, 1, 0);
            candidateAzimuths_deg = 0:1:359;
            for trueAzimuth_deg = [0, 45, 90, 355]
                sourcePosition_m = sourcePositionFromAngles( ...
                    1, trueAzimuth_deg, 0);
                receivedPressure_Pa = propagatePointSourceFreeField( ...
                    time_s, sourcePressure_Pa, sourcePosition_m, ...
                    sensorPositions_m, speedOfSound_mps);
                estimatedAzimuth_deg = estimateAzimuthDelayAndSum( ...
                    sensorPositions_m, receivedPressure_Pa, sampleRate_Hz, ...
                    speedOfSound_mps, candidateAzimuths_deg);
                testCase.verifyLessThanOrEqual(circularAngularError( ...
                    estimatedAzimuth_deg, trueAzimuth_deg), 2);
            end
        end

        function detectorRespondsToStrongSignal(testCase)
            noiseRms_Pa = 0.01;
            threshold_Pa2 = estimateNoiseEnergyThreshold( ...
                noiseRms_Pa, 2000, 4, 100, 0.05, 20);
            rng(21, "twister");
            observedPressure_Pa = 0.1 * ones(2000, 4) + ...
                noiseRms_Pa * randn(2000, 4);
            result = detectSignalEnergy(observedPressure_Pa, threshold_Pa2);
            testCase.verifyTrue(result.detected);
            testCase.verifyGreaterThan(result.statistic_Pa2, result.threshold_Pa2);
        end

        function invalidBenchmarkSampleRateIsRejected(testCase)
            cfg = customerBenchmarkConfig();
            cfg.sampling.sampleRate_Hz = 120e3;
            testCase.verifyError(@() validateCustomerBenchmarkConfig(cfg), ...
                "memsArray:BenchmarkNyquistViolation");
        end

        function defaultConfigurationIncludesRequiredValues(testCase)
            cfg = customerBenchmarkConfig();
            validateCustomerBenchmarkConfig(cfg);
            testCase.verifyEqual(cfg.array.maxDiameter_m, 0.042926, ...
                "AbsTol", 1e-12);
            testCase.verifyTrue(all(ismember( ...
                [4, 8, 16, 32, 64], cfg.array.sensorCounts)));
            testCase.verifyGreaterThan(cfg.sampling.sampleRate_Hz, 120e3);
        end

        function waterConfigurationUsesExplicitNominalConventions(testCase)
            cfg = customerBenchmarkConfig("water");
            testCase.verifyEqual(cfg.environment.mediumName, "water");
            testCase.verifyEqual(cfg.environment.speedOfSound_mps, 1480);
            testCase.verifyEqual(cfg.environment.referencePressure_Pa, 1e-6);
        end
    end
end
