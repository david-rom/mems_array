function cfg = waterHelixStudyConfig(group, packingCount, activeHeight_m)
%WATERHELIXSTUDYCONFIG Nominal free-field water; equal diameter and active height.
%   packingCount is sensors/ring for stacks, samples/turn/PER STRAND for
%   helices. It is not a claim that helices have rings. Total count is fixed.
arguments
    group (1,1) string {mustBeMember(group,["main","stress"])} = "main"
    packingCount (1,1) double {mustBeMember(packingCount,[4,8,16,32])} = 4
    activeHeight_m (1,1) double {mustBeFinite,mustBePositive} = .1
end
cfg = expandedScreeningConfig(group);
cfg.studySize = "water-helix-"+group;
cfg.comparison.configurations = ["stacked-aligned","stacked-staggered","single-helix","double-helix"];
cfg.array.sensorCounts = [16,32,64];
% One 16-sensor planar ring cannot span a nonzero matched stack height.
if packingCount==16, cfg.array.sensorCounts = [32,64]; end
if packingCount==32, cfg.array.sensorCounts = 64; end
cfg.comparison.numRings = cfg.array.sensorCounts/packingCount;
cfg.comparison.stackHeight_m = activeHeight_m;
cfg.source.elevations_deg = [-75,-60,-30,0,30,60,75];
cfg.environment.mediumName = "water";
cfg.environment.speedOfSound_mps = 1480;
cfg.environment.referencePressure_Pa = 1e-6;
cfg.geometryStudy.packingCount = packingCount;
cfg.geometryStudy.definition = "stack sensors/ring; helix samples/turn/per-strand; endpoints span full fixed height";
cfg.geometryStudy.helixHandedness = "right";
cfg.analysis.axisTolerance_deg = 15;
% Disjoint roots across packing counts, groups and individual datasets.
cfg.random.seed = 201200000 + 10000000*log2(packingCount/4) + 100000000*(group=="stress") + 10000*round(1000*activeHeight_m);
cfg.output.directory = fullfile("results","water_helix",compose("packing_%d",packingCount),group);
cfg.provenance.environment = "Nominal homogeneous water c=1480 m/s; not measured tank conditions. NPL sound-speed guidance: https://resource.npl.co.uk/acoustics/techguides/soundpurewater/";
cfg.provenance.comparison = "Water candidates matched at each active height and sensor-position diameter; explicit per-count ring allocation or strand geometry.";
cfg.provenance.sensorCountComparison = "N/packing rings for stacks; helices have no rings. Packing is per-ring or per-turn/PER STRAND, as declared in geometryStudy.";
cfg.provenance.geometry = "Hypothetical 42.926 mm sensor-position diameter and explicitly configured active height. Neither is housing size or a verified PCB layout.";
cfg.provenance.mediumLimits = "Free field only: no membrane/port transfer, tank reflections, casing, sensor response or water attenuation. Pressure amplitude/SNR unchanged; no air-to-water source power equivalence claimed.";
end
