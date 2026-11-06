function directions = validateArrayComparisonConfig(cfg)
%VALIDATEARRAYCOMPARISONCONFIG Validate the entire matrix before any writes.
arguments
    cfg (1,1) struct
end
base = cfg;
base.array.shapes = "circular";
base.array.maxDiameter_m = cfg.comparison.radialDiameter_m;
base.source.elevation_deg = 0;
base.monteCarlo.numH1TrialsPerCondition = cfg.monteCarlo.numH1TrialsPerDirection;
validateDetectionStudyConfig(base);
validateattributes(cfg.array.sensorCounts,"double",{"row","finite","integer",">=",4});
validateattributes(cfg.comparison.stackHeight_m,"double",{"scalar","finite","positive"});
validateattributes(cfg.comparison.numRings,"double",{"row","nonempty","finite","integer",">=",2});
validateattributes(cfg.signal.minimumCycles,"double",{"scalar","finite","positive"});
names = cfg.comparison.configurations;
if ~isstring(names) || ~isrow(names) || isempty(names) || numel(unique(names))~=numel(names) || ...
        ~all(ismember(names,["circular","multiple-ring","stacked-aligned","stacked-staggered"]))
    error("memsArray:InvalidComparisonConfigurations","Use unique supported comparison configurations.");
end
for values = {cfg.array.sensorCounts,cfg.comparison.numRings,cfg.signal.frequencies_Hz,cfg.noise.inputSNR_dB}
    if numel(unique(values{1}))~=numel(values{1})
        error("memsArray:DuplicateComparisonConditions","Condition axes must be unique.");
    end
end
if any(startsWith(names,"stacked")) && any(cfg.array.sensorCounts<2*max(cfg.comparison.numRings))
    error("memsArray:InsufficientStackSensors","Every total-count/ring-count combination needs at least two sensors per ring (N >= 2K).");
end
validateDirectionGrid(cfg.detectors.directionGrid);
directions = createDirectionGrid(cfg.source.azimuths_deg,cfg.source.elevations_deg);
if isfield(cfg,"localization")
    if ~isstruct(cfg.localization) || ~isscalar(cfg.localization) || ...
            ~isfield(cfg.localization,"frequencySelection") || ...
            ~isstring(cfg.localization.frequencySelection) || ~isscalar(cfg.localization.frequencySelection) || ...
            ~ismember(cfg.localization.frequencySelection,["dominant","target"])
        error("memsArray:InvalidLocalizationFrequencySelection","Use localization.frequencySelection = dominant or target.");
    end
end
if ~any(directions.elevations_deg<0) || ~any(directions.elevations_deg>0) || ...
        ~any(cfg.detectors.directionGrid.elevations_deg<0) || ~any(cfg.detectors.directionGrid.elevations_deg>0)
    error("memsArray:ComparisonHemisphereCoverage","Sources and scan must cover both hemispheres.");
end
if ~cfg.analysis.evaluateLocalization || ~ismember("beamformed-target-bin",cfg.detectors.types)
    error("memsArray:ComparisonProcessingRequired","Comparison requires localization and the beamformed detector.");
end
if ~islogical(cfg.execution.resumeFromCheckpoints) || ~isscalar(cfg.execution.resumeFromCheckpoints) || ...
        ~islogical(cfg.output.writeFigures) || ~isscalar(cfg.output.writeFigures)
    error("memsArray:InvalidComparisonExecution","Execution/figure flags must be scalar logicals.");
end
validateattributes(cfg.output.directory,["char","string"],{"nonempty"});
end
