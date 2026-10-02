function metrics = calculateGeometryMetrics(sensorPositions_m, ringIndex)
%CALCULATEGEOMETRYMETRICS Cylinder envelope and 3D spacing distributions in meters.
%   Radial diameter is 2*max(hypot(x,y)) about the declared z axis, not maximum
%   projected pair distance. Height is max(z)-min(z). Pairwise separation is
%   true Euclidean 3D distance. Ring indices, when supplied, must be contiguous
%   blocks in circular channel order, as returned by the stacked generator.
arguments
    sensorPositions_m (:,3) double {mustBeFinite, mustBeNonempty}
    ringIndex (:,1) double {mustBeFinite, mustBeInteger, mustBeNonnegative} = zeros(size(sensorPositions_m,1),1)
end
n = size(sensorPositions_m,1);
if numel(ringIndex) ~= n
    error("memsArray:GeometryRingIndexMismatch","Ring index length must match sensor count.");
end
for ring=unique(ringIndex(ringIndex>0)).'
    members=find(ringIndex==ring);
    if any(diff(members)~=1)
        error("memsArray:NoncontiguousGeometryRing","Ring members must form contiguous channel blocks in circular order.");
    end
end
numPairs = n*(n-1)/2;
a = zeros(numPairs,1); b = a; distances_m = a; projectedDistances_m = a;
circumferential = false(numPairs,1); row = 0;
nearest = Inf(n,1); neighborIndex = NaN(n,1);
for i = 1:(n-1)
    for j = (i+1):n
        row = row+1; a(row)=i; b(row)=j;
        offset = sensorPositions_m(j,:)-sensorPositions_m(i,:);
        distances_m(row) = norm(offset);
        projectedDistances_m(row) = norm(offset(1:2));
        if distances_m(row) < nearest(i), nearest(i)=distances_m(row); neighborIndex(i)=j; end
        if distances_m(row) < nearest(j), nearest(j)=distances_m(row); neighborIndex(j)=i; end
        if ringIndex(i)>0 && ringIndex(i)==ringIndex(j)
            ringMembers = find(ringIndex==ringIndex(i));
            localDifference = find(ringMembers==j)-find(ringMembers==i);
            circumferential(row) = localDifference==1 || localDifference==numel(ringMembers)-1;
        end
    end
end
if n==1, nearest(:)=NaN; end
within = ringIndex(a)>0 & ringIndex(a)==ringIndex(b);
between = ringIndex(a)>0 & ringIndex(b)>0 & ringIndex(a)~=ringIndex(b);
adjacent = between & abs(ringIndex(a)-ringIndex(b))==1;
metrics.radialDiameter_m = 2*max(hypot(sensorPositions_m(:,1),sensorPositions_m(:,2)));
metrics.axialHeight_m = max(sensorPositions_m(:,3))-min(sensorPositions_m(:,3));
metrics.maximumPairwiseSeparation_m = max([0;distances_m]);
metrics.maximumProjectedPairwiseSeparation_m = max([0;projectedDistances_m]);
metrics.centroid_m = mean(sensorPositions_m,1);
metrics.envelopeMidpointZ_m = (min(sensorPositions_m(:,3))+max(sensorPositions_m(:,3)))/2;
metrics.pairSpacings = table(a,b,ringIndex(a),ringIndex(b),distances_m, ...
    within,between,adjacent,circumferential,VariableNames= ...
    ["firstChannel","secondChannel","firstRing","secondRing","distance_m", ...
    "withinRing","betweenRings","adjacentRings","circumferentialNeighbors"]);
metrics.nearestNeighbors = table((1:n).',neighborIndex,nearest, ...
    VariableNames=["channelIndex","nearestChannelIndex","distance_m"]);
sets = {distances_m,nearest(isfinite(nearest)),distances_m(within), ...
    distances_m(between),distances_m(adjacent),distances_m(circumferential)};
labels = ["all-pairs";"nearest-neighbor-per-sensor";"within-ring-pairs"; ...
    "between-ring-pairs";"adjacent-ring-pairs";"circumferential-neighbors"];
count = zeros(6,1); minimum_m = NaN(6,1); median_m = minimum_m;
p95_m = minimum_m; maximum_m = minimum_m; mean_m = minimum_m;
for k=1:6
    values = sets{k}; count(k)=numel(values);
    if isempty(values), continue; end
    minimum_m(k)=min(values); median_m(k)=median(values);
    p95_m(k)=calculateEmpiricalPercentile(values,0.95);
    maximum_m(k)=max(values); mean_m(k)=mean(values);
end
metrics.spacingSummary = table(labels,count,minimum_m,median_m,p95_m,maximum_m,mean_m, ...
    VariableNames=["spacingSet","count","minimum_m","median_m","p95_m","maximum_m","mean_m"]);
end
