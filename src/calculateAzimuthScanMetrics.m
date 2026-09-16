function metrics = calculateAzimuthScanMetrics(scanResponse, ...
    candidateAzimuths_deg, distinctPeakSeparation_deg)
%CALCULATEAZIMUTHSCANMETRICS Characterize a circular azimuth scan.
%   SCANRESPONSE is interpreted as power. The distinct peak excludes a
%   circular neighborhood around the global peak. Beamwidth is the
%   contiguous half-power width containing the global peak.

arguments
    scanResponse (1, :) double {mustBeFinite, mustBeNonnegative}
    candidateAzimuths_deg (1, :) double {mustBeFinite}
    distinctPeakSeparation_deg (1, 1) double ...
        {mustBeFinite, mustBeNonnegative}
end

if numel(scanResponse) ~= numel(candidateAzimuths_deg)
    error("memsArray:ScanGridSizeMismatch", ...
        "scanResponse and candidateAzimuths_deg must have equal lengths.");
end
if numel(scanResponse) < 3
    error("memsArray:ScanGridTooSmall", ...
        "At least three scan angles are required.");
end

scanStep_deg = median(diff(candidateAzimuths_deg));
if scanStep_deg <= 0 || any(abs(diff(candidateAzimuths_deg) - ...
        scanStep_deg) > 1e-9)
    error("memsArray:NonuniformScanGrid", ...
        "candidateAzimuths_deg must be a strictly increasing uniform grid.");
end

[peakValue, peakIdx] = max(scanResponse);
peakAzimuth_deg = candidateAzimuths_deg(peakIdx);
circularDistance_deg = abs(mod(candidateAzimuths_deg - ...
    peakAzimuth_deg + 180, 360) - 180);
distinctMask = circularDistance_deg > distinctPeakSeparation_deg;
if any(distinctMask)
    secondPeak = max(scanResponse(distinctMask));
else
    secondPeak = NaN;
end

if peakValue > 0 && isfinite(secondPeak) && secondPeak > 0
    peakToSidelobeRatio_dB = 10 * log10(peakValue / secondPeak);
elseif peakValue > 0 && secondPeak == 0
    peakToSidelobeRatio_dB = Inf;
else
    peakToSidelobeRatio_dB = NaN;
end

aboveHalfPower = scanResponse >= peakValue / 2;
numAngles = numel(scanResponse);
numAbove = 1;
offset = 1;
while offset < numAngles && aboveHalfPower(mod(peakIdx - 1 + offset, ...
        numAngles) + 1)
    numAbove = numAbove + 1;
    offset = offset + 1;
end
offset = 1;
while numAbove < numAngles && aboveHalfPower(mod(peakIdx - 1 - offset, ...
        numAngles) + 1)
    numAbove = numAbove + 1;
    offset = offset + 1;
end

metrics.normalizedPeak = peakValue;
metrics.secondHighestDistinctPeak = secondPeak;
metrics.peakToSidelobeRatio_dB = peakToSidelobeRatio_dB;
metrics.beamwidth3dB_deg = min(360, numAbove * scanStep_deg);
end
