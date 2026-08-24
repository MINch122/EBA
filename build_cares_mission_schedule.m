function mission = build_cares_mission_schedule(time_in_sec, cfg)
%BUILD_CARES_MISSION_SCHEDULE Expand the configurable CARES mission cycle.

t = time_in_sec(:);
n = numel(t);
assert(all(isfinite(t)) && (n < 2 || all(diff(t) > 0)), ...
	'CARES:MissionSchedule', 'Time values must be finite and strictly increasing.');

mission.enabled = logical(cfg.enabled);
mission.phase_code = zeros(n,1,'uint8');
mission.orbit_index = zeros(n,1,'uint16');
mission.cycle_position = zeros(n,1,'uint8');
mission.time_in_orbit_sec = NaN(n,1);

mission.flag_mission_orbit = false(n,1);
mission.flag_active = false(n,1);
mission.flag_adcs_peak = false(n,1);
mission.flag_adcs_average = false(n,1);
mission.flag_sun_pointing = false(n,1);
mission.flag_nadir_pointing = false(n,1);
mission.flag_target_pointing = false(n,1);
mission.flag_strip_pointing = false(n,1);
mission.flag_gs_pointing = false(n,1);
mission.flag_slew = false(n,1);
mission.flag_uhf_uplink = false(n,1);
mission.flag_payload_capture = false(n,1);
mission.flag_payload_processing = false(n,1);
mission.flag_ai_inference = false(n,1);
mission.flag_sband_downlink = false(n,1);
mission.zero_generation_during_mission_orbit = ...
	logical(cfg.orbit.zero_generation_during_mission_orbit);
mission.config = cfg;

if ~mission.enabled || isempty(t)
	return;
end

if cfg.time.use_uniform_sample_clock && n > 1
	if isempty(cfg.time.nominal_step_sec)
		raw_step = median(diff(t));
		if abs(raw_step-round(raw_step)) <= max(1e-3,abs(raw_step)*1e-9)
			nominal_step = round(raw_step);
		else
			nominal_step = round(raw_step,6);
		end
	else
		nominal_step = cfg.time.nominal_step_sec;
	end
	validateattributes(nominal_step, {'numeric'}, {'scalar','real','positive','finite'});
	dt = diff(t);
	clock_tolerance_sec = max(1e-3, nominal_step * 1e-6);
	if numel(dt) > 1
		regular_dt = dt(1:end-1);
	else
		regular_dt = [];
	end
	regular_clock_ok = isempty(regular_dt) || ...
		max(abs(regular_dt - nominal_step)) <= clock_tolerance_sec;
	final_clock_ok = isempty(dt) || dt(end) <= nominal_step + clock_tolerance_sec;
	assert(regular_clock_ok && final_clock_ok, 'CARES:MissionSchedule', ...
		'Time samples contain a gap inconsistent with the uniform mission clock.');
	elapsed = (0:n-1)' * nominal_step + t(1) - cfg.orbit.cycle_epoch_sec;
	if ~isempty(dt) && abs(dt(end)-nominal_step) > clock_tolerance_sec
		elapsed(end) = t(end) - cfg.orbit.cycle_epoch_sec;
	end
else
	elapsed = t - cfg.orbit.cycle_epoch_sec;
end
valid = elapsed >= 0;
orbit_index_double = floor(elapsed(valid) / cfg.orbit.period_sec) + 1;
mission.orbit_index(valid) = uint16(orbit_index_double);
mission.cycle_position(valid) = uint8(mod(orbit_index_double - 1, ...
	cfg.orbit.cycle_length_orbits) + 1);
mission.time_in_orbit_sec(valid) = mod(elapsed(valid), cfg.orbit.period_sec);

mission.flag_mission_orbit = valid & ismember(double(mission.cycle_position), ...
	cfg.orbit.mission_positions);
mission.flag_active = mission.flag_mission_orbit & ...
	mission.time_in_orbit_sec < cfg.phase.total_duration_sec;

for k = 1:numel(cfg.phase.code)
	mask = mission.flag_mission_orbit & ...
		mission.time_in_orbit_sec >= cfg.phase.start_sec(k) & ...
		mission.time_in_orbit_sec < cfg.phase.stop_sec(k);
	mission.phase_code(mask) = cfg.phase.code(k);

	attitude = cfg.phase.attitude(k);
	mission.flag_slew(mask) = attitude == "SLEW";
	mission.flag_sun_pointing(mask) = attitude == "SUN";
	mission.flag_nadir_pointing(mask) = attitude == "NADIR";
	mission.flag_target_pointing(mask) = attitude == "TARGET";
	mission.flag_strip_pointing(mask) = attitude == "STRIP";
	mission.flag_gs_pointing(mask) = attitude == "GS";
end

mission.flag_adcs_peak = mission.flag_active & mission.flag_slew;
mission.flag_adcs_average = mission.flag_active & ~mission.flag_adcs_peak;
mission.flag_uhf_uplink = mission.phase_code == phase_code(cfg, "UHF_UPLINK");
mission.flag_payload_capture = mission.phase_code == phase_code(cfg, "STRIP_SCAN");
mission.flag_payload_processing = mission.phase_code == phase_code(cfg, "L0_L2A_PROCESSING");
mission.flag_ai_inference = mission.phase_code == phase_code(cfg, "AI_INFERENCE");
mission.flag_sband_downlink = mission.phase_code == phase_code(cfg, "SBAND_DOWNLINK");

assert(~any(mission.flag_adcs_peak & mission.flag_adcs_average), ...
	'CARES:MissionSchedule', 'ADCS peak and average states overlap.');
pointing_count = double(mission.flag_sun_pointing) + ...
	double(mission.flag_nadir_pointing) + double(mission.flag_target_pointing) + ...
	double(mission.flag_strip_pointing) + double(mission.flag_gs_pointing) + ...
	double(mission.flag_slew);
assert(all(pointing_count(mission.flag_active) == 1), ...
	'CARES:MissionSchedule', 'Mission attitude states must be mutually exclusive.');
end


function code = phase_code(cfg, phase_name)
idx = find(cfg.phase.name == phase_name, 1, 'first');
assert(~isempty(idx), 'CARES:MissionConfig', 'Missing mission phase: %s', phase_name);
code = cfg.phase.code(idx);
end
