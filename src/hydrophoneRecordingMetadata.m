function metadata = hydrophoneRecordingMetadata(file)
%HYDROPHONERECORDINGMETADATA Inspect named channels and HDF5 acquisition attributes.
%   File labels describe units; they do not verify hydrophone calibration.
arguments
    file (1,1) string
end
assert(isfile(file),"memsArray:MissingRecording","Recording file not found.");
inventory = whos("-file",file);
names = string({inventory.name});
channels = names(~cellfun(@isempty,regexp(cellstr(names),'^hydrophone_[0-9]+_pa$','once')));
if isempty(channels), error("memsArray:MissingHydrophoneChannels","No hydrophone_N_pa channel variables."); end
numbers = str2double(extractBetween(channels,"hydrophone_","_pa"));
[numbers,order] = sort(numbers); channels = channels(order);
if ~isequal(numbers,1:numel(channels))
    error("memsArray:NoncontiguousHydrophoneChannels","Hydrophone channel numbers must start at 1 and be contiguous.");
end
recording = matfile(file);
dimensions = size(recording,char(channels(1)));
if numel(dimensions)~=2 || any(dimensions<1)
    error("memsArray:InvalidHydrophoneShape","Expected acquisitions-by-samples channel matrices.");
end
for channel = channels
    entry = inventory(names==channel);
    if ~isequal(size(recording,char(channel)),dimensions) || ~ismember(string(entry.class),["single","double"])
        error("memsArray:InvalidHydrophoneShape","All pressure channels must be matching floating-point matrices.");
    end
end
metadata.inventory = inventory;
metadata.channelVariables = channels;
metadata.numChannels = numel(channels);
metadata.numAcquisitions = dimensions(1);
metadata.samplesPerAcquisition = dimensions(2);
metadata.sampleRate_Hz = NaN;
metadata.pressureUnit = "unknown";
metadata.gainSetting = "unknown";
metadata.attributes = struct();
try
    info = h5info(file);
    for k = 1:numel(info.Attributes)
        name = string(info.Attributes(k).Name);
        metadata.attributes.(matlab.lang.makeValidName(name)) = info.Attributes(k).Value;
        switch name
            case "raw_sample_rate_hz"
                value = double(info.Attributes(k).Value);
                validateattributes(value,"double",{"scalar","finite","positive"});
                metadata.sampleRate_Hz = value;
            case "pressure_unit"
                metadata.pressureUnit = string(info.Attributes(k).Value);
            case "gain_setting"
                metadata.gainSetting = string(info.Attributes(k).Value);
        end
    end
catch exception
    if ~startsWith(string(exception.identifier),"MATLAB:imagesci:")
        rethrow(exception);
    end
    % Non-HDF5 MAT files have no root attributes; physical scale stays unknown.
end
metadata.calibrationVerified = false;
metadata.sensorPositionsKnown = false;
metadata.sourceBackgroundLabelsKnown = false;
end
