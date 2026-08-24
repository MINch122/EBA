clear; clc;

project_root = fileparts(mfilename('fullpath'));
addpath(genpath(project_root));

% Set this to the saved EBA result folder you want to re-plot.
result_dir = "C:\Users\user\Desktop\JGP\위성개발\SE\Analysis\sso_link_soc_simulation_V5_20260804\results\20260806_EBA_UYS_20260805_UYS_Deployts1_simt86400_w1sig2e+00_FREESTATE_run02_w2p0_ResData_01_2026-08-06_11_52_45";

if ~isfolder(result_dir)
	error('Result folder not found: %s', result_dir);
end

result_file = dir(fullfile(result_dir, 'result_*.mat'));
batsp_file = dir(fullfile(result_dir, 'data_batsp_*.mat'));
scn_file = dir(fullfile(result_dir, 'data_scn_*.mat'));

if isempty(result_file)
	error('No result_*.mat file found in %s', result_dir);
end
if isempty(batsp_file)
	error('No data_batsp_*.mat file found in %s', result_dir);
end
if isempty(scn_file)
	error('No data_scn_*.mat file found in %s', result_dir);
end

load(fullfile(result_dir, result_file(1).name), 'analy_res');
load(fullfile(result_dir, batsp_file(1).name), 'batsp');
load(fullfile(result_dir, scn_file(1).name), 'scn');

if isfield(analy_res, 'pwrsoc')
	if isfield(analy_res.pwrsoc, 'V_hist')
		V_hist = analy_res.pwrsoc.V_hist;
	end
	if isfield(analy_res.pwrsoc, 'BatSoC')
		BatSoC = analy_res.pwrsoc.BatSoC;
	end
	if isfield(analy_res.pwrsoc, 'BatOCV')
		BatOCV = analy_res.pwrsoc.BatOCV;
	end
end

plot_soc_day
plot_power_balance
plot_charging_info
