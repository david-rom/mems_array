function validateDirectionGrid(grid)
%VALIDATEDIRECTIONGRID Check paired angles and 3-by-D unit directions agree.
arguments
    grid (1,1) struct
end
required = ["azimuths_deg","elevations_deg","directionVectors"];
if ~all(isfield(grid,required))
    error("memsArray:InvalidDirectionGrid","Missing direction grid fields.");
end
validateattributes(grid.azimuths_deg,"double",{"row","finite","nonempty"});
validateattributes(grid.elevations_deg,"double",{"row","finite","nonempty",">=",-90,"<=",90});
az = grid.azimuths_deg; el = grid.elevations_deg;
if numel(az)~=numel(el)
    error("memsArray:InvalidDirectionGrid","Azimuth and elevation must have equal lengths.");
end
expected = [cosd(el).*cosd(az);cosd(el).*sind(az);sind(el)];
if ~isequal(size(grid.directionVectors),size(expected)) || ...
        numel(az)~=numel(el) || any(~isfinite(grid.directionVectors),"all") || ...
        any(abs(grid.directionVectors-expected)>1e-12,"all")
    error("memsArray:InvalidDirectionGrid","Paired angles must match 3-by-D directions.");
end
end
