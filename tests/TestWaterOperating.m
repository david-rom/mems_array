classdef TestWaterOperating < matlab.unittest.TestCase
    methods (TestClassSetup)
        function paths(testCase)
            root=fileparts(fileparts(mfilename("fullpath")));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root,"src")));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root,"config")));
        end
    end
    methods (Test)
        function boundedPlanIsDeclaredAndSeedDisjoint(testCase)
            cfg=waterOperatingConfig; a=createWaterOperatingPlan(cfg,"atlas"); s=createWaterOperatingPlan(cfg,"sweep");
            testCase.verifyEqual(height(a),360); testCase.verifyEqual(height(s),120);
            seeds=[s.calibrationSeed;s.evaluationH0Seed;s.h1NoiseSeed];
            testCase.verifyEqual(numel(unique(seeds)),numel(seeds));
            testCase.verifyEqual(numel(cfg.operating.sourceReferenceSNRs_dB),7);
            testCase.verifyError(@()createWaterOperatingPlan(badReplicates(cfg),"sweep"),'memsArray:OperatingDuplicateReplicate');
        end
        function cleanGateUsesLatestDirectAndEarliestReflection(testCase)
            [cfg,path,stage,hardware]=simpleGate;
            path.delay_s=[0,.0001;.003,.0032];
            cfg.observation.offsetAfterCenterArrival_s=.0002;
            d=describeWaterBurstGate(cfg,path,1000,.001,stage,hardware);
            testCase.verifyTrue(d.fullyCleanGate);
            testCase.verifyEqual(d.availableCleanInterval_s,.0029,AbsTol=1e-14);
            testCase.verifyEqual(d.cleanPrefixCycles,1,AbsTol=1e-12);
            testCase.verifyEqual(d.reflectedSampleFraction,0);
        end
        function echoOnlyGateCannotBeCalledClean(testCase)
            [cfg,path,stage,hardware]=simpleGate;
            path.delay_s=[0,0;.004,.004]; stage.burstDuration_s=.001;
            cfg.observation.offsetAfterCenterArrival_s=.0041;
            d=describeWaterBurstGate(cfg,path,1000,.0005,stage,hardware);
            testCase.verifyFalse(d.fullyCleanGate); testCase.verifyEqual(d.echoOnlySampleFraction,1);
            testCase.verifyEqual(d.cleanPrefixCycles,0); testCase.verifyEqual(d.anyDirectSampleFraction,0);
        end
        function pulseEndAndSampleRoundedGateAreExplicit(testCase)
            [cfg,path,stage,hardware]=simpleGate;
            path.delay_s=[0,0]; stage.burstDuration_s=.001;
            cfg.observation.offsetAfterCenterArrival_s=0;
            d=describeWaterBurstGate(cfg,path,1000,.002,stage,hardware);
            testCase.verifyEqual(d.fullDirectSampleFraction,.5);
            testCase.verifyEqual(d.noSignalSampleFraction,.5);
            testCase.verifyEqual(d.cleanPrefixCycles,1,AbsTol=1e-12);
            d=describeWaterBurstGate(cfg,path,1000,.000751,stage,hardware);
            testCase.verifyEqual(d.actualDuration_s,round(.000751*192000)/192000);
            testCase.verifyLessThan(d.actualCycles,1);
            stage.numBursts=2;
            testCase.verifyError(@()describeWaterBurstGate(cfg,path,1000,.001,stage,hardware),'memsArray:OperatingSingleBurstRequired');
        end
        function atlasCoefficientsScaleAndDirectControlHasNoEcho(testCase)
            cfg=tinyConfig; plan=createWaterOperatingPlan(cfg,"atlas");
            a=createWaterOperatingSignals(cfg,plan(1,:));
            testCase.verifyEqual(a.cleanCoefficients_Pa,a.directCoefficients_Pa,AbsTol=1e-14);
            testCase.verifyEqual(a.diagnostics.reflectedProjectedPower_Pa2,zeros(height(a.diagnostics),1));
            cfg.operating.referenceSourceRmsAt1m_Pa=2;
            b=createWaterOperatingSignals(cfg,plan(1,:));
            testCase.verifyEqual(b.cleanCoefficients_Pa,2*a.cleanCoefficients_Pa,AbsTol=1e-12);
        end
        function subcycleNoiseMatchesProjectionCovariance(testCase)
            cfg=tinyConfig; stage=cfg.operating.conditions(1).stage;
            hardware=createWaterHardwareErrors(2,stage,1); state=rng;
            y=drawWaterProjectedNoise(cfg,zeros(2,3),1000,.00075,stage,hardware,1,30000,51);
            expected=waterProjectionCovariance(round(.00075*cfg.sampling.sampleRate_Hz),cfg.sampling.sampleRate_Hz,1000);
            observed=cov([real(y(1,:)).',imag(y(1,:)).'],1);
            testCase.verifyEqual(observed,expected,AbsTol=.0004);
            testCase.verifyEqual(rng,state);
        end
        function operatingLimitsDoNotExtrapolateOrIgnoreReplicates(testCase)
            cfg=tinyConfig; cfg.operating.noiseReplicateIds=[1,2];
            cfg.operating.sourceReferenceSNRs_dB=[-20,0,20];
            t=limitTable;
            limits=summarizeWaterOperatingLimits(t,cfg);
            testCase.verifyEqual(limits.status,"bracketed-on-tested-grid");
            testCase.verifyEqual(limits.lowerTestedSNR_dB,0); testCase.verifyEqual(limits.upperTestedSNR_dB,20);
            t.jointRateLower95(4)=.9; t.pfaUpper95(6)=.2;
            limits=summarizeWaterOperatingLimits(t,cfg);
            testCase.verifyEqual(limits.status,"not-demonstrated-on-tested-grid");
            testCase.verifyTrue(limits.nonmonotonicPassPattern);
            t.pfaUpper95(:)=.05; t.pdLower95(:)=.99; t.jointRateLower95(:)=.9;
            limits=summarizeWaterOperatingLimits(t,cfg);
            testCase.verifyEqual(limits.status,"met-at-lowest-tested-level");
            testCase.verifyTrue(isnan(limits.lowerTestedSNR_dB));
            testCase.verifyError(@()summarizeWaterOperatingLimits(t(1:5,:),cfg),'memsArray:OperatingMissingReplicate');
            testCase.verifyError(@()summarizeWaterOperatingLimits(t(1:4,:),cfg),'memsArray:OperatingMissingLevel');
        end
        function endToEndFixedNoiseAndResume(testCase)
            cfg=tinyConfig; folder=string(tempname); mkdir(folder);
            cleanup=onCleanup(@()rmdir(folder,"s"));
            a=runWaterOperatingStudy(cfg,folder); b=runWaterOperatingStudy(cfg,folder);
            testCase.verifyEqual(a.summary,b.summary); testCase.verifyEqual(a.planHash,b.planHash);
            testCase.verifyEqual(height(a.summary),2);
            testCase.verifyEqual(a.summary.threshold(1),a.summary.threshold(2));
            testCase.verifyEqual(a.summary.pfa(1),a.summary.pfa(2));
            testCase.verifyEqual(a.summary.fixedNoiseRms_Pa,repmat(cfg.operating.noiseRms_Pa,2,1));
            expected=cfg.operating.noiseRms_Pa*10.^(cfg.operating.sourceReferenceSNRs_dB.'/20);
            testCase.verifyEqual(a.summary.sourceRmsAt1m_Pa,expected,AbsTol=1e-12);
            testCase.verifyLessThanOrEqual(a.summary.jointRate,min(a.summary.pd,a.summary.bothAxisRate));
            saved=load(fullfile(folder,"sweep","case_0001.mat"));
            testCase.verifyNotEqual(saved.noise{1}(:,1),saved.noise{2}(:,1));
            testCase.verifyNotEqual(saved.noise{2}(:,1),saved.noise{3}(:,1));
            cfg.operating.sourceReferenceSNRs_dB=[-25,20];
            testCase.verifyError(@()runWaterOperatingStudy(cfg,folder),'memsArray:IncompatibleOperatingPlan');
        end
    end
end

function cfg=tinyConfig
cfg=waterOperatingConfig; cfg.array.configurations="stacked-staggered";
cfg.array.sensorCount=16; cfg.processing.grid=createDirectionGrid(0:30:330,[-60,0,60]);
cfg.operating.atlasBurstDurations_s=.005; cfg.operating.atlasGateDurations_s=.00075;
cfg.operating.atlasOffsets_s=.0001; cfg.operating.sweepBurstDurations_s=.005;
cfg.operating.sweepGateDurations_s=.00075; cfg.operating.sweepOffsets_s=.0001;
cfg.operating.conditions=cfg.operating.conditions(1); cfg.operating.noiseReplicateIds=1;
cfg.operating.sourceReferenceSNRs_dB=[-30,20];
cfg.operating.azimuths_deg=[37,127]; cfg.operating.elevations_deg=0;
cfg.operating.numH1PerDirection=4;
cfg.monteCarlo.numCalibrationH0=16; cfg.monteCarlo.numEvaluationH0=32;
end

function [cfg,path,stage,hardware]=simpleGate
cfg=waterOperatingConfig; stage=cfg.operating.conditions(1).stage;
stage.burstDuration_s=.01; path.centerArrival_s=0; path.delay_s=zeros(1,2);
hardware.delay_s=zeros(2,1);
end

function cfg=badReplicates(cfg)
cfg.operating.noiseReplicateIds=[1,1];
end

function t=limitTable
t=table(ones(6,1),repmat("stacked-staggered",6,1),repmat(1000,6,1),repmat("direct",6,1), ...
    ones(6,1),repmat(.005,6,1),repmat(.001,6,1),repmat(.0001,6,1), ...
    [-20;-20;0;0;20;20],[.2;.2;.99;.99;.99;.99],[.1;.1;.9;.7;.9;.9],repmat(.05,6,1),repmat([1;2],3,1), ...
    VariableNames=["caseGroupIndex","configurationId","frequency_Hz","conditionId","range_m", ...
    "burstDuration_s","gateDuration_s","gateOffset_s","sourceReferenceSNR_dB", ...
    "pdLower95","jointRateLower95","pfaUpper95","noiseReplicateId"]);
end
