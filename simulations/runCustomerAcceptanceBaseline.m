%RUNCUSTOMERACCEPTANCEBASELINE Run the requirements-oriented benchmark.

simulationDirectory = fileparts(mfilename("fullpath"));
projectRoot = string(fileparts(simulationDirectory));
addpath(fullfile(projectRoot, "config"), fullfile(projectRoot, "src"));

cfg = customerBenchmarkConfig();
results = runCustomerBenchmark(cfg);
writeCustomerBenchmarkOutputs(results, projectRoot);
