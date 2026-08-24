function load_and_plot_saved_result(result_dir)
% Load one saved EBA result folder and re-create the standard plots.
%
% Usage:
%   load_and_plot_saved_result("C:\path\to\results\some_result_folder")

if nargin < 1 || strlength(string(result_dir)) == 0
	error('result_dir is required.');
end

result_dir = string(result_dir);
if ~isfolder(result_dir)
	error('Result folder not found: %s', result_dir);
end

project_root = fileparts(mfilename('fullpath'));
addpath(genpath(project_root));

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

result_data = load(fullfile(result_dir, result_file(1).name), 'analy_res');
batsp_data = load(fullfile(result_dir, batsp_file(1).name), 'batsp');
scn_data = load(fullfile(result_dir, scn_file(1).name), 'scn');

analy_res = result_data.analy_res;
batsp = batsp_data.batsp;
scn = scn_data.scn;

% plot_soc_day expects these variables in the caller workspace.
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

end
