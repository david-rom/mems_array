function exportSavedStudyResults(resultsFile, studyType, outputDirectory)
%EXPORTSAVEDSTUDYRESULTS Regenerate current descriptive outputs from saved MAT data.
%   Uses saved configuration and numerical values, with no new random draws.
%   Optional output directory overrides only the export location. Historical
%   results without a descriptive schema require explicit migration first.
arguments
    resultsFile (1, 1) string
    studyType (1, 1) string {mustBeMember(studyType, ["detection", "design"])}
    outputDirectory (1, 1) string = ""
end
saved = load(resultsFile, "results");
if ~isfield(saved, "results") || ~isfield(saved.results, "performance")
    error("memsArray:UnsupportedSavedStudy", ...
        "Saved data lacks descriptive results; preserve it and migrate explicitly.");
end
results = saved.results;
if strlength(outputDirectory) > 0
    results.configuration.output.directory = outputDirectory;
end
projectRoot = string(fileparts(fileparts(mfilename("fullpath"))));
switch studyType
    case "detection"
        if ~isfield(results, "calibrationTrials") || ~isfield(results, "snrResponse")
            error("memsArray:SavedStudyTypeMismatch", "Expected a descriptive detection study.");
        end
        writeDetectionStudyOutputs(results, projectRoot);
    case "design"
        if ~isfield(results, "marginalReturns") || ~isfield(results, "representativeScans")
            error("memsArray:SavedStudyTypeMismatch", "Expected a descriptive design study.");
        end
        writeDesignStudyOutputs(results, projectRoot);
end
end
