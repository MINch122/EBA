function cfg = cares_mission_config(overrides)
%CARES_MISSION_CONFIG Configuration for the CARES disaster mission timeline.
%
% The default profile follows the worst-case mission sequence in the supplied
% power workbook.  Values that conflict across the proposal, presentation,
% and workbook are deliberately exposed here instead of being buried in the
% scenario implementation.

cfg = struct();
cfg.version = "CARES-MM-v1-20260813";
cfg.enabled = true;

% The orbit generator derives elapsed seconds from Julian dates, whose
% floating-point resolution can jitter around exact integer boundaries.
% Mission event logic therefore uses a reconstructed uniform sample clock.
cfg.time.use_uniform_sample_clock = true;
cfg.time.nominal_step_sec = [];

%% Orbit-level schedule
% The workbook quotes 5789.63 s at 535 km, while the orbit propagator uses
% a two-body period of about 5720.36 s.  The executable schedule follows the
% propagator; runcode_new recomputes this value from the actual altitude.
cfg.orbit.document_reference_period_sec = 5789.63;
cfg.orbit.period_source = "SIMULATION_TWO_BODY";
cfg.orbit.period_sec = 2*pi*sqrt((6378.137 + 535)^3 / 398600.4418);
cfg.orbit.cycle_epoch_sec = 0;
cfg.orbit.cycle_length_orbits = 14;
cfg.orbit.mission_positions = [1, 7, 8];   % 1 mission, 5 generation, 2 mission, 6 generation

% Conservative workbook assumption.  Set false to retain the attitude/orbit
% dependent generation calculated by analy_pw_new during mission orbits.
cfg.orbit.zero_generation_during_mission_orbit = true;

%% Phase-level mission sequence (total: 2166 s)
cfg.phase.code = uint8((1:16)');
cfg.phase.name = [
	"SUN_TO_NADIR_SLEW"
	"SUN_TO_NADIR_SETTLE"
	"NADIR_HOLD"
	"UHF_UPLINK"
	"NADIR_TO_TARGET_SLEW"
	"NADIR_TO_TARGET_SETTLE"
	"TARGET_PREP"
	"STRIP_SCAN"
	"TARGET_TO_GS_SLEW"
	"TARGET_TO_GS_SETTLE"
	"L0_L2A_PROCESSING"
	"AI_INFERENCE"
	"GS_HOLD"
	"SBAND_DOWNLINK"
	"GS_TO_SUN_SLEW"
	"GS_TO_SUN_SETTLE"
];
cfg.phase.duration_sec = [190; 60; 60; 90; 70; 60; 20; 130; 190; 60; 255; 131; 400; 80; 310; 60];

% Attitude labels are used to create mutually exclusive pointing flags.
cfg.phase.attitude = [
	"SLEW"    % 12.2W
	"NADIR"   % 3.7W (안정화)
	"NADIR"
	"NADIR"
	"SLEW"    % 12.2W
	"TARGET"  % 3.7W (안정화)
	"TARGET"  
	"STRIP"   % 촬영 구간
	"SLEW"    % 12.2W
	"GS"      % 3.7W (안정화)
	"GS"
	"GS"
	"GS"      % S-band 대기 (400초)
	"GS"      % S-band 송신 (80초)
	"SLEW"    % 12.2W
	"SUN"     % 3.7W (안정화)
];

%% Component-state assumptions
cfg.power.adcs_slew_state = "PEAK";       % CubeADCS aggregate: 12.2 W
cfg.power.adcs_point_state = "AVG";       % CubeADCS aggregate: 3.7 W
cfg.power.uhf_uplink_state = "RX_PEAK";   % AX100: 0.396 W
cfg.power.sband_tx_state = "TX_33DBM";    % Worst case: 9.0 W
cfg.power.payload_capture_state = "CAPTURE";
cfg.power.payload_processing_state = "PROCESSING";
cfg.power.ai_state = "OPERATING";

% Mission slew generation is conservatively set to zero in the simplified
% no-attitude model.  It has no additional effect when the whole mission
% orbit generation-inhibit option above is enabled.
cfg.power.slew_generation_factor = 0;

%% Verification targets and the three competing DoD limits in the sources
cfg.validation.target_mission_orbit_load_Wh = 19.976;
cfg.validation.target_generation_orbit_load_Wh = 14.3415;
cfg.validation.target_generation_orbit_generation_Wh = 38.715;
cfg.validation.energy_match_tolerance_fraction = 0.05;
cfg.validation.document_orbit_period_sec = 5789.63;
cfg.constraints.dod_life_goal_pct = 20;    % Power workbook cycle-life goal
cfg.constraints.dod_design_limit_pct = 35; % Presentation design value
cfg.constraints.dod_requirement_pct = 40;  % SR.008 upper bound

%% Source traceability for design review
cfg.source.power_workbook = "attached CARES power-usage workbook, Sheet1";
cfg.source.presentation = "attached CARES competition presentation, 58 slides";
cfg.source.proposal = "attached CARES competition proposal, HWP5 document";

if nargin >= 1 && ~isempty(overrides)
	cfg = merge_struct_recursive(cfg, overrides);
end

% Always derive boundaries after applying timing overrides.
cfg.phase.duration_sec = cfg.phase.duration_sec(:);
cfg.phase.start_sec = [0; cumsum(cfg.phase.duration_sec(1:end-1))];
cfg.phase.stop_sec = cumsum(cfg.phase.duration_sec);
cfg.phase.total_duration_sec = sum(cfg.phase.duration_sec);

validateattributes(cfg.orbit.period_sec, {'numeric'}, {'scalar','real','positive','finite'});
validateattributes(cfg.power.slew_generation_factor, {'numeric'}, ...
	{'scalar','real','finite','>=',0,'<=',1});
validateattributes(cfg.orbit.cycle_length_orbits, {'numeric'}, {'scalar','integer','positive'});
validateattributes(cfg.phase.duration_sec, {'numeric'}, {'column','positive','finite'});
assert(numel(cfg.phase.code) == numel(cfg.phase.name), ...
	'CARES:MissionConfig', 'Phase code/name lengths must match.');
assert(numel(cfg.phase.code) == numel(cfg.phase.duration_sec), ...
	'CARES:MissionConfig', 'Phase code/duration lengths must match.');
assert(numel(cfg.phase.code) == numel(cfg.phase.attitude), ...
	'CARES:MissionConfig', 'Phase code/attitude lengths must match.');
assert(cfg.phase.total_duration_sec < cfg.orbit.period_sec, ...
	'CARES:MissionConfig', 'The mission sequence must fit within one orbit.');
assert(all(cfg.orbit.mission_positions >= 1 & ...
	cfg.orbit.mission_positions <= cfg.orbit.cycle_length_orbits), ...
	'CARES:MissionConfig', 'Mission positions must lie inside the orbit cycle.');
assert(all(mod(cfg.orbit.mission_positions,1) == 0) && ...
	numel(unique(cfg.orbit.mission_positions)) == numel(cfg.orbit.mission_positions), ...
	'CARES:MissionConfig', 'Mission positions must be unique integers.');
assert(numel(unique(cfg.phase.code)) == numel(cfg.phase.code) && ...
	numel(unique(cfg.phase.name)) == numel(cfg.phase.name), ...
	'CARES:MissionConfig', 'Mission phase codes and names must be unique.');
valid_attitudes = ["SLEW","SUN","NADIR","TARGET","STRIP","GS"];
assert(all(ismember(cfg.phase.attitude, valid_attitudes)), ...
	'CARES:MissionConfig', 'Mission phase attitude contains an invalid state.');
end


function out = merge_struct_recursive(base, override)
% Merge only explicitly supplied fields while preserving nested defaults.
out = base;
fields = fieldnames(override);
for k = 1:numel(fields)
	name = fields{k};
	if isfield(out, name) && isstruct(out.(name)) && isstruct(override.(name)) ...
			&& isscalar(out.(name)) && isscalar(override.(name))
		out.(name) = merge_struct_recursive(out.(name), override.(name));
	else
		out.(name) = override.(name);
	end
end
end
