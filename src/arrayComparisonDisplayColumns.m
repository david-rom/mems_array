function columns = arrayComparisonDisplayColumns(names, mode)
%ARRAYCOMPARISONDISPLAYCOLUMNS Presentation only; never drops export fields.
arguments
    names (1,:) string
    mode (1,1) string {mustBeMember(mode,["Benchtop","Detection","All columns"])}
end
keys=["configurationId","sensorCount","ringCount","frequency_Hz","inputSNR_dB","trueAzimuth_deg","trueElevation_deg"];
if mode=="All columns", columns=names; return; end
if mode=="Benchtop"
    keys=[keys,"allVerticalErrorMedian_deg","allVerticalErrorP95_deg",...
        "allTotalAngularErrorMedian_deg","allTotalAngularErrorP95_deg",...
        "gainVsReferenceSameBandwidth_dBMedian","planarElevationSignAmbiguous"];
else
    keys=[keys,"detectorType","detectionProbability","detectionLowerBound","detectionUpperBound",...
        "falseAlarmProbability","falseAlarmLowerBound","falseAlarmUpperBound",...
        "numH1","detectionCount","numH0","falseAlarmCount","numCalibrationH0Trials","h0SharedAcrossDirections"];
end
columns=keys(ismember(keys,names));
end
