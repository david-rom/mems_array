classdef TestWaterPacking16 < matlab.unittest.TestCase
    methods (TestClassSetup)
        function paths(testCase)
            root=fileparts(fileparts(mfilename("fullpath")));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root,"src")));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root,"config")));
        end
    end
    methods (Test)
        function validSixteenPackingAndExcludedSingleRing(testCase)
            for height_m=[.06,.1,.15]
                cfg=waterHelixStudyConfig("main",16,height_m);
                validateExpandedScreeningConfig(cfg);
                testCase.verifyEqual(cfg.array.sensorCounts,[32,64]);
                testCase.verifyEqual(cfg.comparison.numRings,[2,4]);
                for n=cfg.array.sensorCounts
                    for id=cfg.comparison.configurations
                        g=createWaterHelixGeometry(cfg,id,n);
                        testCase.verifySize(g.sensorPositions_m,[n,3]);
                        testCase.verifyEqual(g.metrics.axialHeight_m,height_m,AbsTol=1e-12);
                        testCase.verifyEqual(g.metrics.radialDiameter_m,.042926,AbsTol=1e-12);
                        if startsWith(id,"stacked")
                            testCase.verifyEqual(g.layout.rings.sensorCount,repmat(16,n/16,1));
                        else
                            testCase.verifyEqual(g.samplesPerTurnPerStrand,16);
                        end
                    end
                end
                testCase.verifyError(@()createWaterHelixGeometry(cfg,"stacked-aligned",16),"memsArray:InvalidWaterPacking");
            end
        end
        function thirtyTwoPackingAtMatchedTotal(testCase)
            for height_m=[.06,.1,.15]
                cfg=waterHelixStudyConfig("main",32,height_m);
                validateExpandedScreeningConfig(cfg);
                testCase.verifyEqual(cfg.array.sensorCounts,64);
                testCase.verifyEqual(cfg.comparison.numRings,2);
                for id=cfg.comparison.configurations
                    g=createWaterHelixGeometry(cfg,id,64);
                    testCase.verifySize(g.sensorPositions_m,[64,3]);
                    if startsWith(id,"stacked")
                        testCase.verifyEqual(g.layout.rings.sensorCount,[32;32]);
                    else
                        testCase.verifyEqual(g.samplesPerTurnPerStrand,32);
                    end
                end
                testCase.verifyError(@()createWaterHelixGeometry(cfg,"stacked-aligned",32),"memsArray:InvalidWaterPacking");
            end
        end
        function oldSeedsAndCoordinatesUnchanged(testCase)
            roots=zeros(24,1);index=0;
            for height_m=[.06,.1,.15]
                for packing=[4,8,16,32]
                    for group=["main","stress"]
                        cfg=waterHelixStudyConfig(group,packing,height_m);
                        index=index+1;roots(index)=cfg.random.seed;
                        if packing<16
                            expected=201200000+10000000*(packing==8)+100000000*(group=="stress")+10000*round(1000*height_m);
                            testCase.verifyEqual(cfg.random.seed,expected);
                        end
                    end
                    if packing<16
                        cfg=waterHelixStudyConfig("main",packing,height_m);
                        g=createWaterHelixGeometry(cfg,"single-helix",32);
                        angle=(0:31).'*360/packing;
                        expected=[.042926/2*cosd(angle),.042926/2*sind(angle),linspace(-height_m/2,height_m/2,32).'];
                        testCase.verifyEqual(g.sensorPositions_m,expected,AbsTol=1e-12);
                    end
                end
            end
            testCase.verifyEqual(numel(unique(roots)),24);
            testCase.verifyGreaterThan(min(diff(sort(roots))),10000);
        end
        function packingSixteenProjectedPowerAndRates(testCase)
            cfg=waterHelixStudyConfig("main",16,.1);
            cfg.signal.frequencies_Hz=1000; cfg.source.azimuths_deg=37;
            cfg.source.elevations_deg=[-30,30];
            cfg.detectors.directionGrid=createDirectionGrid(0:30:330,[-30,0,30]);
            cfg.monteCarlo.numCalibrationH0Trials=12;cfg.monteCarlo.numEvaluationH0Trials=12;
            cfg.monteCarlo.numH1TrialsPerDirection=3;
            for id=cfg.comparison.configurations
                context=prepareScreeningCase(cfg,id,32,1000);
                block=runProjectedScreeningBlock(cfg,context,-25,cfg.random.seed);
                testCase.verifyEqual(block.summary.packingCount,16);
                testCase.verifyLessThan(block.summary.maxPowerReconciliationResidual_Pa2,1e-10);
                testCase.verifyLessThanOrEqual(block.summary.jointDetectionLocalizationProbability,block.summary.withinBothAxisProbability);
            end
        end
    end
end
