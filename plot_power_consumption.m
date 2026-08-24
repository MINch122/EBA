% Plot component power consumption for the selected scenario.
selected_scn = char(scn.info.selectedScn_str);
if ~isfield(scn, selected_scn) || isempty(scn.(selected_scn).info.time_in_sec)
	error('plot_power_consumption:MissingScenarioData', ...
		'No power-consumption data is available for the selected scenario: %s.', selected_scn);
end

TOPNAME = scn.(selected_scn).eload;
LABELS = fieldnames(TOPNAME);
PCONS_ARR = zeros(scn.(selected_scn).info.len,length(LABELS)+1);

for k = 1:length(LABELS)
	if ~isempty(TOPNAME.(LABELS{k}))
	PCONS_ARR(:, k) = TOPNAME.(LABELS{k});
	end
end

PCONS_ARR(:, k+1) = scn.(selected_scn).info.eload_total;
LABELS2 = LABELS;
LABELS2{k+1} = 'Total Power Consumption';

for k = 1:length(LABELS2)
LABELS2{k} = strrep(LABELS2{k},'_', ' ');
end

figure()
set(groot,'DefaultAxesFontSize',16)
set(groot,'DefaultTextFontSize',16)
plot(scn.(selected_scn).info.time_in_sec/3600,PCONS_ARR)
title("Power Consumption: " + string(selected_scn))
legend(LABELS2, 'Location', 'best')
xlim([scn.(selected_scn).info.time_in_sec(1) scn.(selected_scn).info.time_in_sec(end)]/3600)
xlabel('time [hr]')
ylabel('Power [W]')
