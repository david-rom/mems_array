classdef TestWaterRobustnessStudy < matlab.unittest.TestCase
    methods (TestClassSetup)
        function paths(testCase)
            root = fileparts(fileparts(mfilename("fullpath")));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root,"src")));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root,"config")));
        end
    end
    methods (Test)
        function configurationAndMatchedEnvelope(testCase)
            cfg = waterRobustnessConfig;
            preview = validateWaterRobustnessConfig(cfg);
            testCase.verifyEqual(preview.numBlocks,24);
            a = createWaterRobustnessGeometry(cfg,"stacked-staggered");
            b = createWaterRobustnessGeometry(cfg,"tapered-staggered");
            for g = [a,b]
                p = g.sensorPositions_m;
                testCase.verifySize(p,[64,3]);
                testCase.verifyEqual(2*max(vecnorm(p(:,1:2),2,2)),cfg.array.diameter_m,AbsTol=1e-14);
                testCase.verifyEqual(max(p(:,3))-min(p(:,3)),cfg.array.height_m,AbsTol=1e-14);
            end
            testCase.verifyEqual(b.rings.radius_m([1,end]),repmat(cfg.array.diameter_m/4,2,1),AbsTol=1e-14);
            testCase.verifyLessThan(sum(b.sensorPositions_m(:,1).^2),sum(a.sensorPositions_m(:,1).^2));
        end
        function rejectsInvalidFactors(testCase)
            cfg = waterRobustnessConfig; cfg.scenarios(1).noiseCorrelationFraction = 1.1;
            testCase.verifyError(@()validateWaterRobustnessConfig(cfg),'MATLAB:notLessEqual');
            cfg = waterRobustnessConfig; cfg.processing.fourierOrder = 4;
            testCase.verifyError(@()validateWaterRobustnessConfig(cfg),'memsArray:AliasedFourierOrder');
            cfg = waterRobustnessConfig; cfg.scenarios(1).burstDuration_s = .1;
            testCase.verifyError(@()validateWaterRobustnessConfig(cfg),'memsArray:OverlappingBursts');
            cfg = waterRobustnessConfig; cfg.source.range_m = 100;
            testCase.verifyError(@()validateWaterRobustnessConfig(cfg),'memsArray:OutsideTank');
        end
        function directAnalyticFractionalDelay(testCase)
            cfg = waterRobustnessConfig; s = cfg.scenarios(1);
            g = createWaterRobustnessGeometry(cfg,"stacked-staggered");
            h = createWaterHardwareErrors(64,s,1);
            paths = createWaterAcousticPaths(cfg,g.sensorPositions_m,37,30,s);
            [z,info] = projectWaterBurst(cfg,paths,1000,.005,s,h);
            expected = sqrt(2)*paths.amplitudeRms_Pa.' ...
                .*exp(1i*2*pi*1000*(info.windowStart_s-paths.delay_s.'));
            testCase.verifyEqual(z,expected,AbsTol=1e-12);
            testCase.verifyTrue(info.windowBeforeFirstReflection);
        end
        function legacyWaterReferenceRemainsEquivalent(testCase)
            cfg = waterRobustnessConfig;
            legacy = waterHelixStudyConfig("main",8,.1);
            legacy.source.azimuths_deg = 37; legacy.source.elevations_deg = [-30,30];
            old = prepareScreeningCase(legacy,"stacked-staggered",64,1000);
            g = createWaterRobustnessGeometry(cfg,"stacked-staggered");
            testCase.verifyEqual(g.sensorPositions_m,old.geometry.sensorPositions_m,AbsTol=1e-14);
            s = cfg.scenarios(1); h = createWaterHardwareErrors(64,s,1);
            for d = 1:2
                paths = createWaterAcousticPaths(cfg,g.sensorPositions_m,37,legacy.source.elevations_deg(d),s);
                z = projectWaterBurst(cfg,paths,1000,.05,s,h);
                % Legacy linear interpolation introduces O((2*pi*f/fs)^2/8)
                % carrier error; normalize out common crop/carrier phase.
                testCase.verifyEqual(z/z(1),old.cleanCoefficients_Pa(:,d)/old.cleanCoefficients_Pa(1,d),AbsTol=4e-4);
            end
        end
        function echoCannotAffectEarlierSamples(testCase)
            cfg = waterRobustnessConfig; a = cfg.scenarios(3); b = cfg.scenarios(4);
            g = createWaterRobustnessGeometry(cfg,"stacked-staggered");
            h = createWaterHardwareErrors(64,a,2);
            pa = createWaterAcousticPaths(cfg,g.sensorPositions_m,37,0,a);
            pb = createWaterAcousticPaths(cfg,g.sensorPositions_m,37,0,b);
            [za,~,wa] = projectWaterBurst(cfg,pa,1000,.005,a,h);
            [zb,info,wb] = projectWaterBurst(cfg,pb,1000,.005,b,h);
            testCase.verifyEqual(za,zb); testCase.verifyEqual(wa,wb);
            testCase.verifyTrue(info.windowBeforeFirstReflection);
            cfg.observation.offsetAfterCenterArrival_s = .012;
            za = projectWaterBurst(cfg,pa,1000,.002,a,h);
            zb = projectWaterBurst(cfg,pb,1000,.002,b,h);
            testCase.verifyEqual(za,zeros(64,1)); testCase.verifyGreaterThan(norm(zb),1);
        end
        function burstSpacingAndZeroEcho(testCase)
            cfg = waterRobustnessConfig; s = cfg.scenarios(3);
            s.numBursts = 2; cfg.observation.offsetAfterCenterArrival_s = .0401;
            g = createWaterRobustnessGeometry(cfg,"stacked-staggered");
            h = createWaterHardwareErrors(64,s,2);
            paths = createWaterAcousticPaths(cfg,g.sensorPositions_m,37,0,s);
            z = projectWaterBurst(cfg,paths,1000,.002,s,h);
            testCase.verifyGreaterThan(norm(z),1);
            s.numBursts = 1;
            testCase.verifyEqual(projectWaterBurst(cfg,paths,1000,.002,s,h),zeros(64,1));
            cfg.observation.offsetAfterCenterArrival_s = .0001;
            s = cfg.scenarios(2); s.echoPressureRatio = 0;
            p = createWaterAcousticPaths(cfg,g.sensorPositions_m,37,0,s);
            testCase.verifyEqual(size(p.delay_s,1),1);
            testCase.verifyEqual(p.firstReflectionExtraDelay_s,Inf);
            a = projectWaterBurst(cfg,p,1000,.05,s,h);
            s.reflectionModel = "none";
            p = createWaterAcousticPaths(cfg,g.sensorPositions_m,37,0,s);
            testCase.verifyEqual(a,projectWaterBurst(cfg,p,1000,.05,s,h));
        end
        function tankImageDistancesAndPressureSign(testCase)
            cfg = waterRobustnessConfig; s = cfg.scenarios(5);
            paths = createWaterAcousticPaths(cfg,zeros(1,3),0,0,s);
            testCase.verifySize(paths.delay_s,[7,1]);
            testCase.verifyEqual(paths.delay_s(1),1/1480,AbsTol=1e-15);
            testCase.verifyEqual(paths.delay_s(7),sqrt(10)/1480,AbsTol=1e-15);
            testCase.verifyEqual(paths.amplitudeRms_Pa(7),-1/sqrt(10),AbsTol=1e-15);
            testCase.verifyGreaterThan(min(paths.delay_s(2:end)),paths.delay_s(1));
            cfg.tank.pressureReflectionCoefficients = zeros(1,6);
            paths = createWaterAcousticPaths(cfg,zeros(1,3),0,0,s);
            testCase.verifySize(paths.delay_s,[1,1]);
        end
        function knownChannelDelayAndGain(testCase)
            cfg = waterRobustnessConfig; s = cfg.scenarios(1);
            h = createWaterHardwareErrors(2,s,1);
            h.delay_s(2) = 2.3e-6; h.gain(2) = 2; h.phase_rad(2) = .03;
            paths = createWaterAcousticPaths(cfg,zeros(2,3),0,0,s);
            z = projectWaterBurst(cfg,paths,1000,.005,s,h);
            testCase.verifyEqual(z(2)/z(1),2*exp(1i*(.03-2*pi*1000*2.3e-6)),AbsTol=1e-12);
        end
        function nonintegerProjectionNoiseCovariance(testCase)
            cfg = waterRobustnessConfig; s = cfg.scenarios(1);
            cfg.sampling.sampleRate_Hz = 8000;
            m = 19; f = 730;
            covariance = waterProjectionCovariance(m,8000,f);
            stream = RandStream("mt19937ar",Seed=71);
            x = randn(stream,m,40000); q = exp(-1i*2*pi*f*(0:m-1)/8000);
            z = 2/m*q*(x-mean(x,1));
            actual = cov([real(z);imag(z)].');
            testCase.verifyEqual(actual,covariance,AbsTol=.003);
            h = createWaterHardwareErrors(1,s,1);
            a = drawWaterProjectedNoise(cfg,zeros(1,3),f,m/8000,s,h,1,40000,11);
            testCase.verifyEqual(cov([real(a);imag(a)].'),covariance,AbsTol=.003);
        end
        function noiseCorrelationAndPrivateRng(testCase)
            cfg = waterRobustnessConfig; cfg.noise.selfNoiseFraction = 0;
            s = cfg.scenarios(1); s.noiseCorrelationFraction = 1;
            h = createWaterHardwareErrors(4,s,9); state = rng;
            a = drawWaterProjectedNoise(cfg,zeros(4,3),1000,.005,s,h,1,50,18);
            testCase.verifyEqual(rng,state);
            testCase.verifyEqual(a,repmat(a(1,:),4,1),AbsTol=1e-14);
            s.noiseCorrelationModel = "diffuse";
            [~,c] = drawWaterProjectedNoise(cfg,[zeros(4,2),(0:3).'],1000,.005,s,h,1,50,18);
            testCase.verifyGreaterThan(min(eig(c)),-1e-12);
            testCase.verifyEqual(diag(c),ones(4,1),AbsTol=1e-14);
        end
        function processorMatchesExistingDelayAndSum(testCase)
            cfg = waterRobustnessConfig; g = createWaterRobustnessGeometry(cfg,"stacked-staggered");
            p = createWaterProcessingWeights(cfg,g,1000,"delay-and-sum");
            a = exp(1i*2*pi*1000/1480*g.sensorPositions_m*cfg.processing.grid.directionVectors(:,17));
            steering = createPlaneWaveSteering(g.sensorPositions_m,1000,1480,cfg.processing.grid.directionVectors);
            [stat,index] = scanKnownToneCoefficients(a,steering);
            [actual,idx] = max(abs(a.'*p.weights).^2/2,[],2);
            testCase.verifyEqual(actual,stat,AbsTol=1e-14); testCase.verifyEqual(idx,index);
            testCase.verifyEqual(p.whiteNoiseGain_dB,repmat(10*log10(64),1,size(steering,2)),AbsTol=1e-12);
        end
        function gradientDirectionAndValidity(testCase)
            cfg = waterRobustnessConfig; cfg.processing.gradientRidge = 1e-10;
            cfg.processing.grid = createDirectionGrid([37,127,217,307],[-30,30]);
            g = createWaterRobustnessGeometry(cfg,"stacked-staggered");
            p = createWaterProcessingWeights(cfg,g,1000,"differential-first-order");
            a = exp(1i*2*pi*1000/1480*g.sensorPositions_m*cfg.processing.grid.directionVectors);
            testCase.verifyEqual(diag(a.'*p.weights),ones(size(a,2),1),AbsTol=1e-12);
            [~,index] = max(abs(a.'*p.weights).^2,[],2);
            testCase.verifyEqual(index,(1:size(a,2)).'); testCase.verifyTrue(p.approximationValid);
            high = createWaterProcessingWeights(cfg,g,60000,"differential-first-order");
            testCase.verifyFalse(high.approximationValid);
        end
        function fullRingFourierBasisEqualsSensorScan(testCase)
            cfg = waterRobustnessConfig; cfg.array.sensorCount = 15; cfg.array.sensorsPerRing = 5;
            cfg.processing.fourierOrder = 2;
            g = createWaterRobustnessGeometry(cfg,"stacked-staggered");
            a = createWaterProcessingWeights(cfg,g,1000,"delay-and-sum");
            b = createWaterProcessingWeights(cfg,g,1000,"ring-fourier");
            testCase.verifyEqual(b.weights,a.weights,AbsTol=1e-13);
        end
        function angularModesHaveExpectedOrder(testCase)
            cfg = waterRobustnessConfig; g = createWaterRobustnessGeometry(cfg,"tapered-staggered");
            p = createWaterProcessingWeights(cfg,g,1000,"ring-fourier");
            synthetic = exp(1i*g.angle_deg*pi/180);
            modes = p.modeTransform*synthetic;
            testCase.verifyEqual(modes(p.modeOrders==1),ones(8,1),AbsTol=1e-14);
            testCase.verifyEqual(modes(p.modeOrders~=1),zeros(16,1),AbsTol=1e-14);
        end
        function runnerResumePairingAndConfigGuard(testCase)
            cfg = waterRobustnessConfig; cfg.array.sensorCount = 12; cfg.array.sensorsPerRing = 4;
            cfg.array.configurations = "stacked-staggered";
            cfg.scenarios = cfg.scenarios(1); cfg.observation.durations_s = .005;
            cfg.source.azimuths_deg = 37; cfg.source.elevations_deg = [-30,30];
            cfg.processing.grid = createDirectionGrid([37,127,217,307],[-30,30]);
            cfg.monteCarlo.numCalibrationH0 = 16; cfg.monteCarlo.numEvaluationH0 = 32;
            cfg.monteCarlo.numH1PerDirection = 4;
            folder = string(tempname); mkdir(folder);
            cleanup = onCleanup(@()rmdir(folder,'s'));
            a = runWaterRobustnessStudy(cfg,folder); b = runWaterRobustnessStudy(cfg,folder);
            testCase.verifyEqual(a.summary,b.summary);
            testCase.verifyEqual(height(a.summary),3); testCase.verifyEqual(height(a.pairedComparisons),2);
            saved = load(fullfile(folder,"checkpoints","block_00001.mat"),"block");
            t = saved.block.trials;
            for method = cfg.processing.methods
                testCase.verifyEqual(t.directionIndex(t.method==method),t.directionIndex(t.method=="delay-and-sum"));
            end
            testCase.verifyNotEqual(saved.block.calibrationSeed,saved.block.evaluationH0Seed);
            testCase.verifyTrue(isfile(fullfile(folder,"ring_mode_diagnostics.csv")));
            cfg.processing.gradientRidge = .002;
            testCase.verifyError(@()runWaterRobustnessStudy(cfg,folder),'memsArray:IncompatibleRobustnessPlan');
        end
        function polesRemainUndefined(testCase)
            e = calculateDirectionErrors(0,90,37,90);
            testCase.verifyTrue(isnan(e.azimuthError_deg)); testCase.verifyEqual(e.totalAngularError_deg,0,AbsTol=1e-12);
        end
    end
end
