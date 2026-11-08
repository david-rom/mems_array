function block = runWaterRobustnessBlock(cfg, geometry, frequency_Hz, duration_s, inputSNR_dB, scenario, realization, seed)
%RUNWATERROBUSTNESSBLOCK Paired algorithms, separate H0 calibration/evaluation.
% SNR: source-reference RMS at 1 m / total pre-response full-band channel
% noise RMS. It is not received narrowband SNR, SPL sensitivity or range.
% Hardware is fixed within a realization; Wilson bounds are conditional on
% that hardware and prescribed directions, not a population of real devices.
arguments
    cfg (1,1) struct
    geometry (1,1) struct
    frequency_Hz (1,1) double {mustBeFinite,mustBePositive}
    duration_s (1,1) double {mustBeFinite,mustBePositive}
    inputSNR_dB (1,1) double {mustBeFinite}
    scenario (1,1) struct
    realization (1,1) double {mustBeInteger,mustBePositive}
    seed (1,1) double {mustBeInteger,mustBeNonnegative}
end
directions = createDirectionGrid(cfg.source.azimuths_deg,cfg.source.elevations_deg);
nDirections = numel(directions.azimuths_deg);
hardware = createWaterHardwareErrors(geometry.sensorCount,scenario,cfg.random.seed+200000000+realization);
positions = geometry.sensorPositions_m+hardware.positionError_m;
clean = zeros(geometry.sensorCount,nDirections);
diagnostics = cell(nDirections,1); pathRecords = cell(nDirections,1);
for d = 1:nDirections
    paths = createWaterAcousticPaths(cfg,positions,directions.azimuths_deg(d),directions.elevations_deg(d),scenario);
    [clean(:,d),info] = projectWaterBurst(cfg,paths,frequency_Hz,duration_s,scenario,hardware);
    diagnostics{d} = table(d,directions.azimuths_deg(d),directions.elevations_deg(d), ...
        paths.firstReflectionExtraDelay_s,info.firstReflectionArrival_s,info.cleanInterval_s, ...
        info.windowBeforeFirstReflection,info.windowStart_s,info.windowEndExclusive_s, ...
        VariableNames=["directionIndex","trueAzimuth_deg","trueElevation_deg", ...
        "firstReflectionExtraDelay_s","firstReflectionArrival_s","cleanInterval_s", ...
        "windowBeforeFirstReflection","windowStart_s","windowEndExclusive_s"]);
    pathRecords{d} = paths;
end
noiseRms = cfg.signal.amplitudeRmsAt1m_Pa*10^(-inputSNR_dB/20);
counts = [cfg.monteCarlo.numCalibrationH0,cfg.monteCarlo.numEvaluationH0, ...
    nDirections*cfg.monteCarlo.numH1PerDirection];
noise = cell(1,3);
for dataset = 1:3
    noise{dataset} = drawWaterProjectedNoise(cfg,positions,frequency_Hz,duration_s, ...
        scenario,hardware,noiseRms,counts(dataset),seed+dataset-1);
end
truthIndex = repelem((1:nDirections).',cfg.monteCarlo.numH1PerDirection);
observations = noise{3}+clean(:,truthIndex);
block.hardware = hardware; block.cleanCoefficients_Pa = clean;
block.paths = pathRecords; block.pathDiagnostics = vertcat(diagnostics{:});
block.calibrationSeed = seed; block.evaluationH0Seed = seed+1; block.h1Seed = seed+2;
block.identity = struct(configurationId=geometry.configurationId,frequency_Hz=frequency_Hz, ...
    duration_s=duration_s,inputSNR_dB=inputSNR_dB,scenarioId=scenario.id,hardwareRealization=realization);
trialTables = cell(numel(cfg.processing.methods),1); summaries = trialTables;
directionTables = trialTables; comparisons = cell(numel(cfg.processing.methods)-1,1);
modeTables = {};
for methodIndex = 1:numel(cfg.processing.methods)
    method = cfg.processing.methods(methodIndex);
    processor = createWaterProcessingWeights(cfg,geometry,frequency_Hz,method);
    weights = processor.weights;
    calibration = max(abs(noise{1}.'*weights).^2/2,[],2);
    h0 = max(abs(noise{2}.'*weights).^2/2,[],2);
    threshold = calculateEmpiricalPercentile(calibration,1-cfg.detection.falseAlarmProbability);
    response = abs(observations.'*weights).^2/2;
    [statistic,selected] = max(response,[],2);
    estimatedAz = cfg.processing.grid.azimuths_deg(selected).';
    estimatedEl = cfg.processing.grid.elevations_deg(selected).';
    trueAz = directions.azimuths_deg(truthIndex).'; trueEl = directions.elevations_deg(truthIndex).';
    angular = zeros(counts(3),1); azimuth = angular; elevation = angular;
    for trial = 1:counts(3)
        e = calculateDirectionErrors(estimatedAz(trial),estimatedEl(trial),trueAz(trial),trueEl(trial));
        angular(trial) = e.totalAngularError_deg; azimuth(trial) = e.azimuthError_deg;
        elevation(trial) = e.verticalError_deg;
    end
    detected = statistic>threshold;
    both = isfinite(azimuth) & azimuth<=cfg.analysis.axisTolerance_deg & elevation<=cfg.analysis.axisTolerance_deg;
    nearAxis = abs(trueEl)>=cfg.analysis.nearAxisElevation_deg;
    trialTable = table(truthIndex,trueAz,trueEl,estimatedAz,estimatedEl,azimuth,elevation,angular, ...
        nearAxis,statistic,detected,both,detected & both,angular<=cfg.analysis.angularTolerance_deg, ...
        VariableNames=["directionIndex","trueAzimuth_deg","trueElevation_deg", ...
        "estimatedAzimuth_deg","estimatedElevation_deg","azimuthError_deg","elevationError_deg", ...
        "totalAngularError_deg","nearAxis","statistic_Pa2","detected", ...
        "bothAxisSuccess","jointSuccess","angularSuccess"]);
    summary = summarize(trialTable,h0,threshold);
    summary.method = method; summary.approximationValid = processor.approximationValid;
    summary.gradientMaxPhase_rad = processor.gradientMaxPhase_rad;
    summary.minimumWhiteNoiseGain_dB = min(processor.whiteNoiseGain_dB);
    summary.maximumWhiteNoiseGain_dB = max(processor.whiteNoiseGain_dB);
    summary.fitConditionNumber = processor.fitConditionNumber;
    summary.nominalPfa = cfg.detection.falseAlarmProbability;
    summary.wavelength_m = cfg.environment.speedOfSound_mps/frequency_Hz;
    distances = sqrt(sum((reshape(positions,[],1,3)-reshape(positions,1,[],3)).^2,3));
    distances(eye(size(distances))==1) = Inf;
    summary.maximumNearestNeighborOverWavelength = max(min(distances,[],2))/summary.wavelength_m;
    summary.maximumAxialRingGapOverWavelength = max(diff(geometry.rings.z_m))/summary.wavelength_m;
    summary.maximumRingNeighborChordOverWavelength = 2*max(geometry.rings.radius_m)* ...
        sin(pi/cfg.array.sensorsPerRing)/summary.wavelength_m;
    summary.sensorCount = geometry.sensorCount; summary.activeHeight_m = geometry.height_m;
    summary.sensorDiameter_m = geometry.diameter_m; summary.actualFrequency_Hz = frequency_Hz+scenario.frequencyOffset_Hz;
    summary = struct2table(summary);
    directionRows = cell(nDirections,1);
    for d = 1:nDirections
        row = summarize(trialTable(truthIndex==d,:),h0,threshold);
        row.method = method; row.directionIndex = d;
        row.trueAzimuth_deg = directions.azimuths_deg(d); row.trueElevation_deg = directions.elevations_deg(d);
        directionRows{d} = struct2table(row);
    end
    trialTable.method = repmat(method,height(trialTable),1);
    trialTables{methodIndex} = trialTable; summaries{methodIndex} = summary;
    directionTables{methodIndex} = vertcat(directionRows{:});
    field = matlab.lang.makeValidName(method);
    block.noiseStatistics.(field) = struct(calibration_Pa2=calibration,evaluationH0_Pa2=h0,threshold_Pa2=threshold);
    block.processorDiagnostics.(field) = rmfield(processor,"weights");
    if ~isempty(processor.modeTransform)
        modes = processor.modeTransform*clean;
        modeNoisePower = mean(abs(processor.modeTransform*noise{2}).^2,2)/2;
        for d = 1:nDirections
            modeTables{end+1} = table(repmat(d,size(modes,1),1),processor.modeRingIndex,processor.modeOrders, ...
                real(modes(:,d)),imag(modes(:,d)),abs(modes(:,d)).^2/2,modeNoisePower, ...
                10*log10((abs(modes(:,d)).^2/2)./modeNoisePower), ...
                VariableNames=["directionIndex","ringIndex","modeOrder","real_Pa","imag_Pa", ...
                "modePower_Pa2","estimatedModeNoisePower_Pa2","modeSNR_dB"]); %#ok<AGROW>
        end
    end
end
block.trials = vertcat(trialTables{:}); block.summary = vertcat(summaries{:});
block.directionSummary = vertcat(directionTables{:});
block.modeDiagnostics = table;
if ~isempty(modeTables), block.modeDiagnostics = vertcat(modeTables{:}); end
reference = find(cfg.processing.methods=="delay-and-sum",1);
comparisons = comparisons([]);
if ~isempty(reference)
    baseline = trialTables{reference};
    for j = 1:numel(trialTables)
        if j==reference, continue; end
        current = trialTables{j};
        comparisons{end+1} = table(cfg.processing.methods(j), ...
            mean(double(current.bothAxisSuccess)-double(baseline.bothAxisSuccess)), ...
            mean(current.totalAngularError_deg-baseline.totalAngularError_deg), ...
            sum(current.bothAxisSuccess & ~baseline.bothAxisSuccess), ...
            sum(~current.bothAxisSuccess & baseline.bothAxisSuccess), ...
            VariableNames=["method","pairedBothAxisRateDifference","pairedMeanAngularErrorDifference_deg", ...
            "methodOnlySuccessCount","baselineOnlySuccessCount"]); %#ok<AGROW>
    end
end
block.pairedComparisons = table;
if ~isempty(comparisons), block.pairedComparisons = vertcat(comparisons{:}); end
end

function row = summarize(trials,h0,threshold)
row.numH1 = height(trials); row.numEvaluationH0 = numel(h0);
row.threshold_Pa2 = threshold;
row.pfa = mean(h0>threshold);
[row.pfaLower95,row.pfaUpper95] = calculateWilsonInterval(sum(h0>threshold),numel(h0));
fields = ["detected","bothAxisSuccess","jointSuccess","angularSuccess"];
names = ["pd","bothAxisRate","jointRate","angularSuccessRate"];
for k = 1:numel(fields)
    success = trials.(fields(k)); name = names(k);
    row.(name) = mean(success);
    [row.(name+"Lower95"),row.(name+"Upper95")] = calculateWilsonInterval(sum(success),height(trials));
end
row.azimuthP95_deg = finitePercentile(trials.azimuthError_deg);
row.elevationP95_deg = finitePercentile(trials.elevationError_deg);
row.angularP95_deg = finitePercentile(trials.totalAngularError_deg);
row.detectedAngularP95_deg = finitePercentile(trials.totalAngularError_deg(trials.detected));
row.undefinedAzimuthCount = sum(~isfinite(trials.azimuthError_deg));
row.nearAxisCount = sum(trials.nearAxis);
row.nearAxisBothRate = NaN;
if row.nearAxisCount>0, row.nearAxisBothRate=mean(trials.bothAxisSuccess(trials.nearAxis)); end
end

function value = finitePercentile(values)
values = values(isfinite(values)); value = NaN;
if ~isempty(values), value=calculateEmpiricalPercentile(values,.95); end
end
