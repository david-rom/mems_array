classdef TestWaterHelixStudy < matlab.unittest.TestCase
    methods (TestClassSetup)
        function paths(testCase)
            root = fileparts(fileparts(mfilename("fullpath")));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root,"src")));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root,"config")));
        end
    end
    methods (Test)
        function declaredMatrixAndUnchangedAir(testCase)
            air = expandedScreeningConfig("main");
            testCase.verifyEqual(air.environment.mediumName,"air");
            testCase.verifyEqual(air.environment.speedOfSound_mps,343);
            roots = [];
            for packing = [4,8]
                for group = ["main","stress"]
                    cfg = waterHelixStudyConfig(group,packing);
                    validateExpandedScreeningConfig(cfg);
                    testCase.verifyEqual(cfg.array.sensorCounts,[16,32,64]);
                    testCase.verifyEqual(cfg.comparison.numRings,cfg.array.sensorCounts/packing);
                    testCase.verifyEqual(cfg.environment.speedOfSound_mps,1480);
                    testCase.verifyEqual(cfg.environment.referencePressure_Pa,1e-6);
                    testCase.verifyEqual(cfg.geometryStudy.packingCount,packing);
                    roots(end+1) = cfg.random.seed; %#ok<AGROW>
                end
            end
            testCase.verifyEqual(numel(unique(roots)),4);
        end
        function allGeometryCountsEnvelopesAndAllocation(testCase)
            for packing = [4,8]
                cfg = waterHelixStudyConfig("main",packing);
                for n = cfg.array.sensorCounts
                    for id = cfg.comparison.configurations
                        g = createWaterHelixGeometry(cfg,id,n);
                        testCase.verifySize(g.sensorPositions_m,[n,3]);
                        testCase.verifyEqual(mean(g.sensorPositions_m,1),[0,0,0],AbsTol=1e-12);
                        testCase.verifyEqual(g.metrics.radialDiameter_m,.042926,AbsTol=1e-12);
                        testCase.verifyEqual(g.metrics.axialHeight_m,cfg.comparison.stackHeight_m,AbsTol=1e-12);
                        testCase.verifyGreaterThan(min(g.metrics.pairSpacings.distance_m),1e-12);
                        if startsWith(id,"stacked")
                            testCase.verifyEqual(g.ringCount,n/packing);
                            testCase.verifyEqual(g.layout.rings.sensorCount,repmat(packing,n/packing,1));
                            expected = zeros(n/packing,1);
                            if id=="stacked-staggered", expected = mod((0:n/packing-1).',2)*180/packing; end
                            testCase.verifyEqual(g.layout.rings.phase_deg,expected,AbsTol=1e-12);
                        else
                            strands = 1+(id=="double-helix");
                            testCase.verifyEqual(g.ringCount,0);
                            testCase.verifyEqual(g.strandCount,strands);
                            testCase.verifyTrue(isnan(g.sensorsPerRing));
                            testCase.verifyEqual(g.turnsPerStrand,(n/strands-1)/packing,AbsTol=1e-12);
                            testCase.verifyEqual(g.pitch_m*g.turnsPerStrand,cfg.comparison.stackHeight_m,AbsTol=1e-12);
                            for strand = 1:strands
                                a = g.layout.channels.unwrappedAngle_deg(g.layout.channels.strandIndex==strand);
                                testCase.verifyEqual(diff(a),repmat(360/packing,n/strands-1,1),AbsTol=1e-12);
                            end
                            if strands==2
                                half=n/2; a=g.sensorPositions_m(1:half,:); b=g.sensorPositions_m(half+1:end,:);
                                testCase.verifyEqual(b,[-a(:,1:2),a(:,3)],AbsTol=1e-12);
                            end
                        end
                    end
                end
            end
        end
        function approvedHeightSweep(testCase)
            roots=zeros(12,1); index=0;
            for height_m=[.06,.1,.15]
                for packing=[4,8]
                    for group=["main","stress"]
                        cfg=waterHelixStudyConfig(group,packing,height_m);
                        validateExpandedScreeningConfig(cfg);
                        index=index+1; roots(index)=cfg.random.seed;
                        g=createWaterHelixGeometry(cfg,"stacked-aligned",64);
                        testCase.verifyEqual(g.metrics.axialHeight_m,height_m,AbsTol=1e-12);
                        testCase.verifyEqual(g.axialLevelSeparation_m,height_m/(64/packing-1),AbsTol=1e-12);
                        testCase.verifyEqual(cfg.source.elevations_deg,[-75,-60,-30,0,30,60,75]);
                    end
                end
            end
            testCase.verifyEqual(numel(unique(roots)),12);
            testCase.verifyGreaterThan(min(diff(sort(roots))),10000);
        end
        function waterDelayAndWavelengthPhysics(testCase)
            positions = [0,0,0;.02,0,0;0,0,.03];
            t = (0:3999).'/192000; source = cos(2*pi*1000*t);
            [~,~,airDelays] = propagatePointSourceFreeField(t,source,[1,0,0],positions,343);
            [~,~,waterDelays] = propagatePointSourceFreeField(t,source,[1,0,0],positions,1480);
            testCase.verifyEqual(waterDelays,airDelays*343/1480,AbsTol=1e-14);
            cfg = smallConfig("main");
            context = prepareScreeningCase(cfg,"double-helix",16,1000);
            block = runProjectedScreeningBlock(cfg,context,-25,cfg.random.seed);
            testCase.verifyEqual(block.summary.wavelength_m,1.48,AbsTol=1e-14);
            testCase.verifyEqual(block.summary.minimumSpacingOverWavelength,block.summary.minimumSpacing_m/1.48,AbsTol=1e-14);
            testCase.verifyLessThan(block.summary.maxPowerReconciliationResidual_Pa2,1e-10);
        end
        function knownWaterPlaneWaveDirection(testCase)
            cfg = waterHelixStudyConfig("main",8);
            grid = createDirectionGrid(0:30:330,[-30,0,30]);
            for id = ["single-helix","double-helix"]
                g = createWaterHelixGeometry(cfg,id,32);
                direction = [cosd(30)*cosd(60);cosd(30)*sind(60);sind(30)];
                coeff = exp(1i*2*pi*1000/1480*g.sensorPositions_m*direction);
                steering = createPlaneWaveSteering(g.sensorPositions_m,1000,1480,grid.directionVectors);
                [~,index] = scanKnownToneCoefficients(coeff,steering);
                testCase.verifyEqual([grid.azimuths_deg(index),grid.elevations_deg(index)],[60,30]);
            end
        end
        function axisRateDenominatorsAndPoles(testCase)
            cfg = waterHelixStudyConfig;
            g = createWaterHelixGeometry(cfg,"single-helix",16);
            block.summary = table();
            block.trials = table(["H1";"H1";"H1";"H0"],[true;true;false;true], ...
                [1;1;1;NaN],[0;0;0;NaN],[359;20;1;NaN],[0;0;90;NaN], ...
                VariableNames=["hypothesis","detected","trueAzimuth_deg","trueElevation_deg","estimatedAzimuth_deg","estimatedElevation_deg"]);
            block.directionSummary = table(1,0,VariableNames=["trueAzimuth_deg","trueElevation_deg"]);
            result = addWaterLocalizationMetrics(block,cfg,g);
            testCase.verifyEqual(result.summary.withinBothAxisProbability,1/3,AbsTol=1e-14);
            testCase.verifyEqual(result.summary.jointDetectionLocalizationProbability,1/3,AbsTol=1e-14);
            testCase.verifyEqual(result.summary.detectedOnlyWithinBothProbability,.5,AbsTol=1e-14);
            testCase.verifyEqual(result.summary.axisUndefinedH1Count,1);
            block.trials.detected(:)=false;
            result=addWaterLocalizationMetrics(block,cfg,g);
            testCase.verifyTrue(isnan(result.summary.detectedOnlyWithinBothProbability));
            testCase.verifyEqual(result.summary.jointDetectionLocalizationProbability,0);
        end
        function rejectInvalidGeometryAndMedium(testCase)
            cfg = waterHelixStudyConfig;
            testCase.verifyError(@()createWaterHelixGeometry(cfg,"single-helix",18),"memsArray:InvalidWaterPacking");
            cfg.geometryStudy.packingCount=6;
            testCase.verifyError(@()validateExpandedScreeningConfig(cfg),"memsArray:InvalidWaterPacking");
            cfg=waterHelixStudyConfig; cfg.environment.mediumName="air";
            testCase.verifyError(@()validateExpandedScreeningConfig(cfg),"memsArray:InvalidWaterMedium");
        end
        function reproducibleCheckpointAndIndependentSeeds(testCase)
            folder = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            profiles = {smallConfig("main"),smallConfig("stress")};
            state=rng;
            a=runExpandedScreeningStudy(string(folder.Folder),profiles);
            b=runExpandedScreeningStudy(string(folder.Folder),profiles);
            testCase.verifyEqual(rng,state);
            testCase.verifyEqual(a.main,b.main); testCase.verifyEqual(a.stress,b.stress);
            testCase.verifyEqual(height(a.main),4);
            testCase.verifyEqual(height(a.stress),4);
            g=readtable(fullfile(folder.Folder,"geometry_summary.csv"));
            testCase.verifyEqual(g.ringCount,[4;4;0;0]);
            testCase.verifyTrue(all(a.main.packingCount==4));
            testCase.verifyTrue(all(a.main.jointDetectionLocalizationProbability<=a.main.withinBothAxisProbability));
            testCase.verifyTrue(all(a.main.jointDetectionLocalizationProbability<=a.main.detectionProbability));
            profiles{1}.geometryStudy.packingCount=8;
            testCase.verifyError(@()runExpandedScreeningStudy(string(folder.Folder),profiles),"memsArray:UnmatchedScreeningProfiles");
        end
    end
end
function cfg=smallConfig(group)
cfg=waterHelixStudyConfig(group,4);
cfg.array.sensorCounts=16; cfg.signal.frequencies_Hz=1000;
cfg.source.azimuths_deg=37; cfg.source.elevations_deg=[-30,30];
cfg.detectors.directionGrid=createDirectionGrid(0:30:330,[-30,0,30]);
cfg.monteCarlo.numCalibrationH0Trials=12; cfg.monteCarlo.numEvaluationH0Trials=12;
cfg.monteCarlo.numH1TrialsPerDirection=3; cfg.output.writeFigures=false;
if group=="main", cfg.noise.inputSNR_dB=-25; else, cfg.noise.inputSNR_dB=-35; end
end
