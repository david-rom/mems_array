function weights = waterMvdrWeights(covariance, manifold)
%WATERMVDRWEIGHTS Hermitian convention y=W'*X; unity nominal response.
% Covariance is N x N Pa^2, manifold N x G, weights N x G. No explicit inverse.
arguments
    covariance (:,:) double {mustBeFinite,mustBeNonempty}
    manifold (:,:) double {mustBeFinite,mustBeNonempty}
end
n = size(manifold,1);
if ~isequal(size(covariance),[n,n]) || ...
        norm(covariance-covariance',"fro")>1e-10*max(norm(covariance,"fro"),realmin)
    error("memsArray:InvalidAdaptiveCovariance","Require matching Hermitian covariance.");
end
% Matrix products can leave roundoff-sized imaginary diagonal entries.
% Enforce the already-validated Hermitian structure before factorization.
covariance=(covariance+covariance')/2;
[~,flag] = chol(covariance);
if flag~=0
    error("memsArray:InvalidAdaptiveCovariance","Covariance must be positive definite; use loading.");
end
solution = covariance\manifold;
denominator = real(sum(conj(manifold).*solution,1));
if any(denominator<=0)
    error("memsArray:InvalidAdaptiveManifold","Steering columns must be nonzero.");
end
weights = solution./denominator;
end
