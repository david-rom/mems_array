classdef TestSharedProcessing < matlab.unittest.TestCase
    % Analytical checks of shared arithmetic, independent of design performance.
    methods (TestClassSetup)
        function paths(testCase)
            root = fileparts(fileparts(mfilename("fullpath")));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root, "src")));
        end
    end
    methods (Test)
        function targetProjectionRecoversAmplitudeAndRemovesDC(testCase)
            time_s = (0:1023).' / 1024;
            pressure = 2*cos(2*pi*32*time_s) + 7;
            [coefficient, frequency, details] = extractFrequencyComponent(pressure, 1024, "target", 32);
            testCase.verifyEqual(coefficient, 2, AbsTol=1e-12);
            testCase.verifyEqual(abs(coefficient)^2/2, 2, AbsTol=1e-12);
            testCase.verifyEqual(frequency, 32);
            testCase.verifyEqual(details.window, "rectangular");
        end
        function dominantFFTScaleAndBinArePreserved(testCase)
            time_s = (0:1023).' / 1024;
            pressure = 2*cos(2*pi*32*time_s);
            [coefficient, frequency, details] = extractFrequencyComponent(pressure, 1024, "dominant");
            testCase.verifyEqual(coefficient, 1024, AbsTol=1e-10);
            testCase.verifyEqual(frequency, 32);
            testCase.verifyEqual(details.binIndex, 33);
        end
        function physicalSteeringAlignsKnownPhase(testCase)
            positions = [0,0,0; 0.01,0,0; 0.02,0,0];
            steering = createPlaneWaveSteering(positions, 1000, 343, [1;0;0]);
            coefficients = exp(1i*(2*pi*1000/343)*positions(:,1));
            combined = applySteeringWeights(coefficients, steering, "mean");
            testCase.verifyEqual(combined, 1, AbsTol=1e-14);
        end
        function reusedWeightsPreserveComponentLinearity(testCase)
            signal = [1+2i; 3-1i; 2+0.5i];
            noise = [0.2-0.3i; -0.1+0.4i; 0.7-0.2i];
            positions = [0,0,0; 0.01,0,0; 0,0.02,0];
            directions = [1,0,-1; 0,1,0; 0,0,0];
            steering = createPlaneWaveSteering(positions, 1000, 343, directions);
            response = abs(applySteeringWeights(signal+noise, steering, "mean")).^2;
            selection = selectSteeringWeights(response, steering, "mean");
            outputSignal = applySteeringWeights(signal, selection.weights, selection.normalization);
            outputNoise = applySteeringWeights(noise, selection.weights, selection.normalization);
            outputMixture = applySteeringWeights(signal+noise, selection.weights, selection.normalization);
            testCase.verifyEqual(outputMixture, outputSignal+outputNoise, AbsTol=1e-14);
            testCase.verifyEqual(abs(outputMixture)^2, selection.peakResponse, AbsTol=1e-14);
        end
        function tiesUseFirstDirection(testCase)
            selected = selectSteeringWeights([1,1], [1,1; 1,-1], "sum");
            testCase.verifyEqual(selected.index, 1);
            testCase.verifyEqual(selected.weights, [1;1]);
        end
        function detectorExposesTheWeightsItActuallyUsed(testCase)
            time_s = (0:255).' / 256;
            pressure = [cos(2*pi*16*time_s), cos(2*pi*16*time_s+0.3)];
            positions = [0,0,0; 0.01,0,0];
            [statistic, processing] = evaluateDetectionStatistic("beamformed-target-bin", ...
                pressure, 256, 16, positions, 343, 0:30:330);
            coefficients = extractFrequencyComponent(pressure, 256, "target", 16);
            output = applySteeringWeights(coefficients, processing.selection.weights, processing.selection.normalization);
            testCase.verifyEqual(abs(output)^2/2, statistic, AbsTol=1e-14);
        end
        function componentContainerDoesNotDrawNoise(testCase)
            state = rng;
            clean = [1,2; 3,4];
            noise = [0.1,0.2; 0.3,0.4];
            observation = createPressureObservation(clean, noise, 1000, zeros(2,3), struct(randomSeed=42));
            testCase.verifyEqual(observation.pressure_Pa, clean+noise);
            testCase.verifyEqual(observation.cleanPressure_Pa, clean);
            testCase.verifyEqual(observation.noisePressure_Pa, noise);
            testCase.verifyEqual(rng, state);
        end
        function invalidDimensionsAndDirectionsAreRejected(testCase)
            testCase.verifyError(@() applySteeringWeights([1;2], ones(3,1)), ...
                "memsArray:SteeringChannelMismatch");
            testCase.verifyError(@() createPlaneWaveSteering(zeros(2,3), 1000, 343, [2;0;0]), ...
                "memsArray:NonUnitSteeringDirection");
            testCase.verifyError(@() createPressureObservation(ones(3,2), ones(2,2), 1000, zeros(2,3)), ...
                "memsArray:ObservationComponentMismatch");
        end
        function missingErrorsAreCountedAndEmptyRatesAreUndefined(testCase)
            distribution = summarizeErrorDistribution([0; 10; NaN; Inf]);
            testCase.verifyEqual(distribution.numValid, 2);
            testCase.verifyEqual(distribution.numMissing, 2);
            testCase.verifyEqual(distribution.median, 5);
            [estimate, lower, upper] = calculateBinomialRate(false(0,1));
            testCase.verifyTrue(all(isnan([estimate, lower, upper])));
        end
    end
end
