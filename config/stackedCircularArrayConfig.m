function array = stackedCircularArrayConfig()
%STACKEDCIRCULARARRAYCONFIG Example hypothetical cylindrical geometry in SI units.
%   Detection callers set cfg.array.shapes="stacked-circular" and copy the
%   stackedCircular and cylindricalConstraints groups. Existing maxDiameter_m
%   remains a separate planar maximum-pairwise setting.
array.shape = "stacked-circular";
array.numSensors = 16;
array.stackedCircular.numRings = 2;
array.stackedCircular.ringRadius_m = 21.463e-3;
array.stackedCircular.axialSeparation_m = 30e-3;
array.stackedCircular.totalHeight_m = []; % Choose exactly one height parameter.
array.stackedCircular.angularOffset_deg = 0; % Progressive offset per ring.
array.stackedCircular.arrangement = "staggered";
array.cylindricalConstraints.maxRadialDiameter_m = 42.926e-3;
array.cylindricalConstraints.maxAxialHeight_m = 30e-3;
array.cylindricalConstraints.maxPairwiseSeparation_m = Inf; % Optional extra bound.
end
