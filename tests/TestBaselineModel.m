classdef TestBaselineModel < matlab.unittest.TestCase
    %TESTBASELINEMODEL Analytical checks for baseline array and propagation.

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
        function wavelengthMatchesSpeedDividedByFrequency(testCase)
            actualWavelength_m = calculateWavelength(1000, 340);
            testCase.verifyEqual(actualWavelength_m, 0.34, ...
                "AbsTol", 10 * eps(0.34));
        end

        function uniformArrayHasRequestedSpacing(testCase)
            spacing_m = 0.025;
            sensorPositions_m = generateUniformLinearArray(5, spacing_m);
            testCase.verifyEqual(diff(sensorPositions_m(:, 1)), ...
                repmat(spacing_m, 4, 1), "AbsTol", 10 * eps(spacing_m));
            testCase.verifyEqual(sensorPositions_m(:, 2:3), zeros(5, 2));
        end

        function arrayDimensionsAreNumSensorsByThree(testCase)
            sensorPositions_m = generateUniformLinearArray(8, 0.02);
            testCase.verifySize(sensorPositions_m, [8, 3]);
        end

        function propagationDistanceMatchesEuclideanDistance(testCase)
            [time_s, sourcePressureAt1m_Pa] = localTestSource();
            [~, distance_m] = propagatePointSourceFreeField( ...
                time_s, sourcePressureAt1m_Pa, [0, 0, 0], [3, 4, 0], 340);
            testCase.verifyEqual(distance_m, 5, "AbsTol", 10 * eps(5));
        end

        function propagationDelayMatchesDistanceOverSpeed(testCase)
            [time_s, sourcePressureAt1m_Pa] = localTestSource();
            [~, distance_m, propagationDelay_s] = ...
                propagatePointSourceFreeField(time_s, sourcePressureAt1m_Pa, ...
                [0, 0, 0], [3, 4, 0], 340);
            testCase.verifyEqual(propagationDelay_s, distance_m / 340, ...
                "AbsTol", 10 * eps(distance_m / 340));
        end

        function coincidentSensorsHaveIdenticalIdealDelays(testCase)
            [time_s, sourcePressureAt1m_Pa] = localTestSource();
            coincidentPositions_m = repmat([1, 2, 3], 2, 1);
            [~, ~, propagationDelay_s] = propagatePointSourceFreeField( ...
                time_s, sourcePressureAt1m_Pa, [0, 0, 0], ...
                coincidentPositions_m, 343);
            testCase.verifyEqual(propagationDelay_s(1), propagationDelay_s(2));
        end
    end
end

function [time_s, sourcePressureAt1m_Pa] = localTestSource()
sampleRate_Hz = 8000;
time_s = (0:79).' / sampleRate_Hz;
sourcePressureAt1m_Pa = sin(2 * pi * 1000 * time_s);
end
