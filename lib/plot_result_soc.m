close all

figure()
set(gcf,'Color','w')
subplot(4, 1, 1)
plot(out.t_mea, out.Pgen, 'b', 'LineWidth', 1.2)
grid on
% ylim([0 100])
ylabel('Power Generation (W)')

ap = subplot(4, 1, 2)
plot(out.t_mea, out.Pload1, 'LineWidth', 1.2); hold on
plot(out.t_mea, out.Pload2, 'LineWidth', 1.2); hold on
plot(out.t_mea, out.Pload3, 'LineWidth', 1.2); hold on
plot(out.t_mea, out.Pload4, 'LineWidth', 1.2); hold on
plot(out.t_mea, out.Pload5, 'LineWidth', 1.2); hold on
plot(out.t_mea, out.Pload6, 'LineWidth', 1.2); hold on
plot(out.t_mea, out.Pload7, 'LineWidth', 1.2); hold on
plot(out.t_mea, out.Pload8, 'LineWidth', 1.2); hold on
plot(out.t_mea, out.Pload9, 'LineWidth', 1.2); hold on
plot(out.t_mea, out.Pload10, 'LineWidth', 1.2); hold on
plot(out.t_mea, out.Pload11, 'LineWidth', 1.2); hold on
plot(out.t_mea, out.Pload12, 'LineWidth', 1.2); hold on
plot(out.t_mea, out.Pload13, 'LineWidth', 1.2); hold on
plot(out.t_mea, out.Pload14, 'LineWidth', 1.2); hold on
plot(out.t_mea, out.Pload15, 'LineWidth', 1.2); hold on
plot(out.t_mea, out.Pload16, 'LineWidth', 1.2); hold on
plot(out.t_mea, out.Pload17, 'LineWidth', 1.2); hold on
plot(out.t_mea, out.Pload18, 'LineWidth', 1.2); hold on
plot(out.t_mea, out.Pload19, 'LineWidth', 1.2); hold on
plot(out.t_mea, out.Pload20, 'LineWidth', 1.2); hold 
grid on
ylim([0 1])
legend({"Battery Heater","PCDU","Cubecomputer","Cubesense Sun","Cubesense Earth","CubeMag Deployable","CubeMag Compact","CubeWheel 3V3","CubeWheel VBAT","CubeTorquers","GPS ANT","GPS RX","OBC","UHF ANT","UHF TX","S TX","S RX","PAY1","PAY2","CAM"})
ylabel('Power Consumption (W)')

subplot(4, 1, 3)
plot(out.t_mea, out.BatSoC, 'b', 'LineWidth', 1.2)
grid on
ylim([40 105])
ylabel('State of Charge (%)')

subplot(4, 1, 4)
plot(out.t_mea, out.Vbat, 'b', 'LineWidth', 1.2)
grid on
ylim([0 20])
ylabel('Battery Voltage (V)')
xlabel('Time (sec)')

DoD = max(out.BatSoC) - min(out.BatSoC)
minSoC = min(out.BatSoC)
maxSoC = max(out.BatSoC)
endSoC = out.BatSoC(end)
