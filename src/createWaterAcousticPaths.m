function paths = createWaterAcousticPaths(cfg, positions_m, azimuth_deg, elevation_deg, scenario)
%CREATEWATERACOUSTICPATHS Direct spherical source, controlled echo or 6 images.
% Delays are exact seconds from source emission, not integer-sample delays.
% Amplitudes are RMS Pa for the specified source RMS pressure at 1 m.
% Controlled echo ratio is signed pressure relative to direct array-center
% pressure. Tank images use signed boundary pressure coefficients and 1/r.
arguments
    cfg (1,1) struct
    positions_m (:,3) double {mustBeFinite,mustBeNonempty}
    azimuth_deg (1,1) double {mustBeFinite}
    elevation_deg (1,1) double {mustBeFinite}
    scenario (1,1) struct
end
c = cfg.environment.speedOfSound_mps;
u = [cosd(elevation_deg)*cosd(azimuth_deg),cosd(elevation_deg)*sind(azimuth_deg),sind(elevation_deg)];
source = cfg.source.range_m*u;
distance = sqrt(sum((positions_m-source).^2,2)).';
if any(distance<=0), error("memsArray:SourceAtSensor","Source cannot coincide with a sensor."); end
paths.delay_s = distance/c;
paths.amplitudeRms_Pa = cfg.signal.amplitudeRmsAt1m_Pa./distance;
paths.labels = "direct";
paths.centerArrival_s = cfg.source.range_m/c;
paths.centerDelays_s = paths.centerArrival_s;
if scenario.reflectionModel == "echo"
    az = azimuth_deg+scenario.echoAzimuthOffset_deg; el = scenario.echoElevation_deg;
    echoU = [cosd(el)*cosd(az),cosd(el)*sind(az),sind(el)];
    arrival = paths.centerArrival_s+scenario.echoDelay_s;
    paths.delay_s(2,:) = arrival-(positions_m*echoU.').'/c;
    paths.amplitudeRms_Pa(2,:) = cfg.signal.amplitudeRmsAt1m_Pa/cfg.source.range_m*scenario.echoPressureRatio;
    paths.labels(2) = "controlled-plane-echo";
    paths.centerDelays_s(2) = arrival;
elseif scenario.reflectionModel == "tank"
    center = cfg.tank.arrayCenter_m;
    source = source+center; sensors = positions_m+center;
    lengths = cfg.tank.dimensions_m;
    if any(source<=0 | source>=lengths) || any(any(sensors<=0 | sensors>=lengths))
        error("memsArray:OutsideTank","Source and every sensor must lie strictly inside the tank.");
    end
    labels = ["x-low","x-high","y-low","y-high","bottom","surface"];
    for wall = 1:6
        axisIndex = ceil(wall/2); image = source;
        if mod(wall,2)==1, image(axisIndex)=-source(axisIndex);
        else, image(axisIndex)=2*lengths(axisIndex)-source(axisIndex); end
        d = sqrt(sum((sensors-image).^2,2)).';
        paths.delay_s(wall+1,:) = d/c;
        paths.amplitudeRms_Pa(wall+1,:) = cfg.signal.amplitudeRmsAt1m_Pa*cfg.tank.pressureReflectionCoefficients(wall)./d;
        paths.centerDelays_s(wall+1) = norm(image-center)/c;
        paths.labels(wall+1) = labels(wall);
    end
elseif scenario.reflectionModel ~= "none"
    error("memsArray:InvalidReflectionModel","Use none, echo or tank.");
end
% A zero pressure coefficient means no physical reflected arrival.
keep = any(paths.amplitudeRms_Pa~=0,2);
paths.delay_s = paths.delay_s(keep,:);
paths.amplitudeRms_Pa = paths.amplitudeRms_Pa(keep,:);
paths.labels = paths.labels(keep);
paths.centerDelays_s = paths.centerDelays_s(keep);
paths.firstReflectionExtraDelay_s = Inf;
if size(paths.delay_s,1)>1
    paths.firstReflectionExtraDelay_s = min(paths.centerDelays_s(2:end))-paths.centerArrival_s;
end
end
