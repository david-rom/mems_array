classdef TestProjectCompliance < matlab.unittest.TestCase
    %TESTPROJECTCOMPLIANCE Reproducibility and provenance regression tests.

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
        function seededUtilitiesPreserveGlobalRandomState(testCase)
            rng(7812, "twister");
            stateBefore = rng;
            addIndependentSensorNoise(ones(20, 2), "snr", 0, 20e-6, 14);
            stateAfterNoise = rng;
            estimateNoiseEnergyThreshold(0.01, 20, 2, 10, 0.05, 15);
            stateAfterThreshold = rng;

            testCase.verifyEqual(stateAfterNoise, stateBefore);
            testCase.verifyEqual(stateAfterThreshold, stateBefore);
        end

        function wilsonIntervalIsBoundedAndContainsEstimate(testCase)
            [lowerBound, upperBound] = calculateWilsonInterval(7, 10);
            testCase.verifyGreaterThanOrEqual(lowerBound, 0);
            testCase.verifyLessThanOrEqual(upperBound, 1);
            testCase.verifyLessThan(lowerBound, 0.7);
            testCase.verifyGreaterThan(upperBound, 0.7);
        end

        function runMetadataRecordsRequiredProvenance(testCase)
            projectRoot = string(fileparts(fileparts(mfilename("fullpath"))));
            metadata = createRunMetadata(projectRoot);
            requiredFields = ["createdUtc", "matlabVersion", ...
                "matlabRelease", "computerArchitecture", "platform", ...
                "products", "gitCommit", "gitStatus"];
            testCase.verifyTrue(all(isfield(metadata, cellstr(requiredFields))));
            testCase.verifyEqual(string(metadata.createdUtc.TimeZone), "UTC");
            testCase.verifyTrue(istable(metadata.products));
        end

        function designStudyRejectsInvalidFalseAlarmProbability(testCase)
            cfg = designStudyConfig();
            cfg.algorithm.falseAlarmProbability = 1;
            testCase.verifyError(@() validateDesignStudyConfig(cfg), ...
                "memsArray:InvalidFalseAlarmProbability");
        end

        function customerBenchmarkRequiresProvenance(testCase)
            cfg = customerBenchmarkConfig();
            cfg = rmfield(cfg, "provenance");
            testCase.verifyError(@() validateCustomerBenchmarkConfig(cfg), ...
                "memsArray:MissingConfigurationField");
        end
    end
end
