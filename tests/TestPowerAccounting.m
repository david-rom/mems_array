classdef TestPowerAccounting < matlab.unittest.TestCase
    % Analytical accounting identities, not array-performance targets.
    methods (TestClassSetup)
        function paths(testCase)
            root = fileparts(fileparts(mfilename("fullpath")));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root, "src")));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root, "config")));
        end
    end
    methods (Test)
        function finiteRecordCrossTermExplainsMixture(testCase)
            t = (0:255).' / 256;
            s = repmat(2*cos(2*pi*16*t), 1, 2);
            n = repmat(0.5*cos(2*pi*16*t), 1, 2);
            observation = createPressureObservation(s, n, 256, zeros(2,3));
            power = measureObservationPower(observation, 16, 343, 0);
            testCase.verifyEqual(power.signalPower_Pa2, 2*ones(6,1), AbsTol=1e-12);
            testCase.verifyEqual(power.noisePower_Pa2, 0.125*ones(6,1), AbsTol=1e-12);
            testCase.verifyEqual(power.crossTerm_Pa2, ones(6,1), AbsTol=1e-12);
            testCase.verifyEqual(power.mixturePower_Pa2, 3.125*ones(6,1), AbsTol=1e-12);
            testCase.verifyEqual(power.reconciliationResidual_Pa2, zeros(6,1), AbsTol=1e-12);
        end
        function coherentSignalAndQuadratureNoiseGiveAnalyticalGain(testCase)
            t = (0:255).' / 256;
            s = repmat(2*cos(2*pi*16*t), 1, 2);
            n = [cos(2*pi*16*t), sin(2*pi*16*t)];
            observation = createPressureObservation(s, n, 256, zeros(2,3));
            power = measureObservationPower(observation, 16, 343, 0);
            beam = power(power.method == "beamformed-target", :);
            testCase.verifyEqual(beam.signalPower_Pa2, 2, AbsTol=1e-12);
            testCase.verifyEqual(beam.noisePower_Pa2, 0.25, AbsTol=1e-12);
            testCase.verifyEqual(beam.gainVsReferenceSameBandwidth_dB, 10*log10(2), AbsTol=1e-12);
            testCase.verifyEqual(beam.gainVsUnsteeredTarget_dB, 10*log10(2), AbsTol=1e-12);
        end
        function reusedNoisyWeightsMatchTheDetectorAndPreserveLinearity(testCase)
            t = (0:255).' / 256;
            positions = [0,0,0; 0.04,0,0; 0,0.04,0];
            s = cos(2*pi*16*t + [0,0.3,-0.4]);
            n = 2*cos(2*pi*16*t + [0,-0.7,0.8]);
            observation = createPressureObservation(s,n,256,positions);
            state = rng;
            [statistic, processing] = evaluateDetectionStatistic("beamformed-target-bin", ...
                s+n,256,16,positions,343,0:10:350);
            [power, selected] = measureObservationPower(observation,16,343,0:10:350,1,processing);
            beam = power(power.method == "beamformed-target",:);
            testCase.verifyEqual(selected.selection.weights, processing.selection.weights);
            testCase.verifyEqual(beam.mixturePower_Pa2, statistic, AbsTol=1e-12);
            testCase.verifyEqual(beam.reconciliationResidual_Pa2, 0, AbsTol=1e-12);
            testCase.verifyEqual(rng, state);
        end
        function offBinProjectionStillReconcilesWithDCRemoval(testCase)
            t = (0:78).' / 1000;
            s = [2*cos(2*pi*123*t)+5, sin(2*pi*123*t)+3];
            n = [sin(2*pi*97*t)+0.3, 0.1*cos(2*pi*75*t)-2];
            power = measureObservationPower(createPressureObservation(s,n,1000,zeros(2,3)),123,343,0);
            testCase.verifyLessThan(max(abs(power.reconciliationResidual_Pa2)), 1e-12);
            testCase.verifyNotEqual(power.signalPower_Pa2(1), power.signalPower_Pa2(3));
        end
        function zeroPowerAndUndefinedGainAreExplicit(testCase)
            snr = calculatePowerSnr([1,0,0],[0,1,0]);
            testCase.verifyEqual(snr(1:2), [Inf,-Inf]);
            testCase.verifyTrue(isnan(snr(3)));
            observation = createPressureObservation(zeros(64,2),zeros(64,2),1000,zeros(2,3));
            power = measureObservationPower(observation,100,343,0);
            testCase.verifyTrue(all(isnan(power.snr_dB)));
            testCase.verifyTrue(all(isnan(power.gainVsReferenceSameBandwidth_dB)));
            testCase.verifyError(@() calculatePowerSnr(-1,1), "MATLAB:validators:mustBeNonnegative");
        end
        function meanUncertaintyConditionsOnDirectionAndRecordsInfinities(testCase)
            context = table((1:4).', (101:104).', (1:4).', [0;0;90;90], ...
                repmat("circular",4,1), 4*ones(4,1), 100*ones(4,1), -20*ones(4,1), ...
                repmat("beamformed-target",4,1), zeros(4,1), ones(4,1), ...
                VariableNames=["observationIndex","randomSeed","trialIndex","trueAzimuth_deg", ...
                "arrayShape","sensorCount","frequency_Hz","inputSNR_dB","method","channelIndex","referenceMicrophone"]);
            values = [1;3;11;13];
            for metric = ["signalPower_Pa2","noisePower_Pa2","mixturePower_Pa2", ...
                    "crossTerm_Pa2","reconciliationResidual_Pa2","snr_dB", ...
                    "gainVsReferenceSameBandwidth_dB","gainVsUnsteeredTarget_dB"]
                context.(metric) = values;
            end
            summary = summarizePowerAccounting(context,0.95);
            pooled = summary(summary.metric == "snr_dB" & isnan(summary.trueAzimuth_deg),:);
            testCase.verifyEqual(pooled.finiteMean,7);
            testCase.verifyEqual(pooled.standardError,sqrt(0.5),AbsTol=1e-14);
            testCase.verifyEqual(pooled.minimumRandomSeed,101);
            testCase.verifyEqual(pooled.maximumTrueAzimuth_deg,90);
            context.snr_dB = [Inf;-Inf;NaN;13];
            summary = summarizePowerAccounting(context,0.95);
            pooled = summary(summary.metric == "snr_dB" & isnan(summary.trueAzimuth_deg),:);
            testCase.verifyEqual([pooled.numFinite,pooled.numUndefined, ...
                pooled.numPositiveInfinity,pooled.numNegativeInfinity],[1,1,1,1]);
            testCase.verifyEqual([pooled.minimum,pooled.maximum],[-Inf,Inf]);
            testCase.verifyTrue(isnan(pooled.meanCiLower));
        end
        function accountingUsesEveryH1ObservationAndPreservesSeeds(testCase)
            cfg = detectionStudyConfig();
            cfg.array.sensorCounts = [4,8];
            cfg.noise.inputSNR_dB = -20;
            cfg.monteCarlo.numCalibrationH0Trials = 4;
            cfg.monteCarlo.numEvaluationH0Trials = 4;
            cfg.monteCarlo.numH1TrialsPerCondition = 8;
            cfg.detectors.candidateAzimuths_deg = 0:30:330;
            state = rng;
            results = runDetectionStudy(cfg);
            testCase.verifyEqual(rng, state);
            power = results.powerAccounting.trials;
            h1 = results.trials(results.trials.hypothesis == "H1",:);
            testCase.verifyEqual(unique(power.randomSeed),unique(h1.randomSeed));
            testCase.verifyEqual(numel(unique(power.observationIndex)),16);
            testCase.verifyEqual(sum(power.method == "beamformed-target"),16);
            testCase.verifyLessThan(max(abs(power.reconciliationResidual_Pa2)),1e-10);
            summary = results.powerAccounting.summary;
            for k = 1:height(summary)
                if isnan(summary.minimumObservationIndex(k)), continue; end
                row = power.observationIndex == summary.minimumObservationIndex(k) & ...
                    power.method == summary.method(k) & power.channelIndex == summary.channelIndex(k);
                testCase.verifyEqual(power.(summary.metric(k))(row),summary.minimum(k));
            end
        end
    end
end
