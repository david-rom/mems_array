function [statistic_Pa2, processing] = evaluateDirectionalDetectionStatistic(detectorType, pressure_Pa, sampleRate_Hz, targetFrequency_Hz, positions_m, speedOfSound_mps, grid)
%EVALUATEDIRECTIONALDETECTIONSTATISTIC Known-tone power with an opt-in 3D scan.
%   Non-beamformed methods use the unchanged legacy implementation. The full
%   joint scan maximum must also be used for independent H0 calibration.
arguments
    detectorType (1,1) string {mustBeMember(detectorType,["multichannel-energy","beamformed-target-bin","target-bin-energy"])}
    pressure_Pa (:,:) double {mustBeFinite}
    sampleRate_Hz (1,1) double {mustBeFinite, mustBePositive}
    targetFrequency_Hz (1,1) double {mustBeFinite, mustBePositive}
    positions_m (:,3) double {mustBeFinite, mustBeNonempty}
    speedOfSound_mps (1,1) double {mustBeFinite, mustBePositive}
    grid (1,1) struct
end
validateDirectionGrid(grid);
if detectorType~="beamformed-target-bin"
    [statistic_Pa2,processing] = evaluateDetectionStatistic(detectorType,pressure_Pa,...
        sampleRate_Hz,targetFrequency_Hz,positions_m,speedOfSound_mps,grid.azimuths_deg);
    return
end
if size(pressure_Pa,2)~=size(positions_m,1)
    error("memsArray:SensorChannelMismatch","Pressure columns must match sensors.");
end
if targetFrequency_Hz>=sampleRate_Hz/2
    error("memsArray:FrequencyAtOrAboveNyquist","Target must be below Nyquist.");
end
[coefficients,~,extraction] = extractFrequencyComponent(pressure_Pa,sampleRate_Hz,"target",targetFrequency_Hz);
steering = createPlaneWaveSteering(positions_m,targetFrequency_Hz,speedOfSound_mps,grid.directionVectors);
response = abs(applySteeringWeights(coefficients,steering,"mean")).^2;
selection = selectSteeringWeights(response,steering,"mean");
statistic_Pa2 = selection.peakResponse/2;
processing.detectorType = detectorType;
processing.extraction = extraction;
processing.selection = selection;
processing.selectedAzimuth_deg = grid.azimuths_deg(selection.index);
processing.selectedElevation_deg = grid.elevations_deg(selection.index);
processing.selectedZenith_deg = 90-processing.selectedElevation_deg;
end
