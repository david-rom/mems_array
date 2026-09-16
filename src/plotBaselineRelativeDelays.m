function figureHandle = plotBaselineRelativeDelays(relativeDelay_us)
%PLOTBASELINERELATIVEDELAYS Plot ideal relative sensor arrival times.
%   FIGUREHANDLE = PLOTBASELINERELATIVEDELAYS(RELATIVEDELAY_US) returns the
%   created figure. RELATIVEDELAY_US contains one delay per sensor.

arguments
    relativeDelay_us (:, 1) double {mustBeFinite, mustBeNonnegative}
end

figureHandle = figure("Name", "Baseline relative arrival times", ...
    "Color", "w");
stem(1:numel(relativeDelay_us), relativeDelay_us, "filled");
grid on;
xlabel("Microphone index");
ylabel("Relative propagation delay (\mus)");
title("Ideal free-field arrival times relative to the earliest microphone");
end
