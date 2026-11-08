function selected = selectWaterOptimizationCandidate(scores, candidates, method, tolerance_deg)
%SELECTWATEROPTIMIZATIONCANDIDATE Development-only, deterministic selection.
% Minimize mean total angular error, allowing a fixed near-tie tolerance.
% Break near ties by larger worst-direction WNG, then candidate list order.
% Return empty for a method with no eligible candidate (e.g. high-frequency
% gradients). There is no test-score or test-label argument to this function.
arguments
    scores table
    candidates (:,1) struct
    method (1,1) string
    tolerance_deg (1,1) double {mustBeFinite,mustBeNonnegative}
end
selected=repmat(candidates(1),0,1);
keep=scores.method==method & scores.eligible & isfinite(scores.meanAngularError_deg);
valid=scores(keep,:);
if isempty(valid), return; end
best=min(valid.meanAngularError_deg);
valid=valid(valid.meanAngularError_deg<=best+tolerance_deg,:);
[~,order]=sort(valid.minimumWhiteNoiseGain_dB,"descend"); valid=valid(order,:);
id=valid.candidateId(1);
selected=candidates(string({candidates.id})==id);
if numel(selected)~=1, error("memsArray:InvalidOptimizationSelection","Candidate ID is not unique."); end
end
