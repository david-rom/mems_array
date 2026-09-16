function error_deg = circularAngularError(estimatedAzimuth_deg, trueAzimuth_deg)
%CIRCULARANGULARERROR Return absolute shortest angular separation.
%   Inputs and output are in degrees. Array inputs use implicit expansion
%   and the returned error is bounded to [0, 180] degrees.

arguments
    estimatedAzimuth_deg double {mustBeFinite}
    trueAzimuth_deg double {mustBeFinite}
end

error_deg = abs(mod(estimatedAzimuth_deg - trueAzimuth_deg + 180, 360) - 180);
end
