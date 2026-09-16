function [receivedPressure_Pa, distance_m, propagationDelay_s] = ...
    propagatePointSourceFreeField(time_s, sourcePressureAt1m_Pa, ...
    sourcePosition_m, sensorPositions_m, speedOfSound_mps, fractionalDelayMethod)
%PROPAGATEPOINTSOURCEFREEFIELD Baseline ideal point-source propagation.
%   [RECEIVEDPRESSURE_PA, DISTANCE_M, PROPAGATIONDELAY_S] =
%   PROPAGATEPOINTSOURCEFREEFIELD(TIME_S, SOURCEPRESSUREAT1M_PA,
%   SOURCEPOSITION_M, SENSORPOSITIONS_M, SPEEDOFSOUND_MPS) propagates a
%   sampled source to N sensors. RECEIVEDPRESSURE_PA is M-by-N, DISTANCE_M
%   and PROPAGATIONDELAY_S are N-by-1, SOURCEPOSITION_M is 1-by-3, and
%   SENSORPOSITIONS_M is N-by-3.
%
%   Assumptions: homogeneous stationary medium, constant sound speed,
%   omnidirectional point source, free field, spherical distance, causal
%   propagation delay, and 1/r geometric spreading relative to 1 m.
%   FRACTIONALDELAYMETHOD is "linear" by default for baseline compatibility.
%   The research study uses the DSP System Toolbox Farrow interpolator.
%   Samples before source time zero are zero. Reflections, boundaries,
%   absorption, sensor response, and cased-well propagation are absent.

arguments
    time_s (:, 1) double {mustBeFinite}
    sourcePressureAt1m_Pa (:, 1) double {mustBeFinite}
    sourcePosition_m (1, 3) double {mustBeFinite}
    sensorPositions_m (:, 3) double {mustBeFinite}
    speedOfSound_mps (1, 1) double {mustBeFinite, mustBePositive}
    fractionalDelayMethod (1, 1) string {mustBeMember( ...
        fractionalDelayMethod, ["linear", "farrow"])} = "linear"
end

if numel(time_s) ~= numel(sourcePressureAt1m_Pa)
    error("memsArray:SignalLengthMismatch", ...
        "time_s and sourcePressureAt1m_Pa must have the same length.");
end
if numel(time_s) < 2 || any(diff(time_s) <= 0)
    error("memsArray:InvalidTimeVector", ...
        "time_s must contain at least two strictly increasing samples.");
end

sourceToSensor_m = sensorPositions_m - sourcePosition_m;
distance_m = sqrt(sum(sourceToSensor_m.^2, 2));
if any(distance_m == 0)
    error("memsArray:SensorAtPointSource", ...
        "A sensor cannot coincide with the ideal point source because 1/r is singular.");
end

propagationDelay_s = distance_m / speedOfSound_mps;
numSensors = size(sensorPositions_m, 1);
receivedPressure_Pa = zeros(numel(time_s), numSensors);
referenceDistance_m = 1;

if fractionalDelayMethod == "farrow"
    sampleInterval_s = median(diff(time_s));
    delaySamples = propagationDelay_s / sampleInterval_s;
    delayObject = dsp.VariableFractionalDelay( ...
        InterpolationMethod="Farrow", FilterLength=12, ...
        MaximumDelay=ceil(max(delaySamples)) + 2, ...
        FarrowSmallDelayAction="Use off-centered kernel");
end

for sensorIdx = 1:numSensors
    spreadingGain = referenceDistance_m / distance_m(sensorIdx);
    if fractionalDelayMethod == "farrow"
        reset(delayObject);
        delayedPressure_Pa = delayObject( ...
            sourcePressureAt1m_Pa, delaySamples(sensorIdx));
    else
        delayedTime_s = time_s - propagationDelay_s(sensorIdx);
        delayedPressure_Pa = interp1(time_s, sourcePressureAt1m_Pa, ...
            delayedTime_s, "linear", 0);
    end
    receivedPressure_Pa(:, sensorIdx) = spreadingGain * delayedPressure_Pa;
end
if fractionalDelayMethod == "farrow"
    release(delayObject);
end
end
