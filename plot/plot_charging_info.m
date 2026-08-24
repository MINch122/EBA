t_ch = scn.(scn.info.selectedScn_str).info.time_in_sec;
ind_last = analy_res.pwrsoc.ind_last;

Pgen_raw = analy_res.pwrgen.Pgen(:);
Pgen_eff = Pgen_raw * batsp.eff_tmp/100 * batsp.eff_id/100 * batsp.eff_bcr/100;
Pload_total = analy_res.pwrsoc.P_Total(:);
Pnet = Pgen_eff - Pload_total / batsp.eff_pcm * 100;
BatSoC = analy_res.pwrsoc.BatSoC(:);
V_hist = analy_res.pwrsoc.V_hist(:);

t_hr = t_ch(1:ind_last) / 3600;

figure()
set(groot,'DefaultAxesFontSize',16)
set(groot,'DefaultTextFontSize',16)
tiledlayout(4,1,"TileSpacing","compact","Padding","compact")

nexttile()
plot(t_hr, Pgen_raw(1:ind_last), 'Color', [0.85 0.33 0.10], 'LineWidth', 1.4)
hold on
plot(t_hr, Pgen_eff(1:ind_last), 'Color', [0.93 0.69 0.13], 'LineWidth', 1.4)
grid on
legend({'P_{gen,raw}', 'P_{gen,eff}'}, 'Location', 'best')
ylabel('Gen [W]')
title("Charging Overview: " + string(scn.info.selectedScn_str))
xlim([t_hr(1) t_hr(end)])

nexttile()
plot(t_hr, Pload_total(1:ind_last), 'Color', [0 0.45 0.74], 'LineWidth', 1.4)
hold on
plot(t_hr, Pnet(1:ind_last), 'k', 'LineWidth', 1.2)
yline(0, '--', 'Color', [0.5 0.5 0.5])
grid on
legend({'P_{load}', 'P_{net}'}, 'Location', 'best')
ylabel('Power [W]')
xlim([t_hr(1) t_hr(end)])

nexttile()
plot(t_hr, BatSoC(1:ind_last), 'Color', [0.47 0.67 0.19], 'LineWidth', 1.4)
grid on
ylabel('SOC [%]')
xlim([t_hr(1) t_hr(end)])

nexttile()
plot(t_hr, V_hist(1:ind_last), 'Color', [0.49 0.18 0.56], 'LineWidth', 1.4)
grid on
xlabel('time [hr]')
ylabel('V_{bat} [V]')
xlim([t_hr(1) t_hr(end)])
