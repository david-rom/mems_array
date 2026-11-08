function candidates = createWaterOptimizationCandidates(cfg)
%CREATEWATEROPTIMIZATIONCANDIDATES Fixed search, never derived from test data.
arguments
    cfg (1,1) struct
end
base = struct(id="",method="",fourierOrder=Inf,covarianceLoading=.05, ...
    gradientRidge=1e-3,minimumWhiteNoiseGain_dB=0);
candidates = repmat(base,0,1);
for method = ["delay-and-sum","fourier-full"]
    item = base; item.id=method; item.method=method;
    candidates(end+1,1)=item; %#ok<AGROW>
end
for loading = cfg.optimization.covarianceLoadings
    item=base; item.method="sensor-whitened"; item.covarianceLoading=loading;
    item.id=compose("sensor_l%g",loading); candidates(end+1,1)=item; %#ok<AGROW>
    for order = cfg.optimization.fourierOrders
        item.method="fourier-tuned"; item.fourierOrder=order;
        item.id=compose("fourier_o%g_l%g",order,loading); candidates(end+1,1)=item; %#ok<AGROW>
    end
    % Invertible changes of the four gradient feature coordinates cancel
    % in a correctly covariance-weighted match. Do not tune a redundant ridge.
    item=base; item.method="gradient-likelihood";
    item.covarianceLoading=loading;
    item.id=compose("gradient_l%g",loading); candidates(end+1,1)=item; %#ok<AGROW>
end
for ridge = cfg.optimization.gradientRidges
    for floor_dB = cfg.optimization.minimumWhiteNoiseGains_dB
        item=base; item.method="differential-tuned";
        item.gradientRidge=ridge; item.minimumWhiteNoiseGain_dB=floor_dB;
        item.id=compose("differential_r%g_g%g",ridge,floor_dB);
        candidates(end+1,1)=item; %#ok<AGROW>
    end
end
end
