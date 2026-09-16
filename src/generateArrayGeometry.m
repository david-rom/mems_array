function sensorPositions_m = generateArrayGeometry(shape, numSensors, maxDiameter_m)
%GENERATEARRAYGEOMETRY Generate a selectable array within a diameter limit.
%   Returns an N-by-3 [x,y,z] position matrix in meters for a centered
%   linear, circular, or deterministic two-ring planar geometry.

arguments
    shape (1, 1) string {mustBeMember(shape, ["linear", "circular", "multiple-ring"])}
    numSensors (1, 1) double {mustBeInteger, mustBePositive}
    maxDiameter_m (1, 1) double {mustBeFinite, mustBePositive}
end

switch shape
    case "linear"
        if numSensors == 1
            sensorPositions_m = zeros(1, 3);
        else
            sensorPositions_m = generateUniformLinearArray( ...
                numSensors, maxDiameter_m / (numSensors - 1));
        end
    case "circular"
        sensorPositions_m = generateUniformCircularArray(numSensors, maxDiameter_m);
    case "multiple-ring"
        sensorPositions_m = generateConcentricRingArray(numSensors, maxDiameter_m);
end

validateArrayDiameter(sensorPositions_m, maxDiameter_m);
end
