function observation = readHydrophoneAcquisition(file, acquisitionIndex)
%READHYDROPHONEACQUISITION Read one acquisition as samples-by-channels.
%   No gain conversion, resampling, filtering, geometry or source labels added.
arguments
    file (1,1) string
    acquisitionIndex (1,1) double {mustBeInteger,mustBePositive}
end
metadata = hydrophoneRecordingMetadata(file);
if acquisitionIndex>metadata.numAcquisitions
    error("memsArray:InvalidAcquisitionIndex","Acquisition index exceeds available records.");
end
recording = matfile(file);
pressure = zeros(metadata.samplesPerAcquisition,metadata.numChannels);
for k = 1:metadata.numChannels
    variable = char(metadata.channelVariables(k));
    pressure(:,k) = double(recording.(variable)(acquisitionIndex,1:metadata.samplesPerAcquisition)).';
end
observation.pressure = pressure;
observation.sampleRate_Hz = metadata.sampleRate_Hz;
observation.pressureUnit = metadata.pressureUnit;
observation.acquisitionIndex = acquisitionIndex;
observation.origin = "recorded; source/background mixture unknown";
observation.metadata = metadata;
end
