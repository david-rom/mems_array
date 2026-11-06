function identities = createArrayComparisonBlockIdentities(cfg)
%CREATEARRAYCOMPARISONBLOCKIDENTITIES Total-count by stacked-ring-count manifest.
%   Planar references run once per total count, not once per stack ring count.
arguments
    cfg (1,1) struct
end
layouts = cfg.comparison.configurations;
numLayouts = sum(~startsWith(layouts,"stacked")) + ...
    sum(startsWith(layouts,"stacked"))*numel(cfg.comparison.numRings);
count = numLayouts*numel(cfg.array.sensorCounts)*numel(cfg.signal.frequencies_Hz)*numel(cfg.noise.inputSNR_dB);
identities = table((1:count).',repmat("",count,1),zeros(count,1),zeros(count,1),zeros(count,1),zeros(count,1),...
    VariableNames=["blockIndex","configurationId","sensorCount","frequency_Hz","inputSNR_dB","ringCount"]);
k=0;
for id=layouts
    rings=1;
    if id=="multiple-ring", rings=2; end
    if startsWith(id,"stacked"), rings=cfg.comparison.numRings; end
    for n=cfg.array.sensorCounts
        for ringCount=rings
            for f=cfg.signal.frequencies_Hz
                for snr=cfg.noise.inputSNR_dB
                    k=k+1; identities(k,:)={k,id,n,f,snr,ringCount};
                end
            end
        end
    end
end
end
