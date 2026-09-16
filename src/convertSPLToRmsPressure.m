function pressureRms_Pa = convertSPLToRmsPressure(level_dBSPL, referencePressure_Pa)
%CONVERTSPLTORMSPRESSURE Convert sound pressure level to RMS pressure.
%   PRESSURERMS_PA = CONVERTSPLTORMSPRESSURE(LEVEL_DBSPL,
%   REFERENCEPRESSURE_PA) evaluates p_rms = p_ref * 10^(L_p/20).
%   A 20 uPa reference is conventional in air; 1 uPa is conventional in
%   underwater acoustics. The applicable customer convention is unresolved.

arguments
    level_dBSPL double {mustBeFinite}
    referencePressure_Pa (1, 1) double {mustBeFinite, mustBePositive}
end

pressureRms_Pa = referencePressure_Pa .* 10.^(level_dBSPL ./ 20);
end
