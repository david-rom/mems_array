function cfg = loadArrayComparisonConfiguration(path)
%LOADARRAYCOMPARISONCONFIGURATION Restore validated JSON types and row axes.
arguments
    path (1,1) string {mustBeNonzeroLengthText}
end
payload=jsondecode(fileread(path));
if ~isstruct(payload) || ~isfield(payload,"schemaVersion") || ~isequal(payload.schemaVersion,1) || ~isfield(payload,"configuration")
    error("memsArray:UnsupportedConfigurationSchema","Expected study configuration schema version 1.");
end
cfg=restoreText(payload.configuration);
cfg.comparison.configurations=reshape(string(cfg.comparison.configurations),1,[]);
cfg.detectors.types=reshape(string(cfg.detectors.types),1,[]);
cfg.array.shapes=reshape(string(cfg.array.shapes),1,[]);
groups={"array","signal","noise","source","detectors","analysis"};
fields={"sensorCounts","frequencies_Hz","inputSNR_dB","azimuths_deg","candidateAzimuths_deg","rocFalseAlarmProbabilities"};
for k=1:numel(groups)
    cfg.(groups{k}).(fields{k})=reshape(cfg.(groups{k}).(fields{k}),1,[]);
end
cfg.comparison.numRings=reshape(cfg.comparison.numRings,1,[]);
cfg.source.elevations_deg=reshape(cfg.source.elevations_deg,1,[]);
for field=["azimuths_deg","elevations_deg","zeniths_deg"]
    if isfield(cfg.detectors.directionGrid,field)
        cfg.detectors.directionGrid.(field)=reshape(cfg.detectors.directionGrid.(field),1,[]);
    end
end
validateArrayComparisonConfig(cfg);
end

function value=restoreText(value)
if ischar(value)
    value=string(value);
elseif iscell(value)
    if all(cellfun(@ischar,value)), value=string(value); end
elseif isstruct(value)
    for field=string(fieldnames(value)).'
        value.(field)=restoreText(value.(field));
    end
end
end
