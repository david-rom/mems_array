function sensorPositions_m = generateUniformCircularArray(numSensors, diameter_m)
%GENERATEUNIFORMCIRCULARARRAY Generate a centered circular array in x-y.
%   Positions are N-by-3 in meters. Sensor 1 lies on +x and sensor index
%   advances counterclockwise toward +y.

arguments
    numSensors (1, 1) double {mustBeInteger, mustBeGreaterThanOrEqual(numSensors, 2)}
    diameter_m (1, 1) double {mustBeFinite, mustBePositive}
end

angle_rad = 2 * pi * (0:(numSensors - 1)).' / numSensors;
radius_m = diameter_m / 2;
sensorPositions_m = [radius_m * cos(angle_rad), ...
    radius_m * sin(angle_rad), zeros(numSensors, 1)];
end
