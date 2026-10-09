function notifyArrayComparisonProgress(callbacks, event)
%NOTIFYARRAYCOMPARISONPROGRESS Optional UI-only observation-boundary callbacks.
%   Cancellation leaves completed block files intact; unfinished block reruns.
arguments
    callbacks (1,1) struct
    event (1,1) struct
end
if isfield(callbacks,"ProgressFcn")
    if ~isa(callbacks.ProgressFcn,"function_handle"), error("memsArray:InvalidStudyCallback","ProgressFcn must be a function handle."); end
    callbacks.ProgressFcn(event);
    drawnow limitrate
end
if isfield(callbacks,"CancelFcn")
    if ~isa(callbacks.CancelFcn,"function_handle"), error("memsArray:InvalidStudyCallback","CancelFcn must be a function handle."); end
    cancelled=callbacks.CancelFcn();
    if ~islogical(cancelled) || ~isscalar(cancelled), error("memsArray:InvalidStudyCallback","CancelFcn must return scalar logical."); end
    if cancelled, error("memsArray:StudyCancelled","Study stopped; completed checkpoints are retained. Resume reruns the unfinished block."); end
end
end
