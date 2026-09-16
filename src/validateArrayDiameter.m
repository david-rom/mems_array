function actualDiameter_m = validateArrayDiameter(sensorPositions_m, maxDiameter_m)
%VALIDATEARRAYDIAMETER Enforce maximum pairwise array aperture.
%   SENSORPOSITIONS_M is N-by-3 in meters. The function returns the largest
%   pairwise distance and errors when it exceeds MAXDIAMETER_M.

arguments
    sensorPositions_m (:, 3) double {mustBeFinite}
    maxDiameter_m (1, 1) double {mustBeFinite, mustBeNonnegative}
end

actualDiameter_m = 0;
for firstIdx = 1:size(sensorPositions_m, 1)
    offsets_m = sensorPositions_m((firstIdx + 1):end, :) - ...
        sensorPositions_m(firstIdx, :);
    if ~isempty(offsets_m)
        actualDiameter_m = max(actualDiameter_m, ...
            max(sqrt(sum(offsets_m.^2, 2))));
    end
end

tolerance_m = max(1e-12, 100 * eps(maxDiameter_m));
if actualDiameter_m > maxDiameter_m + tolerance_m
    error("memsArray:ArrayDiameterExceeded", ...
        "Array diameter %.9g m exceeds the %.9g m limit.", ...
        actualDiameter_m, maxDiameter_m);
end
end
