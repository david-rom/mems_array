function sensorPositions_m = generateUniformLinearArray(numSensors, spacing_m)
%GENERATEUNIFORMLINEARARRAY Generate a centered uniform linear array.
%   SENSORPOSITIONS_M = GENERATEUNIFORMLINEARARRAY(NUMSENSORS, SPACING_M)
%   returns a NUMSENSORS-by-3 matrix of [x, y, z] coordinates in meters.
%
%   Coordinate convention:
%     * the array center is the origin;
%     * sensors lie on the x-axis and increase toward +x;
%     * +y is in front of the array;
%     * +z is upward.

arguments
    numSensors (1, 1) double {mustBeInteger, mustBePositive}
    spacing_m (1, 1) double {mustBeFinite, mustBeNonnegative}
end

sensorIndex = (0:(numSensors - 1)).';
xPosition_m = (sensorIndex - (numSensors - 1) / 2) * spacing_m;
sensorPositions_m = [xPosition_m, zeros(numSensors, 2)];
end
