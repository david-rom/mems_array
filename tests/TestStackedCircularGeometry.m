classdef TestStackedCircularGeometry < matlab.unittest.TestCase
    % Analytical geometry/crop checks, not scientific performance targets.
    methods (TestClassSetup)
        function paths(testCase)
            root=fileparts(fileparts(mfilename("fullpath")));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root,"src")));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root,"config")));
        end
    end
    methods (Test)
        function unevenAllocationCentersCentroidAndPreservesSpan(testCase)
            cfg=stackedCircularArrayConfig(); o=cfg.stackedCircular;
            o.numRings=3; o.axialSeparation_m=0.02;
            [positions,layout]=generateStackedCircularArray(10,o);
            testCase.verifySize(positions,[10,3]);
            testCase.verifyEqual(layout.rings.sensorCount,[4;3;3]);
            testCase.verifyEqual(layout.channels.ringIndex,[ones(4,1);2*ones(3,1);3*ones(3,1)]);
            testCase.verifyEqual(mean(positions,1),zeros(1,3),AbsTol=1e-14);
            testCase.verifyEqual(layout.rings.z_m,[-0.018;0.002;0.022],AbsTol=1e-14);
            testCase.verifyEqual(hypot(positions(:,1),positions(:,2)),o.ringRadius_m*ones(10,1),AbsTol=1e-14);
            testCase.verifyEqual(size(unique(positions,"rows"),1),10);
        end
        function heightAndSeparationAreEquivalent(testCase)
            cfg=stackedCircularArrayConfig(); o=cfg.stackedCircular;
            o.numRings=3; o.axialSeparation_m=0.02;
            first=generateStackedCircularArray(12,o);
            o.axialSeparation_m=[]; o.totalHeight_m=0.04;
            second=generateStackedCircularArray(12,o);
            testCase.verifyEqual(first,second);
            o.axialSeparation_m=0.02;
            testCase.verifyError(@()generateStackedCircularArray(12,o),"memsArray:AmbiguousStackedHeight");
        end
        function channelOrderAndAngularOffsetsAreExplicit(testCase)
            cfg=stackedCircularArrayConfig(); o=cfg.stackedCircular;
            o.arrangement="aligned"; o.angularOffset_deg=12;
            [~,a]=generateStackedCircularArray(16,o);
            testCase.verifyEqual(a.rings.phase_deg,[0;12]);
            o.arrangement="staggered";
            [positions,b]=generateStackedCircularArray(16,o);
            testCase.verifyEqual(b.rings.phase_deg,[0;34.5]);
            testCase.verifyEqual(b.channels.indexInRing,repmat((1:8).',2,1));
            testCase.verifyEqual(positions(1,1:2),[o.ringRadius_m,0],AbsTol=1e-14);
            testCase.verifyEqual(positions(9,1:2),o.ringRadius_m*[cosd(34.5),sind(34.5)],AbsTol=1e-14);
        end
        function cylinderLimitsDoNotReplacePairwiseAperture(testCase)
            cfg=stackedCircularArrayConfig(); cfg.stackedCircular.arrangement="aligned";
            cfg.stackedCircular.ringRadius_m=0.02;
            cfg.cylindricalConstraints.maxRadialDiameter_m=0.04;
            [positions,g]=generateConfiguredArrayGeometry(cfg,8,"stacked-circular");
            testCase.verifyEqual(g.metrics.radialDiameter_m,0.04,AbsTol=1e-14);
            testCase.verifyEqual(g.metrics.axialHeight_m,0.03,AbsTol=1e-14);
            testCase.verifyEqual(g.metrics.maximumPairwiseSeparation_m,0.05,AbsTol=1e-14);
            testCase.verifyError(@()validateArrayDiameter(positions,0.04),"memsArray:ArrayDiameterExceeded");
            limits=cfg.cylindricalConstraints; limits.maxRadialDiameter_m=0.039;
            testCase.verifyError(@()validateCylindricalConstraints(positions,limits),"memsArray:RadialDiameterExceeded");
            limits=cfg.cylindricalConstraints; limits.maxAxialHeight_m=0.029;
            testCase.verifyError(@()validateCylindricalConstraints(positions,limits),"memsArray:AxialHeightExceeded");
            limits=cfg.cylindricalConstraints; limits.maxPairwiseSeparation_m=0.049;
            testCase.verifyError(@()validateCylindricalConstraints(positions,limits),"memsArray:ArrayDiameterExceeded");
        end
        function alignedAndStaggeredZeroHeightLimits(testCase)
            cfg=stackedCircularArrayConfig(); o=cfg.stackedCircular;
            o.axialSeparation_m=0; o.arrangement="aligned";
            testCase.verifyError(@()generateStackedCircularArray(8,o),"memsArray:CoincidentStackedSensors");
            o.arrangement="staggered";
            positions=generateStackedCircularArray(8,o);
            expected=generateUniformCircularArray(8,2*o.ringRadius_m);
            actualAngles=mod(atan2(positions(:,2),positions(:,1)),2*pi);
            [~,order]=sort(actualAngles);
            % Floating-point recentering can move the nominal zero angle below
            % zero; compare sets by nearest physical coordinate instead.
            for i=1:8
                distance=sqrt(sum((positions(order,:)-expected(i,:)).^2,2));
                testCase.verifyLessThan(min(distance),1e-14);
            end
            testCase.verifyEqual(positions(:,3),zeros(8,1));
        end
        function singleRingRecoversPlanarCircle(testCase)
            cfg=stackedCircularArrayConfig(); o=cfg.stackedCircular;
            o.numRings=1; o.totalHeight_m=0; o.axialSeparation_m=[];
            positions=generateStackedCircularArray(7,o);
            testCase.verifyEqual(positions,generateUniformCircularArray(7,2*o.ringRadius_m),AbsTol=1e-14);
            o.totalHeight_m=0.1;
            testCase.verifyError(@()generateStackedCircularArray(7,o),"memsArray:SingleRingHeight");
        end
        function zeroRadiusRecoversAxialLineAndSingleSensor(testCase)
            cfg=stackedCircularArrayConfig(); o=cfg.stackedCircular;
            o.numRings=3; o.ringRadius_m=0; o.axialSeparation_m=0.02;
            positions=generateStackedCircularArray(3,o);
            testCase.verifyEqual(positions,[0,0,-0.02;0,0,0;0,0,0.02],AbsTol=1e-14);
            testCase.verifyError(@()generateStackedCircularArray(6,o),"memsArray:CoincidentStackedSensors");
            o.numRings=1; o.axialSeparation_m=0;
            testCase.verifyEqual(generateStackedCircularArray(1,o),zeros(1,3));
            metrics=calculateGeometryMetrics(zeros(1,3));
            testCase.verifyEqual(metrics.maximumPairwiseSeparation_m,0);
            testCase.verifyEqual(metrics.spacingSummary.count,zeros(6,1));
        end
        function singletonPositiveRadiusRingIsRejected(testCase)
            cfg=stackedCircularArrayConfig(); o=cfg.stackedCircular; o.numRings=3;
            testCase.verifyError(@()generateStackedCircularArray(5,o),"memsArray:InsufficientStackedRingSensors");
        end
        function spacingDistributionsMatchSquareStack(testCase)
            cfg=stackedCircularArrayConfig(); o=cfg.stackedCircular;
            o.ringRadius_m=0.02; o.arrangement="aligned";
            [positions,layout]=generateStackedCircularArray(8,o);
            metrics=calculateGeometryMetrics(positions,layout.channels.ringIndex);
            testCase.verifyEqual(height(metrics.pairSpacings),28);
            testCase.verifyEqual(metrics.spacingSummary.count,[28;8;12;16;16;8]);
            testCase.verifyEqual(metrics.nearestNeighbors.distance_m,sqrt(2)*0.02*ones(8,1),AbsTol=1e-14);
            cross=metrics.pairSpacings.distance_m(metrics.pairSpacings.betweenRings);
            testCase.verifyEqual(min(cross),0.03,AbsTol=1e-14);
            testCase.verifyEqual(max(cross),0.05,AbsTol=1e-14);
        end
        function legacyGeometriesRemainExactlyTheSame(testCase)
            array.maxDiameter_m=0.042926;
            for shape=["linear","circular","multiple-ring"]
                for count=[4,8,16,32,64]
                    old=generateArrayGeometry(shape,count,array.maxDiameter_m);
                    current=generateConfiguredArrayGeometry(array,count,shape);
                    testCase.verifyEqual(current,old);
                    testCase.verifyEqual(current(:,3),zeros(count,1));
                end
            end
        end
        function tallStackUsesThreeDimensionalPropagationBound(testCase)
            cfg=detectionStudyConfig(); a=stackedCircularArrayConfig();
            cfg.array.shapes="stacked-circular"; cfg.array.sensorCounts=4;
            cfg.array.stackedCircular=a.stackedCircular;
            cfg.array.cylindricalConstraints=a.cylindricalConstraints;
            cfg.array.stackedCircular.axialSeparation_m=2;
            cfg.array.cylindricalConstraints.maxAxialHeight_m=2;
            cfg.signal.observationDuration_s=0.002;
            cfg.noise.inputSNR_dB=-20;
            cfg.monteCarlo.numCalibrationH0Trials=4;
            cfg.monteCarlo.numEvaluationH0Trials=4;
            cfg.monteCarlo.numH1TrialsPerCondition=4;
            cfg.detectors.candidateAzimuths_deg=0:30:330;
            results=runDetectionStudy(cfg);
            testCase.verifyEqual(results.geometry{1}.metrics.axialHeight_m,2,AbsTol=1e-14);
            testCase.verifyTrue(all(isfinite(results.trials.statistic_Pa2)));
            testCase.verifyTrue(all(contains(results.summary.processingModel,"azimuth-only")));
            testCase.verifyTrue(all(contains(results.powerAccounting.trials.processingModel,"azimuth-only")));
            horizontal=[cosd(0:30:330);sind(0:30:330);zeros(1,12)];
            positions=results.geometry{1}.sensorPositions_m;
            projected=positions; projected(:,3)=0;
            testCase.verifyEqual(createPlaneWaveSteering(positions,1e4,343,horizontal), ...
                createPlaneWaveSteering(projected,1e4,343,horizontal));
        end
    end
end
