function [spectrum, sourceCount, eigenvalues, mdl] = waterMusicSpectrum(snapshots_Pa, manifold, noiseCovariance, countMode, knownCount)
%WATERMUSICSPECTRUM Noise-whitened MUSIC with known count or snapshot MDL.
% N x K peak phasors, N x G manifold, N x N independently fitted covariance.
% Spectrum is dimensionless normalized inverse projection, NOT output power.
% Known count is physical active arrivals, which need not equal coherent rank.
% MDL may return zero. No forced source and no localization then.
arguments
    snapshots_Pa (:,:) double {mustBeFinite,mustBeNonempty}
    manifold (:,:) double {mustBeFinite,mustBeNonempty}
    noiseCovariance (:,:) double {mustBeFinite,mustBeNonempty}
    countMode (1,1) string {mustBeMember(countMode,["known","mdl"])}
    knownCount (1,1) double {mustBeInteger,mustBeNonnegative} = 1
end
n = size(snapshots_Pa,1); k = size(snapshots_Pa,2);
if size(manifold,1)~=n || ~isequal(size(noiseCovariance),[n,n]) || k<2 || knownCount>=n
    error("memsArray:InvalidMusicDimensions","Need matching dimensions, K>=2 and source count < N.");
end
if norm(noiseCovariance-noiseCovariance',"fro")>1e-10*max(norm(noiseCovariance,"fro"),realmin) || ...
        any(sum(abs(manifold).^2,1)==0)
    error("memsArray:InvalidAdaptiveCovariance","Require Hermitian noise covariance and nonzero steering columns.");
end
noiseCovariance=(noiseCovariance+noiseCovariance')/2;
[root,flag] = chol(noiseCovariance,"lower");
if flag~=0, error("memsArray:InvalidAdaptiveCovariance","MUSIC noise covariance must be positive definite."); end
white = root\snapshots_Pa; a = root\manifold;
r = estimateWaterSnapshotCovariance(white);
[vectors,values] = eig(r,"vector");
[eigenvalues,order] = sort(real(values),"descend"); vectors = vectors(:,order);
% Wax-Kailath MDL for complex snapshots. Rank-deficient K<N is explicitly
% allowed as a stress case, but its order estimate is not reliable evidence.
values = max(eigenvalues,max(eigenvalues(1),realmin)*eps);
mdl = zeros(n,1);
for q = 0:n-1
    tail = values(q+1:end);
    mdl(q+1) = -k*(n-q)*(mean(log(tail))-log(mean(tail))) ...
        +.5*q*(2*n-q)*log(k);
end
if countMode=="known"
    sourceCount = knownCount;
else
    [~,index] = min(mdl); sourceCount = index-1;
end
if sourceCount==0
    spectrum = zeros(1,size(a,2)); return;
end
noise = vectors(:,sourceCount+1:end);
denominator = sum(abs(noise'*a).^2,1)./sum(abs(a).^2,1);
spectrum = 1./max(real(denominator),eps);
end
