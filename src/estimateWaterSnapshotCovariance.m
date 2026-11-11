function covariance = estimateWaterSnapshotCovariance(snapshots_Pa, loading)
%ESTIMATEWATERSNAPSHOTCOVARIANCE Uncentered complex second moment, Pa^2.
% Input N channels x K snapshots of PEAK phasors. Do not subtract the mean:
% a phase-continuous deterministic source has a nonzero snapshot mean.
% LOADING adds loading*trace(R)/N*I. Inf selects the isotropic limit.
arguments
    snapshots_Pa (:,:) double {mustBeFinite,mustBeNonempty}
    loading (1,1) double {mustBeReal,mustBeNonnegative,mustBeNonNan} = 0
end
if size(snapshots_Pa,2)<2
    error("memsArray:InsufficientSnapshots","At least two snapshots are required.");
end
covariance = snapshots_Pa*snapshots_Pa'/size(snapshots_Pa,2);
covariance = (covariance+covariance')/2;
n = size(covariance,1); scale = real(trace(covariance))/n;
if loading>0 && scale<=0
    error("memsArray:ZeroSnapshotPower","Cannot fit a positive covariance to zero-power data.");
end
if isinf(loading)
    covariance = scale*eye(n);
else
    covariance = covariance+loading*scale*eye(n);
end
end
