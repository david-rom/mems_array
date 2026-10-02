function observation = createPressureObservation(cleanPressure_Pa, noisePressure_Pa, ...
    sampleRate_Hz, sensorPositions_m, provenance)
%CREATEPRESSUREOBSERVATION Keep known component matrices and sampling together.
%   Matrices are M-by-N Pa, positions N-by-3 meters. Components are retained
%   transiently, not automatically saved for every Monte Carlo trial.
%   No random draws, power estimates or sensor effects are introduced here.
%   Future unknown measured mixtures require a distinct representation; never
%   invent clean/noise components for recordings whose decomposition is unknown.
arguments
    cleanPressure_Pa (:, :) double {mustBeFinite}
    noisePressure_Pa (:, :) double {mustBeFinite}
    sampleRate_Hz (1, 1) double {mustBeFinite, mustBePositive}
    sensorPositions_m (:, 3) double {mustBeFinite}
    provenance (1, 1) struct = struct()
end
if isempty(cleanPressure_Pa) || ~isequal(size(cleanPressure_Pa), size(noisePressure_Pa)) || ...
        size(cleanPressure_Pa, 2) ~= size(sensorPositions_m, 1)
    error("memsArray:ObservationComponentMismatch", "Component matrices and sensors must match.");
end
observation.cleanPressure_Pa = cleanPressure_Pa;
observation.noisePressure_Pa = noisePressure_Pa;
observation.pressure_Pa = cleanPressure_Pa + noisePressure_Pa;
observation.sampleRate_Hz = sampleRate_Hz;
observation.sensorPositions_m = sensorPositions_m;
observation.provenance = provenance;
end
