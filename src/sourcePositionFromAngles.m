function sourcePosition_m = sourcePositionFromAngles(range_m, azimuth_deg, elevation_deg)
%SOURCEPOSITIONFROMANGLES Convert range, azimuth, and elevation to x-y-z.
%   Azimuth is counterclockwise from +x toward +y. Elevation is positive
%   from the x-y plane toward +z.

arguments
    range_m (1, 1) double {mustBeFinite, mustBePositive}
    azimuth_deg (1, 1) double {mustBeFinite}
    elevation_deg (1, 1) double {mustBeFinite, mustBeGreaterThanOrEqual(elevation_deg, -90), mustBeLessThanOrEqual(elevation_deg, 90)}
end

horizontalRange_m = range_m * cosd(elevation_deg);
sourcePosition_m = [horizontalRange_m * cosd(azimuth_deg), ...
    horizontalRange_m * sind(azimuth_deg), range_m * sind(elevation_deg)];
end
