function context = prepareWaterDurationCase(cfg,configurationId,sensorCount)
%PREPAREWATERDURATIONCASE Exact steady-tone coefficients without long buffers.
% Integer-cycle rectangular projections of the stationary linearly delayed
% sinusoid have duration-independent clean coefficients. Use a 50 ms clean
% reference, preserving its interpolation/crop/phase, and the actual sample
% count for Gaussian noise variance. This is not valid for moving/transient
% sources, frequency drift, tapered windows or noninteger-cycle extraction.
arguments
 cfg (1,1) struct
 configurationId (1,1) string
 sensorCount (1,1) double {mustBeInteger,mustBePositive}
end
validateExpandedScreeningConfig(cfg);
if ~isequal(cfg.signal.frequencies_Hz,1000) || ~isfield(cfg,"geometryStudy") || ...
 ~ismember(cfg.signal.observationDuration_s,[.05,.1,.25,.5,1,2])
 error("memsArray:InvalidDurationCase","Use a prescribed stationary water 1 kHz duration profile.");
end
reference=cfg;reference.signal.observationDuration_s=.05;
context=prepareScreeningCase(reference,configurationId,sensorCount,1000);
context.numSamples=round(cfg.sampling.sampleRate_Hz*cfg.signal.observationDuration_s);
context.cleanProjectionReferenceDuration_s=.05;
end
