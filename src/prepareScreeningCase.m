function context = prepareScreeningCase(cfg, configurationId, sensorCount, frequency_Hz)
%PREPARESCREENINGCASE Reuse existing free-field waveform physics once per case.
%   Clean pressure is generated exactly as in runArrayComparisonBlock, then
%   projected with the existing rectangular, mean-removed target extractor.
arguments
    cfg (1,1) struct
    configurationId (1,1) string
    sensorCount (1,1) double {mustBeInteger,mustBePositive}
    frequency_Hz (1,1) double {mustBeFinite,mustBePositive}
end
directions = validateExpandedScreeningConfig(cfg);
if ~ismember(configurationId,cfg.comparison.configurations) || ...
        ~ismember(sensorCount,cfg.array.sensorCounts) || ~ismember(frequency_Hz,cfg.signal.frequencies_Hz)
    error("memsArray:UnconfiguredScreeningCase","Case must belong to the prescribed matrix.");
end
if isfield(cfg,"geometryStudy")
    geometry = createWaterHelixGeometry(cfg,configurationId,sensorCount);
elseif configurationId=="linear"
    array.maxDiameter_m = cfg.comparison.radialDiameter_m;
    [~,geometry] = generateConfiguredArrayGeometry(array,sensorCount,"linear");
    geometry.configurationId = "linear";
    geometry.ringCount = 0; % No physical rings in a linear reference.
    geometry.planarElevationSignAmbiguous = true;
else
    geometry = createComparisonGeometry(cfg,configurationId,sensorCount);
end
geometry.processingModel = "Known-tone joint azimuth/elevation scan; linear and planar ambiguities retained";
positions = geometry.sensorPositions_m;
sampleRate_Hz = cfg.sampling.sampleRate_Hz;
duration_s = cfg.signal.observationDuration_s;
numSamples = round(sampleRate_Hz*duration_s);
coefficients = zeros(sensorCount,numel(directions.azimuths_deg));
for k = 1:numel(directions.azimuths_deg)
    % Same time buffer, source amplitude, range, interpolation and crop as
    % the existing waveform-based comparison; no new propagation model.
    extent_m = max(sqrt(sum(positions.^2,2)));
    travel_s = (cfg.source.range_m+extent_m)/cfg.environment.speedOfSound_mps;
    [time,source] = generateNarrowbandSource(sampleRate_Hz,frequency_Hz, ...
        duration_s+travel_s+2/sampleRate_Hz,sqrt(2)*cfg.signal.amplitudeRmsAt1m_Pa,cfg.signal.phase_rad);
    sourcePosition = sourcePositionFromAngles(cfg.source.range_m,directions.azimuths_deg(k),directions.elevations_deg(k));
    [received,~,delays] = propagatePointSourceFreeField(time,source,sourcePosition,positions,cfg.environment.speedOfSound_mps);
    first = ceil(max(delays)*sampleRate_Hz)+1;
    pressure = received(first:first+numSamples-1,:);
    coefficients(:,k) = extractFrequencyComponent(pressure,sampleRate_Hz,"target",frequency_Hz);
end
context.geometry = geometry;
context.directions = directions;
context.cleanCoefficients_Pa = coefficients;
context.steering = createPlaneWaveSteering(positions,frequency_Hz,cfg.environment.speedOfSound_mps,cfg.detectors.directionGrid.directionVectors);
context.frequency_Hz = frequency_Hz;
context.numSamples = numSamples;
end
