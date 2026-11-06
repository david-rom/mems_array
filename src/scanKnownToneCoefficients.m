function [statistic_Pa2, selectedIndex] = scanKnownToneCoefficients(coefficients_Pa, steering)
%SCANKNOWNTONECOEFFICIENTS Same mean beamformer as the waveform known-tone scan.
%   Coefficients are N-by-trials peak phasors; steering is N-by-directions.
%   Nonconjugating transpose is the existing steering convention. First max wins.
arguments
    coefficients_Pa (:,:) double {mustBeFinite,mustBeNonempty}
    steering (:,:) double {mustBeFinite,mustBeNonempty}
end
if size(coefficients_Pa,1)~=size(steering,1)
    error("memsArray:ScreeningChannelMismatch","Coefficient and steering channels must match.");
end
response = abs(coefficients_Pa.'*steering/size(steering,1)).^2/2;
[statistic_Pa2,selectedIndex] = max(response,[],2);
end
