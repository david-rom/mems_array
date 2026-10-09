function evidence = runArrayComparisonAppVerification()
%RUNARRAYCOMPARISONAPPVERIFICATION Bounded native app smoke and export checks.
%   Preserves historical smoke data. Uses a separate current-source directory.
root=string(fileparts(fileparts(mfilename("fullpath"))));
addpath(fullfile(root,"src"),fullfile(root,"config"));
cfg=arrayComparisonAppConfig("small");
cfg.output.directory=fullfile("results","array_comparison_3d","app_validation","study_complete");
cfg.output.writeFigures=false;
app=ArrayComparisonApp(Visible="off");
cleanup=onCleanup(@()delete(app));
app.setConfiguration(cfg);
preview=app.previewStudy();
directory=fullfile(root,"results","array_comparison_3d","app_validation");
if ~isfolder(directory),mkdir(directory);end
if isfile(fullfile(root,cfg.output.directory,"array_comparison.mat"))
    results=app.runStudy(true);
else
    results=app.runStudy(false);
end
app.saveConfiguration(fullfile(directory,"settings.json"));
assert(isequaln(loadArrayComparisonConfiguration(fullfile(directory,"settings.json")),app.getConfiguration()));
resumed=app.runStudy(true);
assert(all(resumed.execution.reusedCheckpoint));
assert(isequaln(resumed.trials,results.trials));
assert(height(app.MasterTable)==192 && height(app.PooledTable)==48);
oldPath=fullfile(root,"results","array_comparison_3d","smoke","array_comparison.mat");
evidence.legacyComparisonExecuted=isfile(oldPath);
if isfile(oldPath)
    saved=load(oldPath,"results");
    fields=setdiff(string(results.trials.Properties.VariableNames),"detectorRuntime_s","stable");
    assert(isequaln(results.trials(:,fields),saved.results.trials(:,fields)),"Progress callbacks altered scientific trials.");
    assert(isequaln(results.calibrationTrials,saved.results.calibrationTrials));
    assert(isequaln(results.powerTrials,saved.results.powerTrials));
end
drawnow;exportapp(app.Figure,fullfile(directory,"app_preview.png"));
evidence.numBlocks=preview.numBlocks;
evidence.numMasterRows=height(app.MasterTable);
evidence.numPooledRows=height(app.PooledTable);
evidence.allCheckpointsReused=all(resumed.execution.reusedCheckpoint);
evidence.maxPowerResidual_Pa2=max(abs(results.powerTrials.reconciliationResidual_Pa2));
evidence.metadata=createRunMetadata(root);
save(fullfile(directory,"verification.mat"),"evidence");
fprintf("App verification: %d blocks, %d direction rows, %d pooled rows, exact resume.\n",evidence.numBlocks,evidence.numMasterRows,evidence.numPooledRows);
clear cleanup
end
