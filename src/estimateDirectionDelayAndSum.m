function [azimuth_deg, elevation_deg, response, frequency_Hz, processing] = ...
    estimateDirectionDelayAndSum(positions_m, pressure_Pa, sampleRate_Hz, speedOfSound_mps, grid, targetFrequency_Hz)
%ESTIMATEDIRECTIONDELAYANDSUM Joint far-field scan at strongest non-DC FFT bin.
%   Positions N-by-3 m; pressure samples-by-N Pa; response 1-by-D coherence.
%   Planar layouts cannot identify elevation sign; ties retain first direction.
%   Optional targetFrequency_Hz uses an explicitly known tone. NaN preserves
%   legacy dominant-bin selection; never supply simulated truth for an unknown source.
arguments
    positions_m (:,3) double {mustBeFinite, mustBeNonempty}
    pressure_Pa (:,:) double {mustBeFinite}
    sampleRate_Hz (1,1) double {mustBeFinite, mustBePositive}
    speedOfSound_mps (1,1) double {mustBeFinite, mustBePositive}
    grid (1,1) struct
    targetFrequency_Hz (1,1) double = NaN
end
if size(pressure_Pa,2)~=size(positions_m,1)
    error("memsArray:SensorChannelMismatch","Pressure columns must match sensors.");
end
if size(pressure_Pa,1)<4
    error("memsArray:InsufficientSamples","At least four samples are required.");
end
validateDirectionGrid(grid);
if isnan(targetFrequency_Hz)
    [spectrum,frequency_Hz,extraction] = extractFrequencyComponent(pressure_Pa,sampleRate_Hz,"dominant");
else
    [spectrum,frequency_Hz,extraction] = extractFrequencyComponent(pressure_Pa,sampleRate_Hz,"target",targetFrequency_Hz);
end
power = sum(abs(spectrum).^2);
if power==0
    error("memsArray:NoSpectralEnergy","No non-DC spectral energy.");
end
steering = createPlaneWaveSteering(positions_m,frequency_Hz,speedOfSound_mps,grid.directionVectors);
response = abs(applySteeringWeights(spectrum,steering,"sum")).^2/(size(positions_m,1)*power);
selection = selectSteeringWeights(response,steering,"sum");
azimuth_deg = grid.azimuths_deg(selection.index);
elevation_deg = grid.elevations_deg(selection.index);
processing.extraction = extraction;
processing.selection = selection;
processing.zenith_deg = 90-elevation_deg;
processing.planarElevationSignAmbiguous = max(positions_m(:,3))-min(positions_m(:,3))<=1e-12;
processing.scanNormalization = "abs(coherent sum)^2/(N*sum(abs(channel FFT)^2))";
end
