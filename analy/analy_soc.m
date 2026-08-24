% Converting from V02
addpath(genpath(pwd))
switch flag_scn
	case flag_earlyorb
SCNARIO_SELECTED = "SC00EO";
	case flag_standby
SCNARIO_SELECTED = "SC01SB";
	case flag_contday
SCNARIO_SELECTED = "SC02SD";
	case flag_contecl
SCNARIO_SELECTED = "SC03SE";
	case 99
SCNARIO_SELECTED = "SC24HR";
end
% SCNARIO_SELECTED = "SC01SB";
SCN.(SCNARIO_SELECTED) = UpdateTotalLoad(SCN.(SCNARIO_SELECTED));
P_Total = SCN.(SCNARIO_SELECTED).info.eload_total;

len_ = length(t_ch);

BatSoC = zeros(len_,1);		BatSoC(1,1) = bat.SOC0;
BatOCV = zeros(len_,1);		BatOCV(1,1) = SOCtoOCV_intpl(BatSoC(1,1)/100, bat.SOC_OCV_array) * bat.Ns;
V_hist = zeros(len_,1);		V_hist(1,1) = BatOCV(1,1);	V_bat = V_hist(1,1);

P_lim = 0;
ind_last = 0;

for ind = 1:len_-1
dt = t_ch(ind+1) - t_ch(ind);

P_load = P_Total(ind,1);

P_pv = Pgen_ch(ind) * bat.eff_tmp/100 * bat.eff_id/100 * bat.eff_bcr/100;
P_comb = P_pv - P_lim;
P_res = P_comb - P_load/bat.eff_pcm*100;
I_res = P_res / V_bat;
I_cap_total = bat.cap * bat.Np * 3600; % [A sec] Total Battery capacity in A*sec
Ratio_I_w_sec = I_res / I_cap_total; % [1/sec]
Ratio_I = BatSoC(ind,1) / 100 + Ratio_I_w_sec*dt; % [-]
if Ratio_I >= 1
	Ratio_I = 1;
end
BatSoC(ind+1,1) = Ratio_I * 100; % [%] Ratio in percentage = Battery SoC

BatOCV1 = SOCtoOCV_intpl(Ratio_I, bat.SOC_OCV_array);
if BatOCV1 == -1
	break;
end
BatOCV(ind+1,1) = BatOCV1 * bat.Ns;
V_bat = BatOCV(ind+1,1) + I_res * bat.Ri_cell * bat.Ns / bat.Np;
V_hist(ind+1,1) = V_bat;
V_ov = V_bat - bat.V_ulim;
if V_ov < 0
	V_ov = 0;
end
I_res2 = I_res;
if I_res2 < 0
	I_res2 = 0;
end

P_lim = V_ov * I_res2;

ind_last = ind;
end


% % Converting from V02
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
% % SCN.(SCNARIO_SELECTED) = UpdateTotalLoad_diffEff_k(SCN.(SCNARIO_SELECTED),bat);
% % P_Total = SCN.(SCNARIO_SELECTED).info.eload_total;
% 
% len_ = length(t_ch);
% 
% BatSoC = zeros(len_,1);		BatSoC(1,1) = bat.SOC0;
% BatOCV = zeros(len_,1);		BatOCV(1,1) = SOCtoOCV_intpl(BatSoC(1,1)/100, bat.SOC_OCV_array) * bat.Ns;
% V_hist = zeros(len_,1);		V_hist(1,1) = BatOCV(1,1);	V_bat = V_hist(1,1);
% 
% P_lim = 0;
% ind_last = 0;
% % P_Total = zeros(len_,1);
% 
% for ind = 1:len_-1
% dt = t_ch(ind+1) - t_ch(ind);
% SCN.(SCNARIO_SELECTED) = UpdateTotalLoad_diffEff_k(SCN.(SCNARIO_SELECTED),bat,ind);
% P_load = SCN.(SCNARIO_SELECTED).info.eload_total(ind);
% 
% P_pv = Pgen_ch(ind) * bat.eff_tmp/100 * bat.eff_id/100 * bat.eff_bcr/100;
% P_comb = P_pv - P_lim;
% P_res = P_comb - P_load;
% I_res = P_res / V_bat;
% I_cap_total = bat.cap * bat.Np * 3600; % [A sec] Total Battery capacity in A*sec
% Ratio_I_w_sec = I_res / I_cap_total; % [1/sec]
% Ratio_I = BatSoC(ind,1) / 100 + Ratio_I_w_sec*dt; % [-]
% if Ratio_I >= 1
% 	Ratio_I = 1;
% end
% BatSoC(ind+1,1) = Ratio_I * 100; % [%] Ratio in percentage = Battery SoC
% 
% BatOCV1 = SOCtoOCV_intpl(Ratio_I, bat.SOC_OCV_array);
% if BatOCV1 == -1
% 	break;
% end
% BatOCV(ind+1,1) = BatOCV1 * bat.Ns;
% V_bat = BatOCV(ind+1,1) + I_res * bat.Ri_cell * bat.Ns / bat.Np;
% V_hist(ind+1,1) = V_bat;
% V_ov = V_bat - bat.V_ulim;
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
