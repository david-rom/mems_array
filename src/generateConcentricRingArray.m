function sensorPositions_m = generateConcentricRingArray(numSensors, diameter_m)
%GENERATECONCENTRICRINGARRAY Generate a deterministic two-ring array.
%   Approximately one third of sensors occupy a ring at half the maximum
%   radius and the remainder occupy the outer ring. Each ring has at least
%   two sensors and is independently centered. The outer ring is angularly
%   staggered by half of its sensor pitch. No center sensor is used.

arguments
    numSensors (1, 1) double {mustBeInteger, mustBeGreaterThanOrEqual(numSensors, 4)}
    diameter_m (1, 1) double {mustBeFinite, mustBePositive}
end

numInner = max(2, round(numSensors / 3));
numOuter = numSensors - numInner;
if numOuter < 2
    error("memsArray:InsufficientOuterRingSensors", ...
        "The two-ring array requires at least two sensors per ring.");
end

outerRadius_m = diameter_m / 2;
innerRadius_m = outerRadius_m / 2;
innerAngle_rad = 2 * pi * (0:(numInner - 1)).' / numInner;
outerAngle_rad = 2 * pi * (0:(numOuter - 1)).' / numOuter + pi / numOuter;

sensorPositions_m = [ ...
    innerRadius_m * cos(innerAngle_rad), ...
    innerRadius_m * sin(innerAngle_rad), zeros(numInner, 1); ...
    outerRadius_m * cos(outerAngle_rad), ...
    outerRadius_m * sin(outerAngle_rad), zeros(numOuter, 1)];
end
