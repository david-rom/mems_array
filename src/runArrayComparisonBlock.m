function block = runArrayComparisonBlock(cfg, identity, directions, firstSeed, stride, callbacks)
%RUNARRAYCOMPARISONBLOCK One geometry/count/frequency/SNR checkpoint unit.
%   H0 is calibrated/evaluated once per block and shared across direction
%   summaries. H1 trials at each direction have distinct private seeds.
arguments
    cfg (1,1) struct
    identity table
    directions (1,1) struct
    firstSeed (1,1) double {mustBeInteger, mustBeNonnegative}
    stride (1,1) double {mustBeInteger, mustBePositive}
    callbacks (1,1) struct = struct()
end
if height(identity)~=1
    error("memsArray:InvalidComparisonBlockIdentity","Expected one condition row.");
end
timer = tic;
if ~ismember("ringCount",string(identity.Properties.VariableNames))
    geometry = createComparisonGeometry(cfg,identity.configurationId,identity.sensorCount);
    identity.ringCount=geometry.ringCount;
else
    geometry = createComparisonGeometry(cfg,identity.configurationId,identity.sensorCount,identity.ringCount);
end
positions = geometry.sensorPositions_m;
frequency_Hz = identity.frequency_Hz;
localizationFrequency_Hz = NaN;
if isfield(cfg,"localization") && cfg.localization.frequencySelection=="target"
    localizationFrequency_Hz = frequency_Hz;
end
duration_s = max(cfg.signal.observationDuration_s,cfg.signal.minimumCycles/frequency_Hz);
numSamples = round(duration_s*cfg.sampling.sampleRate_Hz);
numDirections = numel(directions.azimuths_deg);
numCalibration = cfg.monteCarlo.numCalibrationH0Trials;
numH0 = cfg.monteCarlo.numEvaluationH0Trials;
numH1 = cfg.monteCarlo.numH1TrialsPerDirection*numDirections;
numDetectors = numel(cfg.detectors.types);
calibration = zeros(numCalibration,numDetectors);
calibrationSeeds = firstSeed+(1:numCalibration).';
thresholds = NaN(1,numDetectors);
numRows = (numH0+numH1)*numDetectors;
trials = table(repmat("",numRows,1),repmat("",numRows,1),zeros(numRows,1),zeros(numRows,1),...
    NaN(numRows,1),NaN(numRows,1),NaN(numRows,1),NaN(numRows,1),NaN(numRows,1),...
    NaN(numRows,1),NaN(numRows,1),NaN(numRows,1),NaN(numRows,1),NaN(numRows,1),...
    false(numRows,1),zeros(numRows,1),NaN(numRows,1),NaN(numRows,1),NaN(numRows,1),...
    VariableNames=["hypothesis","detectorType","randomSeed","trialIndex",...
    "trueAzimuth_deg","trueElevation_deg","estimatedAzimuth_deg","estimatedElevation_deg",...
    "azimuthError_deg","verticalError_deg","signedVerticalError_deg","totalAngularError_deg",...
    "mirrorEquivalentError_deg","statistic_Pa2","detected","detectorRuntime_s",...
    "outputSNR_dB","gainVsReferenceSameBandwidth_dB","gainVsUnsteeredTarget_dB"]);
powerRows = cell(numH1,1);
trials.estimatedFrequency_Hz = NaN(numRows,1);
selectedProcessing = cell(numH1,1);
clean = cell(numDirections,1);
localizationRuntime_s = zeros(numH1,1);
noiseRms_Pa = cfg.signal.amplitudeRmsAt1m_Pa/10^(identity.inputSNR_dB/20);
for observationIdx = 1:(numCalibration+numH0+numH1)
    notifyArrayComparisonProgress(callbacks,struct(phase="observations",...
        withinBlockFraction=(observationIdx-1)/(numCalibration+numH0+numH1),...
        message="Observation "+observationIdx+" of "+(numCalibration+numH0+numH1)));
    h1Idx = observationIdx-numCalibration-numH0;
    isCalibration = observationIdx<=numCalibration;
    isH1 = h1Idx>0;
    az = NaN; el = NaN; estimatedAz = NaN; estimatedEl = NaN;
    if isCalibration
        seed = calibrationSeeds(observationIdx); trialIndex = observationIdx;
    elseif ~isH1
        trialIndex = observationIdx-numCalibration;
        seed = firstSeed+stride+trialIndex;
    else
        seed = firstSeed+2*stride+h1Idx;
        directionIdx = floor((h1Idx-1)/cfg.monteCarlo.numH1TrialsPerDirection)+1;
        trialIndex = mod(h1Idx-1,cfg.monteCarlo.numH1TrialsPerDirection)+1;
        az = directions.azimuths_deg(directionIdx); el = directions.elevations_deg(directionIdx);
        if isempty(clean{directionIdx})
            clean{directionIdx} = createCleanPressure(cfg,positions,frequency_Hz,duration_s,az,el);
        end
    end
    if isH1
        signal = clean{directionIdx};
        [pressure,noise] = generateDetectionObservation(signal,noiseRms_Pa,"H1",seed,cfg.noise.model);
        localizationTimer = tic;
        [estimatedAz,estimatedEl,~,estimatedFrequency] = estimateDirectionDelayAndSum(positions,pressure,...
            cfg.sampling.sampleRate_Hz,cfg.environment.speedOfSound_mps,cfg.detectors.directionGrid,localizationFrequency_Hz);
        errors = calculateDirectionErrors(estimatedAz,estimatedEl,az,el);
        localizationRuntime_s(h1Idx) = toc(localizationTimer);
    else
        pressure = generateDetectionObservation(zeros(numSamples,identity.sensorCount),noiseRms_Pa,"H0",seed,cfg.noise.model);
    end
    for detectorIdx = 1:numDetectors
        detector = cfg.detectors.types(detectorIdx);
        detectorTimer = tic;
        [statistic,processing] = evaluateDirectionalDetectionStatistic(detector,pressure,...
            cfg.sampling.sampleRate_Hz,frequency_Hz,positions,cfg.environment.speedOfSound_mps,cfg.detectors.directionGrid);
        runtime_s = toc(detectorTimer);
        if isCalibration
            calibration(observationIdx,detectorIdx) = statistic;
        else
            row = (observationIdx-numCalibration-1)*numDetectors+detectorIdx;
            trials.hypothesis(row) = "H0";
            trials.detectorType(row) = detector;
            trials.randomSeed(row) = seed; trials.trialIndex(row) = trialIndex;
            trials.statistic_Pa2(row) = statistic;
            trials.detected(row) = statistic>thresholds(detectorIdx);
            trials.detectorRuntime_s(row) = runtime_s;
            if isH1
                trials.hypothesis(row) = "H1";
                trials.trueAzimuth_deg(row) = az; trials.trueElevation_deg(row) = el;
                trials.estimatedAzimuth_deg(row) = estimatedAz; trials.estimatedElevation_deg(row) = estimatedEl;
                trials.estimatedFrequency_Hz(row) = estimatedFrequency;
                for name = string(fieldnames(errors)).'
                    trials.(name)(row) = errors.(name);
                end
                if detector=="beamformed-target-bin", beamProcessing = processing; end
            end
        end
    end
    if observationIdx==numCalibration
        for d=1:numDetectors
            thresholds(d) = calculateDetectionThresholds(calibration(:,d),cfg.analysis.falseAlarmProbability);
        end
    end
    if isH1
        observation = createPressureObservation(signal,noise,cfg.sampling.sampleRate_Hz,positions,...
            struct(origin="synthetic",hypothesis="H1",randomSeed=seed));
        [power,selection] = measureObservationPower(observation,frequency_Hz,...
            cfg.environment.speedOfSound_mps,cfg.detectors.directionGrid.azimuths_deg,...
            cfg.powerAccounting.referenceMicrophone,beamProcessing);
        context = table(seed,trialIndex,az,el,VariableNames=["randomSeed","trialIndex","trueAzimuth_deg","trueElevation_deg"]);
        powerRows{h1Idx} = [repmat(context,height(power),1),power];
        selectedProcessing{h1Idx} = selection;
        for d=1:numDetectors
            row = (numH0+h1Idx-1)*numDetectors+d;
            if cfg.detectors.types(d)=="multichannel-energy"
                snr = calculatePowerSnr(mean(signal.^2,"all"),mean(noise.^2,"all"));
                ref = cfg.powerAccounting.referenceMicrophone;
                reference = calculatePowerSnr(mean(signal(:,ref).^2),mean(noise(:,ref).^2));
                trials.outputSNR_dB(row) = snr;
                trials.gainVsReferenceSameBandwidth_dB(row) = snr-reference;
            else
                method = "unsteered-target";
                if cfg.detectors.types(d)=="beamformed-target-bin", method = "beamformed-target"; end
                selected = power(power.method==method,:);
                trials.outputSNR_dB(row) = selected.snr_dB;
                trials.gainVsReferenceSameBandwidth_dB(row) = selected.gainVsReferenceSameBandwidth_dB;
                trials.gainVsUnsteeredTarget_dB(row) = selected.gainVsUnsteeredTarget_dB;
            end
        end
    end
end
trials.trueZenith_deg = 90-trials.trueElevation_deg;
trials.estimatedZenith_deg = 90-trials.estimatedElevation_deg;
trials.planarElevationSignAmbiguous = repmat(geometry.planarElevationSignAmbiguous,numRows,1);
block.identity = identity;
block.geometry = geometry;
block.trials = [repmat(identity,numRows,1),trials];
block.powerTrials = vertcat(powerRows{:});
block.powerTrials = [repmat(identity,height(block.powerTrials),1),block.powerTrials];
block.selectedProcessing = selectedProcessing;
block.calibrationTrials = table();
for d=1:numDetectors
    rows = table(repmat(cfg.detectors.types(d),numCalibration,1),calibrationSeeds,calibration(:,d),...
        VariableNames=["detectorType","randomSeed","statistic_Pa2"]);
    block.calibrationTrials = [block.calibrationTrials;repmat(identity,numCalibration,1),rows];
end
block.thresholds = table(cfg.detectors.types.',thresholds.',VariableNames=["detectorType","threshold_Pa2"]);
block.localisationRuntime_s = sum(localizationRuntime_s);
block.observationDuration_s = duration_s;
block.wavelength_m = cfg.environment.speedOfSound_mps/frequency_Hz;
block.minimumSpacing_m = min(geometry.metrics.pairSpacings.distance_m);
block.runtime_s = toc(timer);
block.summary = summarizeArrayComparisonBlock(block,cfg.analysis.confidenceLevel,cfg.analysis.falseAlarmProbability);
end

function pressure = createCleanPressure(cfg,positions,frequency_Hz,duration_s,az,el)
extent_m = max(sqrt(sum(positions.^2,2)));
travel_s = (cfg.source.range_m+extent_m)/cfg.environment.speedOfSound_mps;
[time,source] = generateNarrowbandSource(cfg.sampling.sampleRate_Hz,frequency_Hz,...
    duration_s+travel_s+2/cfg.sampling.sampleRate_Hz,sqrt(2)*cfg.signal.amplitudeRmsAt1m_Pa,cfg.signal.phase_rad);
sourcePosition = sourcePositionFromAngles(cfg.source.range_m,az,el);
[received,~,delays] = propagatePointSourceFreeField(time,source,sourcePosition,positions,cfg.environment.speedOfSound_mps);
first = ceil(max(delays)*cfg.sampling.sampleRate_Hz)+1;
pressure = received(first:first+round(duration_s*cfg.sampling.sampleRate_Hz)-1,:);
end
