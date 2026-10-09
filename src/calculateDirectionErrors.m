function errors = calculateDirectionErrors(estimatedAzimuth_deg, estimatedElevation_deg, trueAzimuth_deg, trueElevation_deg)
%CALCULATEDIRECTIONERRORS Scalar degree errors, including spherical separation.
%   Azimuth error is NaN at either pole, where azimuth is undefined.
arguments
    estimatedAzimuth_deg (1,1) double {mustBeFinite}
    estimatedElevation_deg (1,1) double {mustBeFinite, mustBeGreaterThanOrEqual(estimatedElevation_deg,-90), mustBeLessThanOrEqual(estimatedElevation_deg,90)}
    trueAzimuth_deg (1,1) double {mustBeFinite}
    trueElevation_deg (1,1) double {mustBeFinite, mustBeGreaterThanOrEqual(trueElevation_deg,-90), mustBeLessThanOrEqual(trueElevation_deg,90)}
end
estimated = [cosd(estimatedElevation_deg)*cosd(estimatedAzimuth_deg);...
    cosd(estimatedElevation_deg)*sind(estimatedAzimuth_deg);sind(estimatedElevation_deg)];
truth = [cosd(trueElevation_deg)*cosd(trueAzimuth_deg);...
    cosd(trueElevation_deg)*sind(trueAzimuth_deg);sind(trueElevation_deg)];
% atan2 of cross/dot is well conditioned at both zero and 180 degrees.
errors.totalAngularError_deg = atan2d(norm(cross(estimated,truth)),dot(estimated,truth));
errors.verticalError_deg = abs(estimatedElevation_deg-trueElevation_deg);
errors.signedVerticalError_deg = estimatedElevation_deg-trueElevation_deg;
errors.azimuthError_deg = circularAngularError(estimatedAzimuth_deg,trueAzimuth_deg);
if abs(estimatedElevation_deg)==90 || abs(trueElevation_deg)==90
    errors.azimuthError_deg = NaN;
end
% Diagnostic only: do not replace the physical angular error by this value.
mirror = estimated; mirror(3) = -mirror(3);
errors.mirrorEquivalentError_deg = min(errors.totalAngularError_deg,atan2d(norm(cross(mirror,truth)),dot(mirror,truth)));
end
