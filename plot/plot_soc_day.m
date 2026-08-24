t_ch = scn.(scn.info.selectedScn_str).info.time_in_sec;
ind_last = analy_res.pwrsoc.ind_last;

figure()
set(groot,'DefaultAxesFontSize',16)
set(groot,'DefaultTextFontSize',16)
subplot(3,1,1)
plot(t_ch(1:ind_last)/86400, V_hist(1:ind_last))
grid on
title("YS Mission SoC: " + batsp.SOC0 + "%")
ylabel('V_{BATT} [V]')
xlim([t_ch(1) t_ch(end)]/86400)
subplot(3,1,2)
plot(t_ch(1:ind_last)/86400, BatOCV(1:ind_last))
grid on
ylabel('OCV [V]')
xlim([t_ch(1) t_ch(end)]/86400)
subplot(3,1,3)
plot(t_ch(1:ind_last)/86400, BatSoC(1:ind_last))
grid on
ylabel('SOC [%]')
xlim([t_ch(1) t_ch(end)]/86400)
xlabel('time [day]')

BatSoC(end);
