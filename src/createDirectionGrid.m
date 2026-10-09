function grid = createDirectionGrid(azimuths_deg, elevations_deg)
%CREATEDIRECTIONGRID Cartesian azimuth/elevation grid, with one point per pole.
%   +z is up; azimuth runs +x toward +y; elevation is above the x-y plane.
%   Columns of directionVectors are 3-by-D unit vectors. First maximum wins.
arguments
    azimuths_deg (1,:) double {mustBeFinite, mustBeNonempty}
    elevations_deg (1,:) double {mustBeFinite, mustBeNonempty}
end
if any(abs(elevations_deg)>90)
    error("memsArray:InvalidElevationGrid","Elevations must be in [-90,90] degrees.");
end
[az,el] = ndgrid(unique(mod(azimuths_deg,360),"stable"), unique(elevations_deg,"stable"));
az = az(:).'; el = el(:).';
keep = true(size(az));
for pole = [-90,90]
    indices = find(el==pole);
    keep(indices(2:end)) = false;
    az(indices) = 0;
end
az = az(keep); el = el(keep);
grid.azimuths_deg = az;
grid.elevations_deg = el;
grid.zeniths_deg = 90-el;
grid.directionVectors = [cosd(el).*cosd(az); cosd(el).*sind(az); sind(el)];
end
