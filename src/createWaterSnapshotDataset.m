function data = createWaterSnapshotDataset(cfg, geometry, stage, partition, deviceId, snapshotCount, seed)
%CREATEWATERSNAPSHOTDATASET Matched N x K x record peak-phasor observations.
% Repeated controlled bursts have identical carrier phase (integer-cycle
% period), fixed device errors, and independent noise between bursts. Echoes
% are coherent with the target. A continuous independent narrowband nuisance
% has Gaussian coefficients independent between snapshots and remains in H0.
% Nested full/early gates share projected noise and nuisance realizations.
arguments
    cfg (1,1) struct
    geometry (1,1) struct
    stage (1,1) struct
    partition (1,1) string {mustBeMember(partition,["development","evaluation"])}
    deviceId (1,1) double {mustBeInteger,mustBePositive}
    snapshotCount (1,1) double {mustBeInteger,mustBeGreaterThanOrEqual(snapshotCount,2)}
    seed (1,1) double {mustBeInteger,mustBeNonnegative}
end
settings = cfg.(partition); n = geometry.sensorCount;
hardware = createWaterHardwareErrors(n,stage,settings.deviceSeedBase+deviceId);
p = geometry.sensorPositions_m+hardware.positionError_m;
f = cfg.signal.frequencies_Hz; k = 2*pi*f/cfg.environment.speedOfSound_mps;
response = hardware.gain.*exp(1i*hardware.phase_rad-1i*2*pi*f*hardware.delay_s);
rho = stage.noiseCorrelationFraction;
spatial = (1-rho)*eye(n)+rho*ones(n);
if stage.noiseCorrelationModel=="diffuse"
    d = sqrt(sum((reshape(p,n,1,3)-reshape(p,1,n,3)).^2,3));
    kd = k*d; sincMatrix = ones(n); mask = kd~=0;
    sincMatrix(mask) = sin(kd(mask))./kd(mask);
    spatial = (1-rho)*eye(n)+rho*sincMatrix;
end
noiseRms = cfg.signal.amplitudeRmsAt1m_Pa*10^(-cfg.noise.inputSNR_dB/20);
selfFraction = cfg.noise.selfNoiseFraction;
noiseCovariance = noiseRms^2*((1-selfFraction)*(response.*spatial.*response')+selfFraction*eye(n));
[v,e] = eig((noiseCovariance+noiseCovariance')/2,"vector");
noiseRoot = v*diag(sqrt(max(real(e),0)));
u = [cosd(stage.interferenceElevation_deg)*cosd(stage.interferenceAzimuth_deg); ...
    cosd(stage.interferenceElevation_deg)*sind(stage.interferenceAzimuth_deg);sind(stage.interferenceElevation_deg)];
nuisance = response.*exp(1i*k*p*u)*sqrt(2*noiseRms^2*10^(stage.interferenceINR_dB/10));
mf = round(cfg.snapshot.duration_s*cfg.sampling.sampleRate_Hz);
mg = round(cfg.snapshot.gateDuration_s*cfg.sampling.sampleRate_Hz);
counts = [cfg.snapshot.numTraining,settings.numCalibrationH0,settings.numEvaluationH0, ...
    size(settings.directions_deg,1)*settings.numH1PerDirection];
data.full = cell(1,4); data.gate = cell(1,4);
for role = 1:4
    stream = RandStream("mt19937ar",Seed=seed+role-1);
    if role==1, columns=counts(role); else, columns=snapshotCount*counts(role); end
    z = @(rows,cols)(randn(stream,rows,cols)+1i*randn(stream,rows,cols))/sqrt(2);
    gate = sqrt(4/mg)*(noiseRoot*z(n,columns));
    rest = sqrt(4/(mf-mg))*(noiseRoot*z(n,columns));
    interference = nuisance*z(1,columns);
    full = (mg*gate+(mf-mg)*rest)/mf+interference;
    gate = gate+interference;
    if role==4 && stage.secondaryPressureRatio>0
        % A second source belongs to the H1 source scene; unlike persistent
        % interference it is absent from nuisance fitting and H0.
        secondary=response.*exp(1i*k*p*u)*sqrt(2)*cfg.signal.amplitudeRmsAt1m_Pa ...
            /cfg.source.range_m*stage.secondaryPressureRatio*z(1,columns);
        full=full+secondary; gate=gate+secondary;
    end
    if role~=1
        full=reshape(full,n,snapshotCount,counts(role));
        gate=reshape(gate,n,snapshotCount,counts(role));
    end
    data.full{role}=full; data.gate{role}=gate;
end
directions = settings.directions_deg; dCount = size(directions,1);
data.directFull = zeros(n,dCount); data.echoFull = zeros(n,dCount);
data.directGate = zeros(n,dCount); data.echoGate = zeros(n,dCount);
data.gateBeforeReflection = false(dCount,1);
data.knownArrivalCount = zeros(dCount,1);
for d = 1:dCount
    paths = createWaterAcousticPaths(cfg,p,directions(d,1),directions(d,2),stage);
    direct = paths; direct.delay_s=paths.delay_s(1,:);
    direct.amplitudeRms_Pa=paths.amplitudeRms_Pa(1,:);
    [allFull,~] = projectWaterBurst(cfg,paths,f,cfg.snapshot.duration_s,stage,hardware);
    [allGate,details] = projectWaterBurst(cfg,paths,f,cfg.snapshot.gateDuration_s,stage,hardware);
    data.directFull(:,d) = projectWaterBurst(cfg,direct,f,cfg.snapshot.duration_s,stage,hardware);
    data.directGate(:,d) = projectWaterBurst(cfg,direct,f,cfg.snapshot.gateDuration_s,stage,hardware);
    data.echoFull(:,d)=allFull-data.directFull(:,d);
    data.echoGate(:,d)=allGate-data.directGate(:,d);
    data.gateBeforeReflection(d)=details.windowBeforeFirstReflection;
    data.knownArrivalCount(d)=size(paths.delay_s,1)+(stage.secondaryPressureRatio>0);
end
data.truthIndex = repelem((1:dCount).',settings.numH1PerDirection);
data.backgroundFull = data.full{4}; data.backgroundGate = data.gate{4};
data.full{4}=data.full{4}+reshape(data.directFull(:,data.truthIndex)+data.echoFull(:,data.truthIndex),n,1,[]);
data.gate{4}=data.gate{4}+reshape(data.directGate(:,data.truthIndex)+data.echoGate(:,data.truthIndex),n,1,[]);
data.directions_deg=directions; data.hardware=hardware; data.seeds=seed+(0:3);
% A declared H1 arrival-count assumption is held fixed for H0 too. Passing
% zero target count only on H0 would leak the hypothesis to the detector.
data.assumedArrivalCount=max(data.knownArrivalCount);
data.nuisanceDirection_deg=[stage.interferenceAzimuth_deg,stage.interferenceElevation_deg];
data.hasNuisance=isfinite(stage.interferenceINR_dB) || stage.secondaryPressureRatio>0;
data.snapshotCount=snapshotCount; data.partition=partition;
% Diagnostic truth only: never passed to fitting, scanning or tuning.
data.diagnosticFullCovariance=4/mf*noiseCovariance+nuisance*nuisance';
data.diagnosticGateCovariance=4/mg*noiseCovariance+nuisance*nuisance';
end
