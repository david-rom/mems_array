classdef TestWaterOptimization < matlab.unittest.TestCase
    methods (TestClassSetup)
        function paths(testCase)
            root=fileparts(fileparts(mfilename("fullpath")));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root,"src")));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root,"config")));
        end
    end
    methods (Test)
        function fullEvenRingReconstructsAllChannels(testCase)
            cfg=waterOptimizationConfig; g=createWaterRobustnessGeometry(cfg,"stacked-staggered");
            [t,orders,rings]=createWaterRingTransform(g,Inf);
            testCase.verifySize(t,[64,64]); testCase.verifyEqual(sort(unique(orders)),(-4:3).');
            testCase.verifyEqual(t'*t,eye(64),AbsTol=1e-13);
            stream=RandStream("mt19937ar",Seed=18);
            y=randn(stream,64,17)+1i*randn(stream,64,17);
            testCase.verifyEqual(t'*(t*y),y,AbsTol=1e-13);
            testCase.verifyEqual(sum(rings==1),8);
        end
        function nyquistAngularModeIsRetainedOnce(testCase)
            cfg=waterOptimizationConfig; g=createWaterRobustnessGeometry(cfg,"tapered-staggered");
            [t,orders]=createWaterRingTransform(g,Inf);
            alternating=exp(-4i*g.angle_deg*pi/180);
            z=t*alternating;
            testCase.verifyEqual(abs(z(orders==-4)),sqrt(8)*ones(8,1),AbsTol=1e-13);
            testCase.verifyEqual(z(orders~=-4),zeros(56,1),AbsTol=1e-13);
            testCase.verifyError(@()createWaterRingTransform(g,4),'memsArray:InvalidOptimizationModes');
        end
        function completeTransformMatchesRawScanAllFrequencies(testCase)
            cfg=smallConfig; g=createWaterRobustnessGeometry(cfg,"stacked-staggered");
            candidates=createWaterOptimizationCandidates(cfg);
            stream=RandStream("mt19937ar",Seed=21);
            y=randn(stream,16,37)+1i*randn(stream,16,37);
            for f=[1000,10000,60000]
                a=createWaterOptimizedProcessor(cfg,g,f,candidates(1),y);
                b=createWaterOptimizedProcessor(cfg,g,f,candidates(2),y);
                testCase.verifyEqual(b.weights,a.weights,AbsTol=1e-13);
                [sa,ia]=scanWaterOptimizedProcessor(y,a,7);
                [sb,ib]=scanWaterOptimizedProcessor(y,b,11);
                testCase.verifyEqual(sa,sb,AbsTol=1e-12); testCase.verifyEqual(ia,ib);
            end
        end
        function completeWhitenedTransformMatchesSensorLikelihood(testCase)
            cfg=smallConfig; g=createWaterRobustnessGeometry(cfg,"tapered-staggered");
            c=createWaterOptimizationCandidates(cfg);
            sensor=c(find(string({c.method})=="sensor-whitened",1));
            modal=c(find(string({c.method})=="fourier-tuned",1));
            modal.fourierOrder=Inf; modal.covarianceLoading=sensor.covarianceLoading;
            stream=RandStream("mt19937ar",Seed=22);
            fit=randn(stream,16,100)+1i*randn(stream,16,100);
            fit(1,:)=fit(1,:)+2*fit(2,:);
            a=createWaterOptimizedProcessor(cfg,g,60000,sensor,fit);
            b=createWaterOptimizedProcessor(cfg,g,60000,modal,fit);
            testCase.verifyEqual(a.weights,b.weights,AbsTol=1e-11);
            testCase.verifyEqual(scanWaterOptimizedProcessor(fit,a),scanWaterOptimizedProcessor(fit,b),RelTol=1e-11);
        end
        function wngFloorIsEnforcedEveryDirection(testCase)
            cfg=waterOptimizationConfig; g=createWaterRobustnessGeometry(cfg,"stacked-staggered");
            c=createWaterOptimizationCandidates(cfg);
            candidate=c(find(string({c.method})=="differential-tuned",1));
            for floor_dB=[0,6,12,10*log10(64)]
                candidate.minimumWhiteNoiseGain_dB=floor_dB;
                p=createWaterOptimizedProcessor(cfg,g,1000,candidate,ones(64,2));
                testCase.verifyGreaterThanOrEqual(p.minimumWhiteNoiseGain_dB,floor_dB-1e-9);
                a=exp(1i*2*pi*1000/1480*g.sensorPositions_m*cfg.processing.grid.directionVectors);
                testCase.verifyEqual(sum(p.weights.*a,1),ones(1,size(a,2)),AbsTol=1e-12);
                if floor_dB==10*log10(64)
                    testCase.verifyEqual(p.maximumWeightDifferenceFromDAS,0,AbsTol=1e-13);
                end
            end
            candidate.minimumWhiteNoiseGain_dB=20;
            testCase.verifyError(@()createWaterOptimizedProcessor(cfg,g,1000,candidate,ones(64,2)), ...
                'memsArray:InfeasibleOptimizationWng');
        end
        function gradientsOutsideRangeAreNotScored(testCase)
            cfg=smallConfig; g=createWaterRobustnessGeometry(cfg,"stacked-staggered");
            c=createWaterOptimizationCandidates(cfg);
            candidate=c(find(string({c.method})=="gradient-likelihood",1));
            p=createWaterOptimizedProcessor(cfg,g,60000,candidate,ones(16,2));
            testCase.verifyFalse(p.eligible);
            testCase.verifyError(@()scanWaterOptimizedProcessor(ones(16,3),p), ...
                'memsArray:IneligibleOptimizationMethod');
        end
        function exactPlaneControlHasCorrectChannelPhases(testCase)
            cfg=smallConfig; g=createWaterRobustnessGeometry(cfg,"stacked-staggered");
            data=createWaterOptimizationDataset(cfg,g,1000,cfg.evaluation.scenarios(1),"evaluation",2,9000);
            a=exp(1i*2*pi*1000/1480*g.sensorPositions_m*data.directions.directionVectors);
            testCase.verifyEqual(data.cleanCoefficients_Pa./data.cleanCoefficients_Pa(1,:), ...
                a./a(1,:),AbsTol=1e-12);
            testCase.verifyEqual(data.noiseFit,zeros(size(data.noiseFit)));
        end
        function independentDatasetsAndPrivateStreams(testCase)
            cfg=smallConfig; g=createWaterRobustnessGeometry(cfg,"stacked-staggered"); state=rng;
            data=createWaterOptimizationDataset(cfg,g,1000,cfg.evaluation.scenarios(2),"evaluation",2,10000);
            testCase.verifyEqual(rng,state); testCase.verifyEqual(data.seeds,10000:10003);
            testCase.verifyEqual(size(data.noiseFit,2),cfg.comparison.numNoiseFit);
            testCase.verifyNotEqual(data.noiseFit(:,1),data.calibrationH0(:,1));
            testCase.verifyNotEqual(data.calibrationH0(:,1),data.evaluationH0(:,1));
        end
        function selectionUsesOnlyDeclaredDevelopmentObjective(testCase)
            cfg=smallConfig; c=createWaterOptimizationCandidates(cfg);
            c=c(string({c.method})=="differential-tuned");
            rows=table(string({c.method}).',string({c.id}).',true(numel(c),1), ...
                [2;2.02],[0;6],VariableNames=["method","candidateId","eligible", ...
                "meanAngularError_deg","minimumWhiteNoiseGain_dB"]);
            selected=selectWaterOptimizationCandidate(rows,c,"differential-tuned",.05);
            testCase.verifyEqual(selected.id,c(2).id);
            selected=selectWaterOptimizationCandidate(rows,c,"differential-tuned",0);
            testCase.verifyEqual(selected.id,c(1).id);
        end
        function rejectsDirectionHardwareAndNoiseLeakage(testCase)
            cfg=smallConfig; cfg.evaluation.azimuths_deg=cfg.development.azimuths_deg;
            cfg.evaluation.elevations_deg=cfg.development.elevations_deg;
            testCase.verifyError(@()validateWaterOptimizationConfig(cfg),'memsArray:OptimizationDirectionLeakage');
            cfg=smallConfig; cfg.evaluation.hardwareIds=1;
            testCase.verifyError(@()validateWaterOptimizationConfig(cfg),'memsArray:OptimizationHardwareLeakage');
            cfg=smallConfig; cfg.evaluation.noiseSeedBase=cfg.development.noiseSeedBase;
            testCase.verifyError(@()validateWaterOptimizationConfig(cfg),'memsArray:OptimizationSeedLeakage');
        end
        function rejectsCyclesLostBySampleRounding(testCase)
            cfg=smallConfig; cfg.signal.frequencies_Hz=700;
            cfg.observation.durations_s=1/700;
            % Requested duration is one cycle, but 192 kHz rounds it to 274
            % samples. The actual extraction window is not an integer cycle.
            testCase.verifyError(@()validateWaterOptimizationConfig(cfg), ...
                'memsArray:ImproperOptimizationProjection');
        end
        function noiseAwareScoreMatchesSensorSpaceFormula(testCase)
            cfg=smallConfig; g=createWaterRobustnessGeometry(cfg,"stacked-staggered");
            c=createWaterOptimizationCandidates(cfg);
            candidate=c(find(string({c.method})=="gradient-likelihood",1));
            stream=RandStream("mt19937ar",Seed=81);
            fit=randn(stream,16,200)+1i*randn(stream,16,200);
            p=createWaterOptimizedProcessor(cfg,g,1000,candidate,fit);
            expected=max(abs(fit.'*p.weights).^2/2./p.scoreDivisor,[],2);
            testCase.verifyEqual(scanWaterOptimizedProcessor(fit,p,17),expected,RelTol=1e-11);
        end
        function isotropicCovarianceOptionRecoversReferenceWeights(testCase)
            cfg=smallConfig; g=createWaterRobustnessGeometry(cfg,"stacked-staggered");
            c=createWaterOptimizationCandidates(cfg);
            candidate=c(find(string({c.method})=="sensor-whitened",1));
            candidate.covarianceLoading=Inf;
            p=createWaterOptimizedProcessor(cfg,g,1000,candidate,ones(16,32));
            reference=createWaterOptimizedProcessor(cfg,g,1000,c(1),ones(16,32));
            testCase.verifyEqual(p.weights,reference.weights,AbsTol=1e-13);
        end
        function gradientFeatureCoordinateChangeDoesNotCreateGain(testCase)
            cfg=smallConfig; g=createWaterRobustnessGeometry(cfg,"stacked-staggered");
            c=createWaterOptimizationCandidates(cfg);
            candidate=c(find(string({c.method})=="gradient-likelihood",1));
            stream=RandStream("mt19937ar",Seed=18);
            fit=randn(stream,16,100)+1i*randn(stream,16,100);
            candidate.gradientRidge=1e-5;
            a=createWaterOptimizedProcessor(cfg,g,1000,candidate,fit);
            candidate.gradientRidge=.1;
            b=createWaterOptimizedProcessor(cfg,g,1000,candidate,fit);
            testCase.verifyEqual(a.weights,b.weights,AbsTol=1e-10);
        end
        function heldoutPipelineFreezesBeforeEvaluationAndResumes(testCase)
            cfg=smallConfig; folder=string(tempname); mkdir(folder);
            cleanup=onCleanup(@()rmdir(folder,'s'));
            a=runWaterOptimizationStudy(cfg,folder);
            b=runWaterOptimizationStudy(cfg,folder);
            testCase.verifyEqual(a.summary,b.summary);
            testCase.verifyTrue(isfile(fullfile(folder,"frozen_selection.mat")));
            frozen=load(fullfile(folder,"frozen_selection.mat"),"frozen");
            testCase.verifyFalse(frozen.frozen.testScoresUsed);
            saved=load(fullfile(folder,"evaluation","results_0001.mat"),"block");
            testCase.verifyGreaterThanOrEqual(saved.block.evaluationCreatedUtc,saved.block.selectionFrozenUtc);
            testCase.verifyLessThan(max(a.fullBasisEquivalence.maximumRelativeStatisticDifference),1e-12);
            testCase.verifyEqual(height(a.summary),12);
            testCase.verifyTrue(all(a.summary.numEvaluatedH1==16));
            clean=a.summary.stageId=="plane-noiseless" & ismember(a.summary.method,["delay-and-sum","fourier-full"]);
            testCase.verifyLessThan(max(a.summary.meanAngularError_deg(clean)),1e-10);
            testCase.verifyGreaterThanOrEqual(a.summary.minimumWhiteNoiseGain_dB(a.summary.method=="differential-tuned"),-1e-9);
            cfg.optimization.tieTolerance_deg=.1;
            testCase.verifyError(@()runWaterOptimizationStudy(cfg,folder),'memsArray:IncompatibleOptimizationPlan');
        end
    end
end

function cfg=smallConfig
cfg=waterOptimizationConfig;
cfg.array.sensorCount=16; cfg.array.sensorsPerRing=4;
cfg.array.configurations="stacked-staggered";
cfg.signal.frequencies_Hz=1000;
cfg.processing.grid=createDirectionGrid([22,37,112,127],[-45,-30,30,45]);
cfg.optimization.fourierOrders=[0,1,Inf]; cfg.optimization.covarianceLoadings=.1;
cfg.optimization.gradientRidges=.001; cfg.optimization.minimumWhiteNoiseGains_dB=[0,6];
cfg.development.azimuths_deg=[22,112]; cfg.development.elevations_deg=[-30,30];
cfg.development.numH1PerDirection=4;
cfg.evaluation.azimuths_deg=[37,127]; cfg.evaluation.elevations_deg=[-45,45];
cfg.evaluation.numH1PerDirection=4; cfg.evaluation.hardwareIds=2;
cfg.evaluation.scenarios=cfg.evaluation.scenarios(1:2);
cfg.comparison.numNoiseFit=32; cfg.monteCarlo.numCalibrationH0=16;
cfg.monteCarlo.numEvaluationH0=32;
end
