classdef TestWaterAdaptive < matlab.unittest.TestCase
    methods (TestClassSetup)
        function paths(testCase)
            root=fileparts(fileparts(mfilename("fullpath")));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root,"src")));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root,"config")));
        end
    end
    methods (Test)
        function deterministicMeanIsSignalNotRemoved(testCase)
            a=[1;1i;-1]; x=repmat(a,1,8);
            testCase.verifyEqual(estimateWaterSnapshotCovariance(x),a*a',AbsTol=1e-14);
            testCase.verifyError(@()estimateWaterSnapshotCovariance(a),'memsArray:InsufficientSnapshots');
            testCase.verifyError(@()estimateWaterSnapshotCovariance(zeros(3,8),.1),'memsArray:ZeroSnapshotPower');
        end
        function whiteNoiseMvdrEqualsDas(testCase)
            a=exp(1i*(0:7).'*[0,.1,.3]);
            w=waterMvdrWeights(3*eye(8),a);
            testCase.verifyEqual(w,a/8,AbsTol=1e-14);
            testCase.verifyEqual(sum(conj(w).*a,1),ones(1,3),AbsTol=1e-14);
            testCase.verifyError(@()waterMvdrWeights(ones(8),a),'memsArray:InvalidAdaptiveCovariance');
        end
        function mvdrSuppressesIndependentInterference(testCase)
            a=exp(1i*(0:7).'*[.1,.6]); r=eye(8)+100*a(:,2)*a(:,2)';
            w=waterMvdrWeights(r,a(:,1)); baseline=a(:,1)/8;
            testCase.verifyEqual(w'*a(:,1),1,AbsTol=1e-13);
            testCase.verifyLessThan(real(w'*r*w),real(baseline'*r*baseline));
            testCase.verifyLessThan(abs(w'*a(:,2)),abs(baseline'*a(:,2))/10);
        end
        function completeBeamspaceMvdrIsCoordinateInvariant(testCase)
            cfg=smallConfig; g=createWaterRobustnessGeometry(cfg,"stacked-staggered");
            stream=RandStream("mt19937ar",Seed=12);
            x=randn(stream,16,40)+1i*randn(stream,16,40);
            candidate=struct(method="mvdr",loading=.2,fourierOrder=Inf);
            sensor=fitWaterAdaptiveProcessor(cfg,g,candidate,x,x);
            candidate.method="fourier-mvdr";
            modal=fitWaterAdaptiveProcessor(cfg,g,candidate,x,x);
            testCase.verifyEqual(modal.weights,sensor.weights,AbsTol=1e-12);
            testCase.verifyEqual(scanWaterAdaptiveProcessor(x,x,sensor).statistic, ...
                scanWaterAdaptiveProcessor(x,x,modal).statistic,AbsTol=1e-11);
            candidate.method="fourier-full";
            full=fitWaterAdaptiveProcessor(cfg,g,candidate,x,x);
            testCase.verifyEqual(full.weights,sensor.manifold/16,AbsTol=1e-13);
        end
        function musicRecoversTwoIndependentOnGridSources(testCase)
            cfg=waterAdaptiveConfig("smoke"); g=createWaterRobustnessGeometry(cfg,"stacked-staggered");
            a=exp(1i*2*pi*1000/1480*g.sensorPositions_m*cfg.processing.grid.directionVectors);
            indices=[54,183]; k=128; t=0:k-1;
            x=a(:,indices)*[ones(1,k);exp(1i*2*pi*t/k)];
            [s,q,e]=waterMusicSpectrum(x,a,eye(64),"known",2);
            testCase.verifyEqual(q,2);
            testCase.verifyGreaterThan(min(s(indices)),1e10);
            testCase.verifyLessThan(abs(e(3)),1e-10);
            testCase.verifyGreaterThan(e(2),1e-4);
        end
        function coherentEchoHasOneSignalDimension(testCase)
            a=exp(1i*(0:7).'*[.2,.8]); x=repmat(a(:,1)+.5*a(:,2),1,64);
            [~,~,e]=waterMusicSpectrum(x,a,eye(8),"known",2);
            testCase.verifyLessThan(abs(e(2)),1e-12);
        end
        function mdlCanReturnNoSource(testCase)
            x=sqrt(8)*eye(8); a=exp(1i*(0:7).'*[.1,.3]);
            [s,q]=waterMusicSpectrum(x,a,eye(8),"mdl");
            testCase.verifyEqual(q,0); testCase.verifyEqual(s,[0,0]);
        end
        function smallSnapshotCovarianceIsRegularized(testCase)
            x=repmat((1:8).',1,2); r=estimateWaterSnapshotCovariance(x,.05);
            testCase.verifyGreaterThan(min(eig(r)),0);
            testCase.verifyTrue(all(isfinite(waterMvdrWeights(r,ones(8,1)))));
        end
        function geometrySmoothingCheckRespectsStaggerAndTaper(testCase)
            cfg=waterAdaptiveConfig;
            g=createWaterRobustnessGeometry(cfg,"stacked-aligned"); a=checkWaterSpatialSmoothing(g);
            g=createWaterRobustnessGeometry(cfg,"stacked-staggered"); s=checkWaterSpatialSmoothing(g);
            g=createWaterRobustnessGeometry(cfg,"tapered-staggered"); t=checkWaterSpatialSmoothing(g);
            testCase.verifyTrue(a.translatedRingSubarrays); testCase.verifyEqual(a.ringStride,1);
            testCase.verifyTrue(s.translatedRingSubarrays); testCase.verifyEqual(s.ringStride,2);
            testCase.verifyFalse(t.translatedRingSubarrays); testCase.verifyFalse(s.smoothingApplied);
        end
        function matchedSnapshotsAreDeterministicAndPrivate(testCase)
            cfg=smallConfig; g=createWaterRobustnessGeometry(cfg,"stacked-staggered"); state=rng;
            stage=cfg.evaluation.scenarios(1);
            a=createWaterSnapshotDataset(cfg,g,stage,"evaluation",2,8,4000);
            b=createWaterSnapshotDataset(cfg,g,stage,"evaluation",2,8,4000);
            testCase.verifyEqual(a.full,b.full); testCase.verifyEqual(rng,state);
            testCase.verifyEqual(a.seeds,4000:4003);
            testCase.verifyNotEqual(a.full{1}(:,1),a.full{2}(:,1,1));
            testCase.verifyNotEqual(a.full{2}(:,:,1),a.full{3}(:,:,1));
            testCase.verifyEqual(a.full{4}-a.backgroundFull, ...
                repmat(reshape(a.directFull(:,a.truthIndex)+a.echoFull(:,a.truthIndex),16,1,[]),1,8,1),AbsTol=1e-13);
            testCase.verifyEqual(a.assumedArrivalCount,1);
        end
        function nestedNoiseHasExpectedCovariance(testCase)
            cfg=smallConfig; cfg.snapshot.numTraining=30000;
            g=createWaterRobustnessGeometry(cfg,"stacked-staggered"); stage=cfg.evaluation.scenarios(1);
            data=createWaterSnapshotDataset(cfg,g,stage,"evaluation",2,8,6000);
            full=data.full{1}; gate=data.gate{1};
            expected=data.diagnosticFullCovariance(1,1);
            testCase.verifyEqual(mean(abs(full(1,:)).^2),expected,RelTol=.03);
            testCase.verifyEqual(mean(full(1,:).*conj(gate(1,:))),expected,AbsTol=.04*expected);
            testCase.verifyEqual(mean(abs(gate(1,:)).^2),data.diagnosticGateCovariance(1,1),RelTol=.03);
        end
        function cleanEarlyGateExcludesDelayedEcho(testCase)
            cfg=smallConfig; g=createWaterRobustnessGeometry(cfg,"stacked-staggered");
            stage=cfg.evaluation.scenarios(3);
            d=createWaterSnapshotDataset(cfg,g,stage,"evaluation",2,8,9000);
            testCase.verifyEqual(d.echoGate,zeros(size(d.echoGate)),AbsTol=1e-13);
            testCase.verifyGreaterThan(norm(d.echoFull,"fro"),0);
            testCase.verifyTrue(all(d.gateBeforeReflection));
        end
        function rejectsLeakageAndUnsupportedWindow(testCase)
            cfg=smallConfig; validateWaterAdaptiveConfig(cfg);
            cfg.evaluation.deviceIds=cfg.development.deviceIds;
            testCase.verifyError(@()validateWaterAdaptiveConfig(cfg),'memsArray:AdaptivePartitionLeakage');
            cfg=smallConfig; cfg.snapshot.gateDuration_s=.0005;
            testCase.verifyError(@()validateWaterAdaptiveConfig(cfg),'memsArray:AdaptiveWindow');
        end
        function secondSourceIsExcludedFromBackgroundFit(testCase)
            cfg=smallConfig; cfg.evaluation.scenarios=waterAdaptiveConfig("bounded").evaluation.scenarios;
            g=createWaterRobustnessGeometry(cfg,"stacked-staggered");
            direct=cfg.evaluation.scenarios(1); second=cfg.evaluation.scenarios(2);
            a=createWaterSnapshotDataset(cfg,g,direct,"evaluation",2,8,12300);
            b=createWaterSnapshotDataset(cfg,g,second,"evaluation",2,8,12300);
            testCase.verifyEqual(a.full{1},b.full{1});
            testCase.verifyEqual(a.full{2},b.full{2});
            testCase.verifyEqual(a.full{3},b.full{3});
            testCase.verifyNotEqual(a.full{4},b.full{4});
            testCase.verifyEqual(b.assumedArrivalCount,2);
        end
        function endToEndFreezesBeforeHeldoutData(testCase)
            cfg=smallConfig; cfg.snapshot.counts=8;
            cfg.adaptive.loadings=.5; cfg.adaptive.fourierOrders=Inf;
            cfg.development.scenarios=cfg.development.scenarios(1);
            cfg.evaluation.scenarios=cfg.evaluation.scenarios(1);
            cfg.development.directions_deg=[22,0]; cfg.evaluation.directions_deg=[37,0];
            cfg.evaluation.numCalibrationH0=24; cfg.evaluation.numEvaluationH0=3;
            testCase.applyFixture(matlab.unittest.fixtures.WorkingFolderFixture);
            folder="adaptive_results"; % exercise normal project-relative execution
            study=runWaterAdaptiveStudy(cfg,folder);
            testCase.verifyEqual(height(study.summary),numel(cfg.adaptive.methods));
            testCase.verifyTrue(all(study.summary.jointSuccess<=study.summary.detectionProbability));
            testCase.verifyTrue(all(isfinite(study.summary.threshold)));
            saved=load(fullfile(folder,"datasets","evaluation_001.mat"),"createdUtc");
            testCase.verifyGreaterThanOrEqual(saved.createdUtc,study.freezeTimeUtc);
            rows=study.trials(study.trials.method=="music-known",:);
            testCase.verifyEqual(unique(rows.sourceCountUsed),1);
            testCase.verifyEqual(unique(rows.sourceCountMode),"declared-arrival-count");
            testCase.verifyTrue(all(isnan(rows.outputSnr_dB)));
            manifest=readtable(fullfile(folder,"source_manifest.csv"), ...
                TextType="string",ReadVariableNames=true,Delimiter=",");
            testCase.verifyFalse(any(contains(manifest.path,":")));
            testCase.verifyTrue(all(isfile(fullfile(folder,"source_snapshot",manifest.path))));
            testCase.verifyError(@()runWaterAdaptiveStudy(cfg,folder),'memsArray:AdaptiveFreshDirectory');
            % Retain temp test artifacts for audit; no archived data touched.
        end
    end
end

function cfg=smallConfig
cfg=waterAdaptiveConfig("smoke"); cfg.array.sensorCount=16;
cfg.processing.grid=createDirectionGrid(0:30:330,-60:30:60);
cfg.development.directions_deg=[22,0]; cfg.evaluation.directions_deg=[37,0;127,30];
cfg.development.numH1PerDirection=1; cfg.evaluation.numH1PerDirection=1;
end
