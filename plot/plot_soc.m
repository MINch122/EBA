t_ch = scn.(scn.info.selectedScn_str).info.time_in_sec;
ind_last = analy_res.pwrsoc.ind_last;

figure()
subplot(3,1,1)
plot(t_ch(1:ind_last), analy_res.pwrsoc.V_hist(1:ind_last))
grid on
ylabel('V_{BATT} [V]')
xlim([t_ch(1) t_ch(end)])
subplot(3,1,2)
plot(t_ch(1:ind_last), analy_res.pwrsoc.BatOCV(1:ind_last))
grid on
ylabel('OCV [V]')
xlim([t_ch(1) t_ch(end)])
subplot(3,1,3)
plot(t_ch(1:ind_last), analy_res.pwrsoc.BatSoC(1:ind_last))
grid on
ylabel('SOC [%]')
xlim([t_ch(1) t_ch(end)])
xlabel('time [sec]')