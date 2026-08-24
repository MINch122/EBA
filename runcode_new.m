clearvars -except filename_att_external flag_att_apply_external SatName_external ...
	mission_config_external flag_mission_apply_external SimDuration_external ...
	SimStep_external flag_generate_plots_external; clc;
project_root = fileparts(mfilename('fullpath'));
if strlength(string(project_root)) == 0
	project_root = pwd;
end
addpath(genpath(project_root));

%% Load Previous Files
%----------------DO YOU HAVE PRE-GENERATED DATA?-----------------%
%------------PLEASE WRITE DOWN DATA MAT FILE OF ORBIT------------%
filename_orbit = "data_rvt_2026XXXX.mat";

%------------PLEASE WRITE DOWN DATA MAT FILE OF FLAGS------------%
filename_flag = "data_flag_2026XXXX.mat";

%------------PLEASE WRITE DOWN DATA MAT FILE OF POWER------------%
filename_power = "data_power_2026XXXX.mat";

%------------PLEASE WRITE DOWN DATA MAT FILE OF CHARGING---------%
filename_batsp = "data_batsp_2026XXXX.mat";

%------------PLEASE WRITE DOWN DATA MAT FILE OF SCENARIO---------%
filename_scn = "data_scn_2026XXXX.mat";

%------------PLEASE WRITE PRE-GEN ATTITUDE DATE NAME-------------%
filename_att = "C:\Users\user\Desktop\JGP\위성개발\ADCS\Attitude_UELYSYS_JGP_260803\results\20260804_UYS_Deployts1_simt86400_w1sig1e+00_FREESTATE\ResData_04.mat";

if exist('filename_att_external','var')
	filename_att = filename_att_external;
end

%% Simulation Parameters Setup

%--------------ARE YOU APPLYING ATTITUDE DYNAMICS?---------------%
flag_att_apply = 0;
if exist('flag_att_apply_external','var')
	flag_att_apply = flag_att_apply_external;
end

%--------PLEASE WRITE DOWN REQUIRED INFORMATION FOR ORBIT--------%

SatName			= "CARES";
if exist('SatName_external','var')
	SatName = SatName_external;
end
flag_scn		= 99;	% Scenario Case - 0: Early Orbit / 1: Stand-by / 2: Contact in dayside / 3: Contact in eclipse / 99: Whole scenario for	a long duration (24 hr or 1 week)

EpochTime		= [2026, 8, 15, 12, 00, 00];	% [Year Month Day Hour Minute Second]
Altitude		= 535;	% [km]
Eccentricity	= 0.0013228;
MLTAN			= [22, 30, 00];	% [Hour Minute Second] Mean Local Time of Ascending Node
SimDuration		= 24; %24;	% [Hour]
SimStep			= 1;	% [sec]
if exist('SimDuration_external','var')
	SimDuration = SimDuration_external;
end
if exist('SimStep_external','var')
	SimStep = SimStep_external;
end

GroundStationSPH	= [37.561844, 126.936129, 0.1];	% [Latitude, Longitude, Altitude] [deg, deg, km] State of Ground Station in Spherical coordinate
GroundStationElv	= 20;	% [deg] Minimum Elevation for communication

% CARES disaster mission-mode configuration.  The default is the conservative
% workbook case; callers can override any nested field before running:
% mission_config_external.orbit.zero_generation_during_mission_orbit = false;
if exist('mission_config_external','var')
	mission_config = cares_mission_config(mission_config_external);
else
	mission_config = cares_mission_config();
end
if exist('flag_mission_apply_external','var')
	mission_config.enabled = logical(flag_mission_apply_external);
end

flag_generate_plots = true;
if exist('flag_generate_plots_external','var')
	flag_generate_plots = logical(flag_generate_plots_external);
end

%--------PLEASE WRITE DOWN REQUIRED INFORMATION FOR ORBIT--------%

tmp_tnow = datetime('now');
run_timestamp = replace(replace(string(tmp_tnow),":","_")," ","_");

results_root = fullfile(project_root, "results");
if ~exist(results_root, 'dir')
	mkdir(results_root);
end

if flag_att_apply
	[att_dir_path, att_file_stem, ~] = fileparts(char(filename_att));
	[~, att_dir_name] = fileparts(att_dir_path);
	if strlength(string(att_dir_name)) == 0
		att_dir_name = "attitude";
	end
else
	att_dir_name = "no_attitude";
	att_file_stem = "no_attitude";
end

if mission_config.enabled
	if mission_config.orbit.zero_generation_during_mission_orbit
		mission_tag = "mission_nogen";
	else
		mission_tag = "mission_withgen";
	end
else
	mission_tag = "standby";
end
output_folder_name = string(datetime(tmp_tnow,"Format","yyyyMMdd")) + ...
	"_EBA_" + SatName + "_" + mission_tag + "_" + string(att_dir_name) + ...
	"_" + string(att_file_stem) + "_" + run_timestamp;
output_dir = fullfile(results_root, char(output_folder_name));
if ~exist(output_dir, 'dir')
	mkdir(output_dir);
end

cd(output_dir);

%% Setup & Generate Data
% Setup Decision Parameters for Orbit
flag_data_orbit = isfile(fullfile(pwd, filename_orbit));
if flag_data_orbit
    load(fullfile(pwd, filename_orbit));
	flag_data_orbit_update = 0;
else
	filename_orbit = "data_rvt_tmp.mat";
	flag_data_orbit = isfile(fullfile(pwd, filename_orbit));
	if flag_data_orbit
		load(fullfile(pwd, filename_orbit));
		flag_data_orbit = 1;
		flag_data_orbit_update = 0;
	end
end

gen_rvt_new


if flag_att_apply
	predata = load(filename_att);
	convert_predata2rvt_new
	flag_data_flag_update = 1;
end

% Keep mission-orbit boundaries aligned with the actual propagated/imported
% state.  The workbook's 5789.63 s value remains a traceable reference only.
mission_r0_km = rvt.generated.position_eci_km(:,1);
mission_v0_kmps = rvt.generated.velocity_eci_kmps(:,1);
mission_inverse_a = 2/norm(mission_r0_km) - ...
	dot(mission_v0_kmps,mission_v0_kmps)/rvt.const.mu_earth;
assert(mission_inverse_a > 0, 'CARES:MissionOrbit', ...
	'Mission cycle requires an elliptic reference orbit.');
mission_semimajor_axis_km = 1/mission_inverse_a;
if string(mission_config.orbit.period_source) == "SIMULATION_TWO_BODY"
	mission_config.orbit.period_sec = 2*pi*sqrt( ...
		mission_semimajor_axis_km^3 / rvt.const.mu_earth);
end
if numel(rvt.generated.tspan_sec) > 1
	mission_raw_step_sec = median(diff(rvt.generated.tspan_sec));
	if abs(mission_raw_step_sec-round(mission_raw_step_sec)) <= ...
			max(1e-3,abs(mission_raw_step_sec)*1e-9)
		mission_config.time.nominal_step_sec = round(mission_raw_step_sec);
	else
		mission_config.time.nominal_step_sec = round(mission_raw_step_sec,6);
	end
else
	mission_config.time.nominal_step_sec = SimStep;
end
mission_config = cares_mission_config(mission_config);

if flag_att_apply && mission_config.enabled && ...
		~mission_config.orbit.zero_generation_during_mission_orbit
	warning('CARES:MissionAttitudeConsistency', ...
		['Mission loads are combined with an imported attitude history. ', ...
		'Confirm that the imported attitude executes the configured mission phases.']);
end


% Setup Flags
flag_data_flag = isfile(fullfile(pwd, filename_flag));
if flag_data_flag
    load(fullfile(pwd, filename_flag));
	flag_data_flag_update = 0;
else
	filename_flag = "data_flag_tmp.mat";
	flag_data_flag = isfile(fullfile(pwd, filename_flag));
	if flag_data_flag
		load(fullfile(pwd, filename_flag));
		flag_data_flag = 1;
		flag_data_flag_update = 0;
	end
end

gen_flag_new


% Setup H/W Power Consumption
flag_data_power = isfile(fullfile(pwd, filename_power));
if flag_data_power
    load(fullfile(pwd, filename_power));
	flag_data_power_update = 0;
else
	filename_power = "data_power_" + run_timestamp + ".mat";
	flag_data_power = 0;
	flag_data_power_update = 1;
end

setting_pw_new

if mission_config.enabled
	required_mission_power_fields = { ...
		'ADCS_STACK', 'HyperScout2', 'AI_Processor', 'Battery_Heater'};
	for required_idx = 1:numel(required_mission_power_fields)
		assert(isfield(pwr, required_mission_power_fields{required_idx}), ...
			'CARES:StalePowerCache', ...
			'Power cache is missing CARES field %s; regenerate the power data.', ...
			required_mission_power_fields{required_idx});
	end
end


% Setup Battery & Solar Panel Configuration
flag_data_batsp = isfile(fullfile(pwd, filename_batsp));
if flag_data_batsp
	load(fullfile(pwd, filename_batsp));
	flag_data_batsp_update = 0;
else
	filename_batsp = "data_batsp_" + run_timestamp + ".mat";
	flag_data_batsp = 0;
	flag_data_batsp_update = 1;
end

setting_batsp_new


% Setup Scenario
flag_data_scn = isfile(fullfile(pwd, filename_scn));
if flag_data_scn
	load(fullfile(pwd, filename_scn));
	flag_data_scn_update = 0;
else
	filename_scn = "data_scn_" + run_timestamp + ".mat";
	flag_data_scn = 0;
	flag_data_scn_update = 1;
end

if flag_data_scn
	scenario_cache_is_current = isfield(scn, 'SC24HR') && ...
		isfield(scn.SC24HR, 'info') && ...
		isfield(scn.SC24HR.info, 'mission_config') && ...
		isequaln(scn.SC24HR.info.mission_config, mission_config);
	if flag_data_orbit_update || flag_data_flag_update || ...
			flag_data_power_update || ~scenario_cache_is_current
		flag_data_scn_update = 1;
		filename_scn = "data_scn_" + run_timestamp + ".mat";
	end
end

setting_scn_new

%% Analysis
filename_res = "result_" + run_timestamp + ".mat";

% Power Generation
analy_pw_new

% Analyze SoC
analy_soc_new

% Mission energy accounting and acceptance checks
valid_analysis_indices = 1:analy_res.pwrsoc.ind_last;
mission_for_analysis = slice_cares_mission_schedule( ...
	flag.mission, analy_res.pwrsoc.ind_last);
analy_res.mission = analyze_cares_mission( ...
	t_ch(valid_analysis_indices), mission_for_analysis, ...
	analy_res.pwrsoc.P_Total(valid_analysis_indices), ...
	analy_res.pwrgen.Pgen(valid_analysis_indices), ...
	analy_res.pwrsoc.BatSoC(valid_analysis_indices), batsp, mission_config, ...
	analy_res.pwrgen.Pgen_available(valid_analysis_indices), ...
	analy_res.pwrsoc.P_lim(valid_analysis_indices));
analy_res.mission.info.run.epoch_utc = rvt.userdef.epoch;
analy_res.mission.info.run.altitude_km = ...
	norm(rvt.generated.position_eci_km(:,1)) - rvt.const.R;
analy_res.mission.info.run.semimajor_axis_km = mission_semimajor_axis_km;
mission_eccentricity_vector = ((dot(mission_v0_kmps,mission_v0_kmps) - ...
	rvt.const.mu_earth/norm(mission_r0_km))*mission_r0_km - ...
	dot(mission_r0_km,mission_v0_kmps)*mission_v0_kmps) / rvt.const.mu_earth;
analy_res.mission.info.run.state_derived_eccentricity = ...
	norm(mission_eccentricity_vector);
analy_res.mission.info.run.configured_eccentricity = rvt.userdef.e;
analy_res.mission.info.run.configured_mltan = rvt.userdef.mltan;
analy_res.mission.info.run.simulation_duration_hours = ...
	(t_ch(end)-t_ch(1))/3600;
analy_res.mission.info.run.simulation_step_sec = mission_config.time.nominal_step_sec;
analy_res.mission.info.run.attitude_applied = logical(flag_att_apply);
analy_res.mission.info.run.soc_integration_completed = ...
	analy_res.pwrsoc.completed_full_duration;
analy_res.mission.info.run.battery_depleted = analy_res.pwrsoc.battery_depleted;
analy_res.mission.info.run.analysis_end_time_sec = ...
	t_ch(analy_res.pwrsoc.ind_last);
analy_res.mission.info.run.failure_reason = analy_res.pwrsoc.failure_reason;
if flag_att_apply
	analy_res.mission.info.run.attitude_source = string(filename_att);
else
	analy_res.mission.info.run.attitude_source = "";
end

if ~analy_res.pwrsoc.completed_full_duration
	analy_res.mission.constraints.meets_life_goal = false;
	analy_res.mission.constraints.meets_design_limit = false;
	analy_res.mission.constraints.meets_requirement = false;
	warning('CARES:IncompleteSoCIntegration', ...
		'SoC integration ended at t = %.3f s (%s); all DoD verdicts are FAIL.', ...
		t_ch(analy_res.pwrsoc.ind_last), analy_res.pwrsoc.failure_reason);
end

if mission_config.enabled
	if isfinite(analy_res.mission.validation.mission_energy_relative_error) && ...
			~analy_res.mission.validation.mission_energy_matches_target
		warning('CARES:MissionEnergyMismatch', ...
			'Mission-orbit load differs from the document target by %.2f%%.', ...
			100*analy_res.mission.validation.mission_energy_relative_error);
	end
	if isfinite(analy_res.mission.validation.generation_energy_relative_error) && ...
			~analy_res.mission.validation.generation_energy_matches_target
		warning('CARES:GenerationEnergyMismatch', ...
			'Generation-orbit raw energy differs from the document target by %.2f%%.', ...
			100*analy_res.mission.validation.generation_energy_relative_error);
	end
	if ~analy_res.mission.constraints.meets_requirement
		warning('CARES:DoDRequirementExceeded', ...
			'Maximum absolute DoD %.2f%% exceeds the %.2f%% requirement.', ...
			analy_res.mission.total.maximum_absolute_dod_pct, ...
			analy_res.mission.constraints.dod_requirement_pct);
	end
	if analy_res.mission.info.nominal_step_sec > 1
		warning('CARES:MissionTimingQuantization', ...
			['Simulation step %.3g s quantizes phase boundaries by up to one step. ', ...
			'Use 1 s for document-timeline regression.'], ...
			analy_res.mission.info.nominal_step_sec);
	end
end
mission_summary_filename = "mission_orbit_summary_" + run_timestamp + ".csv";
writetable(analy_res.mission.orbit_table, mission_summary_filename);

save(filename_res,'analy_res');

%% Plot Results

if flag_generate_plots
	plot_soc_day
	plot_power_balance
	plot_charging_info
	plot_power_consumption
	if mission_config.enabled
		plot_mission_timeline
	end

	fig_handles = findall(groot,'Type','figure');
	for k = 1:length(fig_handles)
		fig_name = sprintf('plot_%02d.png', k);
		saveas(fig_handles(k), fig_name);
	end
end
