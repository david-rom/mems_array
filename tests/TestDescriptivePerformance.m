classdef TestDescriptivePerformance < matlab.unittest.TestCase
    % Checks reporting arithmetic and grouping, not design acceptance.
    methods (TestClassSetup)
        function paths(testCase)
            root = fileparts(fileparts(mfilename("fullpath")));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root, "src")));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root, "config")));
        end
    end
    methods (Test)
        function allTrialsAreDistinctFromDetectedTrials(testCase)
            trials = exampleTrials();
            report = summarizeDescriptivePerformance(trials);
            row = report.conditions(report.conditions.sensorCount == 4, :);
            testCase.verifyEqual(row.allMinError_deg, 0);
            testCase.verifyEqual(row.allMaxError_deg, 100);
            testCase.verifyEqual(row.allMedianError_deg, 50);
            testCase.verifyEqual(row.detectedMedianError_deg, 0);
            testCase.verifyEqual(row.numH1, 2);
            testCase.verifyEqual(row.numH0, 2);
            testCase.verifyEqual(row.falseAlarmProbability, 0.5);
            testCase.verifyGreaterThan(row.falseAlarmUpperBound, 0.5);
        end
        function percentagePointsAndRelativeChangesDiffer(testCase)
            report = summarizeDescriptivePerformance(exampleTrials());
            row = report.marginalComparisons;
            testCase.verifyEqual(row.detectionImprovement_pp, 50);
            testCase.verifyEqual(row.detectionRelativeImprovement_pct, 100);
            testCase.verifyEqual(row.allMedianErrorReduction_deg, 25);
            testCase.verifyEqual(row.allMedianErrorReduction_pct, 50);
            testCase.verifyEqual(row.additionalSensors, 4);
            testCase.verifyEqual(row.detectionImprovementPerAddedSensor_pp, 12.5);
            testCase.verifyEqual(row.receivedSNRDifference_dB, 3);
        end
        function zeroBaselineIsUndefined(testCase)
            trials = exampleTrials();
            trials.detected(trials.sensorCount == 4) = false;
            report = summarizeDescriptivePerformance(trials);
            testCase.verifyTrue(isnan(report.marginalComparisons.detectionRelativeImprovement_pct));
            testCase.verifyTrue(isnan(report.conditions.detectedMinError_deg(1)));
        end
        function extremaKeepTiesAndSeeds(testCase)
            trials = exampleTrials();
            trials.localizationError_deg(trials.sensorCount == 8 & trials.hypothesis == "H1") = 10;
            report = summarizeDescriptivePerformance(trials);
            rows = report.extrema(report.extrema.sensorCount == 8 & ...
                report.extrema.scope == "all H1 trials within condition" & ...
                report.extrema.extreme == "min", :);
            testCase.verifyEqual(height(rows), 2);
            testCase.verifyEqual(sort(rows.randomSeed), [7; 8]);
        end
        function directionsAreNotPooledWithNoiseVariation(testCase)
            trials = exampleTrials();
            report = summarizeDescriptivePerformance(trials);
            testCase.verifyEqual(height(report.byDirection), 4);
            testCase.verifyEqual(report.byDirection.numH1, ones(4, 1));
            testCase.verifyTrue(all(isnan(report.byDirection.falseAlarmProbability)));
        end
        function noLocalizationStillRetainsDetection(testCase)
            trials = exampleTrials();
            trials.localizationError_deg(:) = NaN;
            report = summarizeDescriptivePerformance(trials);
            testCase.verifyTrue(all(isnan(report.conditions.allMedianError_deg)));
            testCase.verifyEqual(report.conditions.allLocalizationMissingCount, [2; 2]);
            testCase.verifyEqual(report.conditions.detectionProbability, [0.5; 1]);
        end
        function matchedConditionsNeverMixFrequencies(testCase)
            trials = exampleTrials();
            other = trials;
            other.frequency_Hz(:) = 2000;
            other.detected(:) = false;
            report = summarizeDescriptivePerformance([trials; other]);
            testCase.verifyEqual(height(report.conditions), 4);
            testCase.verifyEqual(height(report.marginalComparisons), 2);
            testCase.verifyEqual(report.marginalComparisons.detectionImprovement_pp, [50; 0]);
        end
        function timingRowsAreMatchedByKeys(testCase)
            trials = exampleTrials();
            keys = ["detectorType", "arrayShape", "sensorCount", "frequency_Hz", "inputSNR_dB"];
            timing = unique(trials(:, keys), "rows", "stable");
            timing.runtimePerObservation_s = [2; 3];
            timing.conditionRuntime_s = [8; 12];
            report = summarizeDescriptivePerformance(trials, 0.95, flipud(timing));
            testCase.verifyEqual(report.conditions.runtimePerObservation_s, [2; 3]);
            testCase.verifyEqual(report.marginalComparisons.runtimeRelativeIncrease_pct, 50);
        end
    end
end

function trials = exampleTrials()
detectorType = repmat("multichannel-energy", 8, 1);
arrayShape = repmat("circular", 8, 1);
sensorCount = [4; 4; 4; 4; 8; 8; 8; 8];
frequency_Hz = repmat(1000, 8, 1);
inputSNR_dB = zeros(8, 1);
hypothesis = ["H0"; "H0"; "H1"; "H1"; "H0"; "H0"; "H1"; "H1"];
detected = logical([0; 1; 1; 0; 0; 0; 1; 1]);
localizationError_deg = [NaN; NaN; 0; 100; NaN; NaN; 10; 40];
trueAzimuth_deg = [NaN; NaN; 0; 90; NaN; NaN; 0; 90];
randomSeed = (1:8).';
trialIndex = (1:8).';
actualSNR_dB = [NaN; NaN; -10; -10; NaN; NaN; -7; -7];
trials = table(detectorType, arrayShape, sensorCount, frequency_Hz, inputSNR_dB, ...
    hypothesis, detected, localizationError_deg, trueAzimuth_deg, randomSeed, trialIndex, actualSNR_dB);
end
