% Plot the mission phases together with energy and SoC on the full timeline.
selected_scn = char(scn.info.selectedScn_str);
mission_plot = flag.mission;
t_plot_hr = scn.(selected_scn).info.time_in_sec(:) / 3600;
phase_names = ["HK"; mission_config.phase.name(:)];

figure()
set(groot,'DefaultAxesFontSize',13)
set(groot,'DefaultTextFontSize',13)
tiledlayout(3,1,"TileSpacing","compact","Padding","compact")

nexttile()
stairs(t_plot_hr, double(mission_plot.phase_code), 'LineWidth', 1.2)
grid on
yticks(0:numel(mission_config.phase.code))
yticklabels(strrep(phase_names, '_', ' '))
ylabel('Mission phase')
title("CARES Mission Timeline: " + string(selected_scn))
xlim([t_plot_hr(1), t_plot_hr(end)])

nexttile()
plot(t_plot_hr, analy_res.pwrsoc.P_Total(:), 'LineWidth', 1.2)
hold on
plot(t_plot_hr, analy_res.pwrgen.Pgen(:), 'LineWidth', 1.1)
grid on
legend({'Load', 'Raw generation'}, 'Location', 'best')
ylabel('Power [W]')
xlim([t_plot_hr(1), t_plot_hr(end)])

nexttile()
plot(t_plot_hr, analy_res.pwrsoc.BatSoC(:), 'LineWidth', 1.2)
hold on
yline(100 - mission_config.constraints.dod_life_goal_pct, '--', '20% DoD goal')
yline(100 - mission_config.constraints.dod_design_limit_pct, '--', '35% DoD design')
yline(100 - mission_config.constraints.dod_requirement_pct, '--', '40% DoD req.')
grid on
xlabel('Time [hr]')
ylabel('SoC [%]')
xlim([t_plot_hr(1), t_plot_hr(end)])
