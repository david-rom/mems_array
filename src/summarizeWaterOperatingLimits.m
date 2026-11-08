function limits = summarizeWaterOperatingLimits(summary,cfg)
%SUMMARIZEWATEROPERATINGLIMITS Conservative observed grid crossings, no fit.
% A level passes only if every noise replicate passes all declared interval
% criteria. A sustained crossing must pass at that and every higher tested
% level. Never extrapolates outside the tested grid or reports absolute SPL.
arguments
    summary table
    cfg (1,1) struct
end
indices=unique(summary.caseGroupIndex); rows=cell(numel(indices),1);
for k=1:numel(indices)
    subset=summary(summary.caseGroupIndex==indices(k),:);
    levels=unique(subset.sourceReferenceSNR_dB); passes=false(size(levels));
    if ~isequal(levels,sort(cfg.operating.sourceReferenceSNRs_dB(:)))
        error("memsArray:OperatingMissingLevel","Every declared source level must be present.");
    end
    t=cfg.operating.targets;
    for j=1:numel(levels)
        s=subset(subset.sourceReferenceSNR_dB==levels(j),:);
        if height(s)~=numel(cfg.operating.noiseReplicateIds) || ...
                ~isequal(sort(s.noiseReplicateId),sort(cfg.operating.noiseReplicateIds(:)))
            error("memsArray:OperatingMissingReplicate","Every level must include all declared noise replicates.");
        end
        passes(j)=all(s.pdLower95>=t.pdLower95 & s.jointRateLower95>=t.jointLower95 & s.pfaUpper95<=t.pfaUpper95);
    end
    sustained=false(size(passes));
    for j=1:numel(passes), sustained(j)=all(passes(j:end)); end
    first=find(sustained,1); lower=NaN; upper=NaN;
    if isempty(first)
        status="not-demonstrated-on-tested-grid";
    elseif first==1
        status="met-at-lowest-tested-level"; upper=levels(1);
    else
        status="bracketed-on-tested-grid"; lower=levels(first-1); upper=levels(first);
    end
    row=subset(1,["caseGroupIndex","configurationId","frequency_Hz","conditionId","range_m", ...
        "burstDuration_s","gateDuration_s","gateOffset_s"]);
    row.status=status; row.lowerTestedSNR_dB=lower; row.upperTestedSNR_dB=upper;
    row.numTestedLevels=numel(levels); row.numPassingLevels=sum(passes);
    row.nonmonotonicPassPattern=any(diff(double(passes))<0);
    rows{k}=row;
end
limits=vertcat(rows{:});
end
