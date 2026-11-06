function validateWaterHelixStudyConfig(cfg)
%VALIDATEWATERHELIXSTUDYCONFIG Validate geometry semantics before any output.
arguments
    cfg (1,1) struct
end
if cfg.environment.mediumName~="water" || ~isfield(cfg,"geometryStudy") || ...
        ~isequal(cfg.environment.referencePressure_Pa,1e-6)
    error("memsArray:InvalidWaterMedium","Declare water and the 1 uPa SPL reference; source sweep remains in Pa/SNR.");
end
validateattributes(cfg.environment.speedOfSound_mps,"double",{"scalar","finite","positive"});
validateattributes(cfg.analysis.axisTolerance_deg,"double",{"scalar","finite",">",0,"<=",90});
ids = cfg.comparison.configurations;
supported = ["stacked-aligned","stacked-staggered","single-helix","double-helix"];
if any(~ismember(ids,supported))
    error("memsArray:InvalidWaterLayouts","Unsupported water geometry.");
end
for id = ids
    for n = cfg.array.sensorCounts
        createWaterHelixGeometry(cfg,id,n);
    end
end
end
