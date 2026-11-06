function report = inspectHydrophoneRecording(file, outputDirectory, fftLength)
%INSPECTHYDROPHONERECORDING Bounded-memory descriptive recording assessment.
%   Never estimates clean/noise SNR, sensor coordinates or true directions.
arguments
    file (1,1) string
    outputDirectory (1,1) string
    fftLength (1,1) double {mustBeInteger,mustBeGreaterThanOrEqual(fftLength,4)} = 8192
end
metadata = hydrophoneRecordingMetadata(file);
if mod(fftLength,2)~=0, error("memsArray:OddRecordingFFT","FFT length must be even."); end
if ~isfolder(outputDirectory), mkdir(outputDirectory); end
recording = matfile(file);
n = metadata.numAcquisitions; channels = metadata.numChannels;
acquisitionIndex = repmat((1:n).',channels,1);
channelIndex = repelem((1:channels).',n);
levels = table(acquisitionIndex,channelIndex);
levels.acquisitionNumber = NaN(n*channels,1);
levels.depth_ft = NaN(n*channels,1);
levels.timestamp_unix_s = NaN(n*channels,1);
levels.gainIndex = NaN(n*channels,1);
levels.meanStoredUnits = NaN(n*channels,1);
levels.rmsStoredUnits = NaN(n*channels,1);
levels.acRmsStoredUnits = NaN(n*channels,1);
levels.peakAbsoluteStoredUnits = NaN(n*channels,1);
levels.nonfiniteSampleCount = zeros(n*channels,1);
names = string({metadata.inventory.name});
for pair = ["acquisition_number","depth_ft","timestamp_unix_s";"acquisitionNumber","depth_ft","timestamp_unix_s"]
    if ismember(pair(1),names)
        value = recording.(char(pair(1)));
        if numel(value)~=n, error("memsArray:RecordingMetadataShape","Metadata length does not match acquisitions."); end
        levels.(pair(2)) = repmat(double(value(:)),channels,1);
    end
end
if ismember("gain_indices",names)
    gains = recording.gain_indices;
    if ~isequal(size(gains),[n,channels]), error("memsArray:RecordingMetadataShape","Gain matrix must match acquisitions/channels."); end
    levels.gainIndex = double(gains(:));
end
hasRate = isfinite(metadata.sampleRate_Hz);
density = zeros(fftLength/2+1,channels); segmentCounts = zeros(channels,1);
for channel = 1:channels
    variable = char(metadata.channelVariables(channel));
    for first = 1:32:n
        last = min(first+31,n); index = first:last;
        values = double(recording.(variable)(index,1:metadata.samplesPerAcquisition));
        rows = (channel-1)*n+index;
        levels.nonfiniteSampleCount(rows) = sum(~isfinite(values),2);
        valid = all(isfinite(values),2);
        goodRows = rows(valid); goodValues = values(valid,:);
        levels.meanStoredUnits(goodRows) = mean(goodValues,2);
        levels.rmsStoredUnits(goodRows) = sqrt(mean(goodValues.^2,2));
        levels.acRmsStoredUnits(goodRows) = sqrt(mean((goodValues-mean(goodValues,2)).^2,2));
        levels.peakAbsoluteStoredUnits(goodRows) = max(abs(goodValues),[],2);
        if hasRate
            [frequencies,chunkDensity,count] = calculateRecordingSpectrum(values,metadata.sampleRate_Hz,fftLength);
            if count>0
                density(:,channel) = density(:,channel)+chunkDensity*count;
                segmentCounts(channel) = segmentCounts(channel)+count;
            end
        end
    end
    fprintf("Inspected hydrophone %d/%d: %d acquisitions.\n",channel,channels,n);
end
report.metadata = metadata; report.levels = levels;
report.sourceFile = file; report.sourceSHA256 = recordingChecksum(file);
sourceRoot = string(fileparts(mfilename("fullpath")));
report.runMetadata = createRunMetadata(string(fileparts(sourceRoot)));
report.processingVersion = "hydrophone-descriptive-v1";
sourceFiles = ["hydrophoneRecordingMetadata.m","readHydrophoneAcquisition.m", ...
    "calculateRecordingSpectrum.m","inspectHydrophoneRecording.m"];
report.processingSource = cell(numel(sourceFiles),2);
for k = 1:numel(sourceFiles)
    report.processingSource{k,1} = sourceFiles(k);
    report.processingSource{k,2} = fileread(fullfile(sourceRoot,sourceFiles(k)));
end
report.fftLength = fftLength; report.segmentCounts = segmentCounts;
report.spectrum = table();
if hasRate
    density = density./segmentCounts.';
    report.spectrum = array2table([frequencies,density],VariableNames=["frequency_Hz",compose("channel%d_density",1:channels)]);
    writetable(report.spectrum,fullfile(outputDirectory,"recording_spectrum.csv"));
end
writetable(levels,fullfile(outputDirectory,"recording_levels.csv"));
save(fullfile(outputDirectory,"recording_assessment.mat"),"report");
plotRecording(report,outputDirectory);
fid = fopen(fullfile(outputDirectory,"READ_ME.md"),"w");
if fid<0, error("memsArray:RecordingReportWrite","Cannot write recording assessment."); end
cleanup = onCleanup(@()fclose(fid));
fprintf(fid,"# Recorded hydrophone assessment\n\n%d channels; %d acquisitions; %d samples per acquisition. File-declared sample rate %.9g Hz; pressure unit %s; gain setting %s. These metadata are read from the file, not independently verified calibration.\n\n",channels,n,metadata.samplesPerAcquisition,metadata.sampleRate_Hz,metadata.pressureUnit,metadata.gainSetting);
fprintf(fid,"Original file unchanged. SHA-256: %s.\n\n",report.sourceSHA256);
fprintf(fid,"Levels use complete finite acquisitions. RMS includes DC; AC RMS removes each acquisition mean. Nonfinite acquisitions are counted and their level estimates remain NaN. Gain indices are retained without inventing another gain correction.\n\n");
fprintf(fid,"Spectrum: one-sided mean periodogram, periodic Hann window, FFT length %d, no overlap, mean removed per segment; density in stored-unit squared/Hz. All complete segments of all finite acquisitions used. Trailing incomplete segments discarded. Counts per channel: %s. No resampling or filtering.\n\n",fftLength,mat2str(segmentCounts.'));
fprintf(fid,"The overview waveform displays the first acquisition, subsampled to approximately 4000 plotted points per channel for file size; statistics and spectra use the original samples. This display subsampling is not an anti-aliased resampled recording.\n\n");
fprintf(fid,"Useful for recording-level, spectral and depth-associated descriptions. A spectral peak is not automatically the desired source; total recorded pressure is not noise-only or clean-signal pressure. SNR is not identifiable without source/background separation or an explicitly validated model.\n\n");
fprintf(fid,"No sensor coordinates, source directions, source/background labels or independently verified calibration were supplied. This assessment cannot validate direction accuracy, infer the number of sensors needed, select a real operating SNR range, or transfer hydrophone performance to MEMS microphones. No recorded waveform is silently injected as clean signal or independent noise.\n\n");
fprintf(fid,"Next metadata needed: original acquisition configuration, hydrophone positions/channel order, gain/calibration conversion, sound-speed/environment information and source-on/background intervals. Acquisition timestamps alone do not determine the within-acquisition sample rate.\n");
end

function hash = recordingChecksum(file)
digest = java.security.MessageDigest.getInstance('SHA-256');
stream = java.security.DigestInputStream(java.io.FileInputStream(char(file)),digest);
cleanup = onCleanup(@()stream.close());
buffer = zeros(1,1048576,'int8');
while stream.read(buffer,0,numel(buffer))~=-1
end
bytes = typecast(int8(digest.digest()),'uint8');
hash = lower(string(reshape(dec2hex(bytes,2).',1,[])));
end

function plotRecording(report,directory)
fig = figure(Visible="off",Color="white",Position=[100,100,1200,800]);
palette = [0,.447,.741;.85,.325,.098;.466,.674,.188;.494,.184,.556; ...
    .301,.745,.933;.635,.078,.184;.15,.15,.15;.7,.5,.2];
set(fig,DefaultAxesColorOrder=palette,DefaultLegendColor="white",DefaultLegendTextColor="black");
cleanup = onCleanup(@()close(fig));
tiles = tiledlayout(fig,2,2); title(tiles,"Recorded hydrophones: descriptive assessment",Color="black");
subtitle(tiles,"File-declared units; calibration unverified; source/background mixture unknown",Color="black");
ax = nexttile(tiles); hold(ax,"on");
for channel = 1:report.metadata.numChannels
    rows = report.levels(report.levels.channelIndex==channel,:);
    plot(ax,rows.acquisitionIndex,rows.acRmsStoredUnits,DisplayName="Channel "+channel);
end
xlabel(ax,"Acquisition index"); ylabel(ax,"AC RMS (stored units)"); grid(ax,"on"); legend(ax,Location="best");
ax = nexttile(tiles);
plot(ax,report.levels.acquisitionIndex(1:report.metadata.numAcquisitions),report.levels.depth_ft(1:report.metadata.numAcquisitions));
xlabel(ax,"Acquisition index"); ylabel(ax,"File-declared depth (ft)"); grid(ax,"on");
ax = nexttile(tiles);
if ~isempty(report.spectrum)
    plot(ax,report.spectrum.frequency_Hz/1000,10*log10(report.spectrum{:,2:end}));
    xlabel(ax,"Frequency (kHz)"); ylabel(ax,"PSD (dB re 1 stored-unit^2/Hz)"); grid(ax,"on");
end
ax = nexttile(tiles);
observation = readHydrophoneAcquisition(report.sourceFile,1);
x = (0:size(observation.pressure,1)-1).'; label = "Sample index (zero based)";
if isfinite(observation.sampleRate_Hz), x = 1000*x/observation.sampleRate_Hz; label = "Within-acquisition time (ms)"; end
displayIndex = 1:max(1,ceil(numel(x)/4000)):numel(x);
plot(ax,x(displayIndex),observation.pressure(displayIndex,:)); xlabel(ax,label); ylabel(ax,"First acquisition (stored units)"); grid(ax,"on");
axesList = findall(fig,"Type","axes"); set(axesList,Color="white",XColor="black",YColor="black");
exportgraphics(fig,fullfile(directory,"recording_overview.png"),Resolution=160);
exportgraphics(fig,fullfile(directory,"recording_overview.pdf"),ContentType="vector");
end
