function steering = createPlaneWaveSteering(sensorPositions_m, frequency_Hz, ...
    speedOfSound_mps, directionVectors)
%CREATEPLANEWAVESTEERING N-by-D complex phase weights for plane-wave directions.
%   Positions are N-by-3 meters; directionVectors is 3-by-D unit vectors.
%   exp(-i*k*positions*directions) pairs with a NON-conjugating channel transpose.
%   Normalization is applied separately by applySteeringWeights. Existing scans
%   supply [cosd(azimuth); sind(azimuth); 0]. Future 3D grids use the same interface.
arguments
    sensorPositions_m (:, 3) double {mustBeFinite}
    frequency_Hz (1, 1) double {mustBeFinite, mustBePositive}
    speedOfSound_mps (1, 1) double {mustBeFinite, mustBePositive}
    directionVectors (3, :) double {mustBeFinite}
end
if isempty(sensorPositions_m) || isempty(directionVectors)
    error("memsArray:EmptySteeringGrid", "Sensors and directions must be nonempty.");
end
if any(abs(sum(directionVectors.^2, 1) - 1) > 1e-12)
    error("memsArray:NonUnitSteeringDirection", "Direction vectors must have unit length.");
end
waveNumber_radpm = 2 * pi * frequency_Hz / speedOfSound_mps;
steering = exp(-1i * waveNumber_radpm * sensorPositions_m * directionVectors);
end
