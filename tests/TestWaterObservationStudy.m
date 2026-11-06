classdef TestWaterObservationStudy < matlab.unittest.TestCase
 methods (TestClassSetup)
  function paths(testCase)
   root=fileparts(fileparts(mfilename("fullpath")));
   testCase.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root,"src")));
   testCase.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root,"config")));
  end
 end
 methods (Test)
  function settingsAndSeeds(testCase)
   seeds=[];
   for t=[.05,.1,.25,.5,1,2]
    for h=[.06,.1,.15]
     for p=[4,8,16,32]
      for group=["main","stress"]
       cfg=waterObservationStudyConfig(group,p,h,t);validateExpandedScreeningConfig(cfg);
       testCase.verifyEqual(cfg.signal.frequencies_Hz,1000);
       testCase.verifyEqual(cfg.signal.observationDuration_s,t);
       seeds(end+1)=cfg.random.seed; %#ok<AGROW>
      end
     end
    end
   end
   testCase.verifyEqual(numel(unique(seeds)),144);
   testCase.verifyGreaterThan(min(diff(sort(seeds))),10000);
  end
  function stationaryCoefficientsMatchActualLongWaveforms(testCase)
   for t=[.05,.1,.25,.5,1,2]
    cfg=waterObservationStudyConfig("main",8,.1,t);
    cfg.source.azimuths_deg=37;cfg.source.elevations_deg=[-60,30];
    fast=prepareWaterDurationCase(cfg,"single-helix",16);
    actual=prepareScreeningCase(cfg,"single-helix",16,1000);
    testCase.verifyEqual(fast.numSamples,actual.numSamples);
    testCase.verifyEqual(fast.cleanCoefficients_Pa,actual.cleanCoefficients_Pa,AbsTol=1e-10);
   end
  end
  function tenTimesDurationMatchesTenDbMoreInputSnr(testCase)
   cfg=waterObservationStudyConfig("main",16,.1,.1);
   cfg.source.azimuths_deg=37;cfg.source.elevations_deg=[-30,30];
   cfg.detectors.directionGrid=createDirectionGrid(0:30:330,[-30,0,30]);
   cfg.monteCarlo.numCalibrationH0Trials=16;cfg.monteCarlo.numEvaluationH0Trials=16;cfg.monteCarlo.numH1TrialsPerDirection=4;
   short=prepareWaterDurationCase(cfg,"stacked-staggered",32);
   longCfg=cfg;longCfg.signal.observationDuration_s=.1*10;
   long=prepareWaterDurationCase(longCfg,"stacked-staggered",32);
   a=runProjectedScreeningBlock(cfg,short,-15,cfg.random.seed);
   b=runProjectedScreeningBlock(longCfg,long,-25,cfg.random.seed);
   testCase.verifyEqual(a.trials.statistic_Pa2,b.trials.statistic_Pa2,AbsTol=1e-11);
   testCase.verifyEqual(a.trials.detected,b.trials.detected);
   testCase.verifyEqual(a.trials.totalAngularError_deg,b.trials.totalAngularError_deg);
  end
 end
end
