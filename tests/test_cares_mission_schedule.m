function test_cares_mission_schedule()
% Deterministic unit checks for the 2627-second mission profile and cycle.

project_root = fileparts(fileparts(mfilename('fullpath')));
addpath(genpath(project_root));
cfg = cares_mission_config();

assert(cfg.phase.total_duration_sec == 2627);
assert(sum(cfg.phase.duration_sec) == 2627);

t_phase = (0:cfg.phase.total_duration_sec)';
mission_phase = build_cares_mission_schedule(t_phase, cfg);
dt = diff(t_phase);
assert(sum(dt .* double(mission_phase.flag_active(1:end-1))) == 2627);
for k = 1:numel(cfg.phase.code)
	duration = sum(dt .* double(mission_phase.phase_code(1:end-1) == cfg.phase.code(k)));
	assert(duration == cfg.phase.duration_sec(k));
end

sample_orbit = (0:cfg.orbit.cycle_length_orbits-1)' * cfg.orbit.period_sec + ...
	cfg.orbit.period_sec/2;
mission_cycle = build_cares_mission_schedule(sample_orbit, cfg);
actual_positions = double(mission_cycle.cycle_position(mission_cycle.flag_mission_orbit))';
assert(isequal(actual_positions, cfg.orbit.mission_positions));

attitude_count = double(mission_phase.flag_slew) + ...
	double(mission_phase.flag_sun_pointing) + ...
	double(mission_phase.flag_nadir_pointing) + ...
	double(mission_phase.flag_target_pointing) + ...
	double(mission_phase.flag_strip_pointing) + ...
	double(mission_phase.flag_gs_pointing);
assert(all(attitude_count(mission_phase.flag_active) == 1));
assert(~any(mission_phase.flag_adcs_peak & mission_phase.flag_adcs_average));

% The executable orbit period must follow the same two-body model as gen_rvt_new.
expected_period = 2*pi*sqrt((6378.137 + 535)^3 / 398600.4418);
assert(abs(cfg.orbit.period_sec - expected_period) < 1e-9);

% A timestamp that started mid-orbit must never be called a complete orbit.
t_mid_orbit = (100:12000)';
mission_mid = build_cares_mission_schedule(t_mid_orbit, cfg);
batsp_test = struct('eff_tmp',90,'eff_id',90,'eff_bcr',85,'eff_pcm',90);
summary_mid = analyze_cares_mission(t_mid_orbit, mission_mid, ...
	ones(size(t_mid_orbit)), zeros(size(t_mid_orbit)), ...
	80*ones(size(t_mid_orbit)), batsp_test, cfg);
assert(~summary_mid.orbit_table.IsCompleteOrbit(1));

% Per-orbit accounting must reconcile exactly with full-series integration,
% including intervals that cross orbit boundaries.
t_reconcile = (0:2*cfg.orbit.period_sec + 10)';
mission_reconcile = build_cares_mission_schedule(t_reconcile, cfg);
summary_reconcile = analyze_cares_mission(t_reconcile, mission_reconcile, ...
	ones(size(t_reconcile)), 2*ones(size(t_reconcile)), ...
	80*ones(size(t_reconcile)), batsp_test, cfg);
assert(abs(summary_reconcile.validation.load_energy_reconciliation_error_Wh) < 1e-12);
assert(abs(summary_reconcile.validation.raw_generation_reconciliation_error_Wh) < 1e-12);

fprintf('test_cares_mission_schedule: PASS\n');
end
