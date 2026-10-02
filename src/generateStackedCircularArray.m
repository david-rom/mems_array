function [sensorPositions_m, layout] = generateStackedCircularArray(numSensors, options)
%GENERATESTACKEDCIRCULARARRAY Centroid-centered coaxial rings, N-by-3 meters.
%   Allocation: floor(N/K) sensors per ring, with one extra on the first
%   mod(N,K) rings (lowest z first). Channels are bottom-to-top rings, then
%   increasing counterclockwise angle viewed from +z. Positive-radius rings
%   require >=2 sensors; radius zero permits only one sensor per ring.
%   Phase of ring j is (j-1)*offset, plus mod(j-1,2)*180/n_j for staggered
%   arrangements. "aligned" adds no half-pitch: exact alignment requires
%   equal ring populations and offset zero. Unequal counts cannot align all
%   channels. Exactly one axialSeparation_m or totalHeight_m must be nonempty.
%   Translation to the sensor centroid preserves ring radius and axial span;
%   for uneven allocation the z envelope midpoint need not equal zero.
arguments
    numSensors (1, 1) double {mustBeFinite, mustBeInteger, mustBePositive}
    options (1, 1) struct
end
required = ["numRings", "ringRadius_m", "angularOffset_deg", "arrangement"];
for name = required
    if ~isfield(options, name)
        error("memsArray:MissingStackedOption", "Missing stacked option: %s.", name);
    end
end
validateattributes(options.numRings,"double",{"scalar","finite","integer","positive","<=",numSensors});
validateattributes(options.ringRadius_m,"double",{"scalar","finite","nonnegative"});
validateattributes(options.angularOffset_deg,"double",{"scalar","finite"});
arrangement = string(options.arrangement);
if ~isscalar(arrangement) || ~ismember(arrangement,["aligned","staggered"])
    error("memsArray:InvalidStackedArrangement", "Use aligned or staggered.");
end
separation = []; height = [];
if isfield(options,"axialSeparation_m"), separation = options.axialSeparation_m; end
if isfield(options,"totalHeight_m"), height = options.totalHeight_m; end
if isempty(separation) == isempty(height)
    error("memsArray:AmbiguousStackedHeight", "Specify exactly one axial separation or total height.");
end
numRings = options.numRings;
if ~isempty(separation)
    validateattributes(separation,"double",{"scalar","finite","nonnegative"});
    height = (numRings-1)*separation;
else
    validateattributes(height,"double",{"scalar","finite","nonnegative"});
    if numRings == 1
        if height ~= 0
            error("memsArray:SingleRingHeight", "A single ring must have zero total height.");
        end
        separation = 0;
    else
        separation = height/(numRings-1);
    end
end
counts = floor(numSensors/numRings)*ones(numRings,1);
counts(1:mod(numSensors,numRings)) = counts(1:mod(numSensors,numRings))+1;
if options.ringRadius_m > 0 && any(counts < 2)
    error("memsArray:InsufficientStackedRingSensors", ...
        "Positive-radius centered rings require at least two microphones per ring (N >= 2K).");
end
if options.ringRadius_m == 0 && any(counts ~= 1)
    error("memsArray:CoincidentStackedSensors", "Radius zero permits only one microphone per ring.");
end
ringZ_m = (0:(numRings-1)).'*separation - height/2;
sensorPositions_m = zeros(numSensors,3);
ringIndex = zeros(numSensors,1); indexInRing = zeros(numSensors,1); angle_deg = zeros(numSensors,1);
phases_deg = (0:(numRings-1)).'*options.angularOffset_deg;
if arrangement == "staggered"
    phases_deg = phases_deg + mod((0:(numRings-1)).',2).*180./counts;
end
first = 1;
for ring = 1:numRings
    members = first:(first+counts(ring)-1);
    angles = 2*pi*(0:(counts(ring)-1)).'/counts(ring) + deg2rad(phases_deg(ring));
    sensorPositions_m(members,:) = [options.ringRadius_m*cos(angles), ...
        options.ringRadius_m*sin(angles), repmat(ringZ_m(ring),counts(ring),1)];
    ringIndex(members) = ring;
    indexInRing(members) = (1:counts(ring)).';
    angle_deg(members) = mod(rad2deg(angles),360);
    first = first + counts(ring);
end
centroidShift_m = mean(sensorPositions_m,1);
sensorPositions_m = sensorPositions_m-centroidShift_m;
ringZ_m = ringZ_m-centroidShift_m(3);
% Explicitly reject collapsed/overlapping rings within the project geometry
% tolerance; no separation or radius is increased to make a layout unique.
tolerance_m = max(1e-12,100*eps(max(abs(sensorPositions_m),[],"all")));
for first = 1:(numSensors-1)
    distance = sqrt(sum((sensorPositions_m((first+1):end,:)-sensorPositions_m(first,:)).^2,2));
    if any(distance <= tolerance_m)
        error("memsArray:CoincidentStackedSensors", "Stacked geometry contains coincident sensors within %.3g m.",tolerance_m);
    end
end
layout.sensorOrdering = "ascending ring z, then increasing counterclockwise angle from ring phase, viewed from +z";
layout.allocationRule = "floor(N/K) each; remainder adds one to lowest rings first";
layout.arrangement = arrangement;
layout.requestedRadius_m = options.ringRadius_m;
layout.axialSeparation_m = separation;
layout.totalHeight_m = height;
layout.centroidShift_m = centroidShift_m;
layout.envelopeMidpointZ_m = (min(ringZ_m)+max(ringZ_m))/2;
layout.rings = table((1:numRings).',counts,ringZ_m,mod(phases_deg,360), ...
    VariableNames=["ringIndex","sensorCount","z_m","phase_deg"]);
layout.channels = table((1:numSensors).',ringIndex,indexInRing,angle_deg, ...
    VariableNames=["channelIndex","ringIndex","indexInRing","angle_deg"]);
end
