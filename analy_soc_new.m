addpath(genpath(pwd))
% tmp_tnow = datetime('now');

analy_res.pwrsoc.info.satname		= SatName;
analy_res.pwrsoc.info.timestamp		= tmp_tnow;

switch flag.flag_scn
	case flag.flag_earlyorb
		SCNARIO_SELECTED = "SC00EO";
	case flag.flag_standby
		SCNARIO_SELECTED = "SC01SB";
	case flag.flag_contday
		SCNARIO_SELECTED = "SC02SD";
	case flag.flag_contecl
		SCNARIO_SELECTED = "SC03SE";
	case 99
		SCNARIO_SELECTED = "SC24HR";
end

scn.(SCNARIO_SELECTED) = UpdateTotalLoad(scn.(SCNARIO_SELECTED));
P_Total = scn.(SCNARIO_SELECTED).info.eload_total;

len = rvt.generated.len;

BatSoC = NaN(len,1);		BatSoC(1,1) = batsp.SOC0;
BatOCV = NaN(len,1);		BatOCV(1,1) = SOCtoOCV_intpl(BatSoC(1,1)/100, batsp.SOC_OCV_array) * batsp.Ns;
V_hist = NaN(len,1);		V_hist(1,1) = BatOCV(1,1);	V_bat = V_hist(1,1);

P_lim = 0;
P_lim_hist = zeros(len,1);
ind_last = 1;
battery_depleted = false;
battery_failure_reason = "";

for ind = 1:len-1
	dt = t_ch(ind+1) - t_ch(ind);

	P_load = P_Total(ind,1);

	P_pv = Pgen(ind) * batsp.eff_tmp/100 * batsp.eff_id/100 * batsp.eff_bcr/100;
	P_lim_hist(ind,1) = P_lim;
	P_comb = P_pv - P_lim;
	P_res = P_comb - P_load/batsp.eff_pcm*100;
	I_res = P_res / V_bat;
	I_cap_total = batsp.cap * batsp.Np * 3600; % [A sec] Total Battery capacity in A*sec
	Ratio_I_w_sec = I_res / I_cap_total; % [1/sec]
	Ratio_I = BatSoC(ind,1) / 100 + Ratio_I_w_sec*dt; % [-]
	if Ratio_I >= 1
		Ratio_I = 1;
	end
	if Ratio_I < 0
		battery_depleted = true;
		battery_failure_reason = "SOC_BELOW_ZERO";
		warning('CARES:BatteryDepleted', ...
			'Battery SoC fell below 0%% at t = %.3f s; analysis is truncated.', ...
			t_ch(ind+1));
		break;
	end
	BatSoC(ind+1,1) = Ratio_I * 100; % [%] Ratio in percentage = Battery SoC

	BatOCV1 = SOCtoOCV_intpl(Ratio_I, batsp.SOC_OCV_array);
	if BatOCV1 == -1
		BatSoC(ind+1,1) = NaN;
		battery_failure_reason = "OCV_INTERPOLATION_RANGE";
		warning('CARES:BatteryModelRange', ...
			'Battery OCV interpolation failed at t = %.3f s; analysis is truncated.', ...
			t_ch(ind+1));
		break;
	end
	BatOCV(ind+1,1) = BatOCV1 * batsp.Ns;
	V_bat = BatOCV(ind+1,1) + I_res * batsp.Ri_cell * batsp.Ns / batsp.Np;
	V_hist(ind+1,1) = V_bat;
	V_ov = V_bat - batsp.V_ulim;
	if V_ov < 0
		V_ov = 0;
	end
	I_res2 = I_res;
	if I_res2 < 0
		I_res2 = 0;
	end

	P_lim = V_ov * I_res2;

	ind_last = ind + 1;
end


% % Consider the different output efficiency according to channels
% addpath(genpath(pwd))
% switch flag_scn
% 	case flag_earlyorb
% SCNARIO_SELECTED = "SC00EO";
% 	case flag_standby
% SCNARIO_SELECTED = "SC01SB";
% 	case flag_contday
% SCNARIO_SELECTED = "SC02SD";
% 	case flag_contecl
% SCNARIO_SELECTED = "SC03SE";
% 	case 99
% SCNARIO_SELECTED = "SC24HR";
% end
% % SCNARIO_SELECTED = "SC01SB";
% % scn.(SCNARIO_SELECTED) = UpdateTotalLoad_diffEff_k(scn.(SCNARIO_SELECTED),bat);
% % P_Total = scn.(SCNARIO_SELECTED).info.eload_total;
%
% len_ = length(t_ch);
%
% BatSoC = zeros(len_,1);		BatSoC(1,1) = batsp.SOC0;
% BatOCV = zeros(len_,1);		BatOCV(1,1) = SOCtoOCV_intpl(BatSoC(1,1)/100, batsp.SOC_OCV_array) * batsp.Ns;
% V_hist = zeros(len_,1);		V_hist(1,1) = BatOCV(1,1);	V_bat = V_hist(1,1);
%
% P_lim = 0;
% ind_last = 0;
% % P_Total = zeros(len_,1);
%
% for ind = 1:len_-1
% dt = t_ch(ind+1) - t_ch(ind);
% scn.(SCNARIO_SELECTED) = UpdateTotalLoad_diffEff_k(scn.(SCNARIO_SELECTED),bat,ind);
% P_load = scn.(SCNARIO_SELECTED).info.eload_total(ind);
%
% P_pv = Pgen_ch(ind) * batsp.eff_tmp/100 * batsp.eff_id/100 * batsp.eff_bcr/100;
% P_comb = P_pv - P_lim;
% P_res = P_comb - P_load;
% I_res = P_res / V_bat;
% I_cap_total = batsp.cap * batsp.Np * 3600; % [A sec] Total Battery capacity in A*sec
% Ratio_I_w_sec = I_res / I_cap_total; % [1/sec]
% Ratio_I = BatSoC(ind,1) / 100 + Ratio_I_w_sec*dt; % [-]
% if Ratio_I >= 1
% 	Ratio_I = 1;
% end
% BatSoC(ind+1,1) = Ratio_I * 100; % [%] Ratio in percentage = Battery SoC
%
% BatOCV1 = SOCtoOCV_intpl(Ratio_I, batsp.SOC_OCV_array);
% if BatOCV1 == -1
% 	break;
% end
% BatOCV(ind+1,1) = BatOCV1 * batsp.Ns;
% V_bat = BatOCV(ind+1,1) + I_res * batsp.Ri_cell * batsp.Ns / batsp.Np;
% V_hist(ind+1,1) = V_bat;
% V_ov = V_bat - batsp.V_ulim;
% if V_ov < 0
% 	V_ov = 0;
% end
% I_res2 = I_res;
% if I_res2 < 0
% 	I_res2 = 0;
% end
%
% P_lim = V_ov * I_res2;
%
% ind_last = ind;
% end


%% Re-arrange Results
analy_res.pwrsoc.info.src_tag = [rvt.info.tag; flag.info.tag; pwr.info.tag; batsp.info.tag; scn.info.tag];
analy_res.pwrsoc.info.timestamp = tmp_tnow;

analy_res.pwrsoc.BatSoC = BatSoC;
analy_res.pwrsoc.BatOCV = BatOCV;
analy_res.pwrsoc.V_hist = V_hist;
analy_res.pwrsoc.P_Total = P_Total;
analy_res.pwrsoc.P_lim = P_lim_hist;
analy_res.pwrsoc.ind_last = ind_last;
analy_res.pwrsoc.completed_full_duration = ind_last == len;
analy_res.pwrsoc.battery_depleted = battery_depleted;
analy_res.pwrsoc.failure_reason = battery_failure_reason;

tmp_fldnames = string(fieldnames(analy_res.pwrsoc));
analy_res.pwrsoc.info.fieldnames = tmp_fldnames(2:end);

if strlength(analy_res.pwrsoc.info.satname)
	analy_res.pwrsoc.info.tag = "pwrsoc_" + analy_res.pwrsoc.info.satname + "_";
else
	analy_res.pwrsoc.info.tag = "pwrsoc_" + "NoName_";
end
analy_res.pwrsoc.info.tag = analy_res.pwrsoc.info.tag + "fldnum" + string(length(analy_res.pwrsoc.info.fieldnames)) + "_";
analy_res.pwrsoc.info.tag = analy_res.pwrsoc.info.tag + replace(replace(string(analy_res.pwrsoc.info.timestamp),":","_")," ","_");
