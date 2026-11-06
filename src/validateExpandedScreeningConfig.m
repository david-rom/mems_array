function directions = validateExpandedScreeningConfig(cfg)
%VALIDATEEXPANDEDSCREENINGCONFIG Restrict acceleration to its exact-validity case.
arguments
    cfg (1,1) struct
end
layouts = cfg.comparison.configurations;
supported = ["linear","circular","multiple-ring","stacked-aligned","stacked-staggered"];
if isfield(cfg,"geometryStudy"), supported = [supported,"single-helix","double-helix"]; end
if ~isstring(layouts) || ~isrow(layouts) || isempty(layouts) || ...
        any(~ismember(layouts,supported)) || numel(unique(layouts))~=numel(layouts)
    error("memsArray:InvalidScreeningLayouts","Use unique supported screening designs.");
end
base = cfg; base.comparison.configurations = layouts(layouts~="linear");
if isempty(base.comparison.configurations), base.comparison.configurations = "circular"; end
if isfield(cfg,"geometryStudy")
    validateWaterHelixStudyConfig(cfg);
    % Legacy validator checks shared processing; geometry has its own validator.
    base.comparison.configurations = "circular";
end
directions = validateArrayComparisonConfig(base);
if ~isequal(cfg.detectors.types,"beamformed-target-bin") || ...
        ~isfield(cfg,"localization") || cfg.localization.frequencySelection~="target" || ...
        cfg.noise.model~="independent-gaussian"
    error("memsArray:UnsupportedScreeningProcessing","Projected screening requires known-tone beamforming and independent Gaussian noise.");
end
if ~isfield(cfg,"screening") || ~ismember(cfg.screening.group,["main","stress"]) || ...
        cfg.screening.engine~="projected-known-tone-v1"
    error("memsArray:InvalidScreeningGroup","Declare main/stress and the supported engine.");
end
samples = round(cfg.signal.observationDuration_s*cfg.sampling.sampleRate_Hz);
cycles = cfg.signal.frequencies_Hz*samples/cfg.sampling.sampleRate_Hz;
if any(abs(cycles-round(cycles))>1e-10) || any(cycles<cfg.signal.minimumCycles)
    error("memsArray:NonintegralScreeningTone","Every tone must have an integer number of cycles and meet minimumCycles at the common duration.");
end
if cfg.screening.group=="main" && any(ismember(cfg.noise.inputSNR_dB,[-30,-35]))
    error("memsArray:MixedScreeningGroups","Keep -30 and -35 dB outside the main study.");
end
if cfg.screening.group=="stress" && any(~ismember(cfg.noise.inputSNR_dB,[-30,-35]))
    error("memsArray:MixedScreeningGroups","Stress study contains only -30 and -35 dB.");
end
end
