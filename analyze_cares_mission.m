function summary = analyze_cares_mission(time_in_sec, mission, load_W, ...
	generation_W, soc_pct, batsp, cfg, available_generation_W, curtailment_W)
%ANALYZE_CARES_MISSION Produce auditable per-orbit energy and DoD metrics.

t = time_in_sec(:);
load_W = load_W(:);
generation_W = generation_W(:);
if nargin < 8 || isempty(available_generation_W)
	available_generation_W = generation_W;
else
	available_generation_W = available_generation_W(:);
end
if nargin < 9 || isempty(curtailment_W)
	curtailment_W = zeros(size(generation_W));
else
	curtailment_W = curtailment_W(:);
end
soc_pct = soc_pct(:);
n = numel(t);

assert(numel(load_W) == n && numel(generation_W) == n && ...
		numel(available_generation_W) == n && numel(curtailment_W) == n && ...
		numel(soc_pct) == n, ...
	'CARES:MissionAnalysis', 'Mission analysis vectors must have equal lengths.');
assert(numel(mission.orbit_index) == n && numel(mission.flag_active) == n, ...
	'CARES:MissionAnalysis', 'Mission schedule length must match the time vector.');
assert(all(isfinite(t)) && (n < 2 || all(diff(t) > 0)), ...
	'CARES:MissionAnalysis', 'Time values must be finite and strictly increasing.');

dt = diff(t);
if isempty(dt)
	nominal_step_sec = 0;
elseif isfield(cfg, 'time') && ~isempty(cfg.time.nominal_step_sec)
	nominal_step_sec = cfg.time.nominal_step_sec;
else
	nominal_step_sec = median(dt);
end
if cfg.time.use_uniform_sample_clock && ~isempty(dt)
	clock_tolerance_sec = max(1e-3, nominal_step_sec * 1e-6);
	if numel(dt) > 1
		regular_dt = dt(1:end-1);
	else
		regular_dt = [];
	end
	regular_clock_ok = isempty(regular_dt) || ...
		max(abs(regular_dt - nominal_step_sec)) <= clock_tolerance_sec;
	final_clock_ok = dt(end) <= nominal_step_sec + clock_tolerance_sec;
	assert(regular_clock_ok && final_clock_ok, ...
		'CARES:MissionAnalysis', ...
		'Time samples contain a gap inconsistent with the uniform mission clock.');
end
eff_generation_factor = batsp.eff_tmp/100 * batsp.eff_id/100 * batsp.eff_bcr/100;
generation_eff_W = generation_W * eff_generation_factor;
battery_load_W = load_W / batsp.eff_pcm * 100;

orbit_ids = unique(double(mission.orbit_index(mission.orbit_index > 0)), 'stable');
row_count = numel(orbit_ids);

OrbitIndex = zeros(row_count,1);
CyclePosition = zeros(row_count,1);
IsMissionOrbit = false(row_count,1);
ModelVersion = repmat(string(cfg.version), row_count, 1);
ZeroGenerationDuringMissionOrbit = repmat( ...
	logical(cfg.orbit.zero_generation_during_mission_orbit), row_count, 1);
OrbitPeriod_sec = repmat(cfg.orbit.period_sec, row_count, 1);
Duration_sec = zeros(row_count,1);
MissionActive_sec = zeros(row_count,1);
Load_Wh = zeros(row_count,1);
RawGeneration_Wh = zeros(row_count,1);
AvailableRawGeneration_Wh = zeros(row_count,1);
EffectiveGeneration_Wh = zeros(row_count,1);
BatteryLoad_Wh = zeros(row_count,1);
ChargeCurtailment_Wh = zeros(row_count,1);
TheoreticalNetBatteryEnergy_Wh = zeros(row_count,1);
NetBatteryEnergy_Wh = zeros(row_count,1);
StartSoC_pct = NaN(row_count,1);
MinSoC_pct = NaN(row_count,1);
EndSoC_pct = NaN(row_count,1);
AbsoluteDoD_pct = NaN(row_count,1);
SoCDropToMinimum_pct = NaN(row_count,1);
IsCompleteOrbit = false(row_count,1);
IsCompleteMissionSequence = false(row_count,1);

for row = 1:row_count
	orbit_id = orbit_ids(row);
	sample_mask = double(mission.orbit_index) == orbit_id;
	indices = find(sample_mask);
	% Match analy_soc_new's left-endpoint integration: every interval belongs
	% to the orbit of its left sample, including an interval crossing a boundary.
	interval_indices = indices(indices < n);

	OrbitIndex(row) = orbit_id;
	CyclePosition(row) = double(mission.cycle_position(indices(1)));
	IsMissionOrbit(row) = mission.flag_mission_orbit(indices(1));
	Duration_sec(row) = sum(dt(interval_indices));
	MissionActive_sec(row) = sum(dt(interval_indices) .* ...
		double(mission.flag_active(interval_indices)));
	Load_Wh(row) = sum(load_W(interval_indices) .* dt(interval_indices)) / 3600;
	RawGeneration_Wh(row) = sum(generation_W(interval_indices) .* dt(interval_indices)) / 3600;
	AvailableRawGeneration_Wh(row) = sum(available_generation_W(interval_indices) .* ...
		dt(interval_indices)) / 3600;
	EffectiveGeneration_Wh(row) = sum(generation_eff_W(interval_indices) .* dt(interval_indices)) / 3600;
	BatteryLoad_Wh(row) = sum(battery_load_W(interval_indices) .* dt(interval_indices)) / 3600;
	ChargeCurtailment_Wh(row) = sum(curtailment_W(interval_indices) .* ...
		dt(interval_indices)) / 3600;
	TheoreticalNetBatteryEnergy_Wh(row) = ...
		EffectiveGeneration_Wh(row) - BatteryLoad_Wh(row);
	NetBatteryEnergy_Wh(row) = TheoreticalNetBatteryEnergy_Wh(row) - ...
		ChargeCurtailment_Wh(row);
	StartSoC_pct(row) = soc_pct(indices(1));
	if isempty(interval_indices)
		end_sample_index = indices(end);
	else
		end_sample_index = min(interval_indices(end) + 1, n);
	end
	MinSoC_pct(row) = min(soc_pct(indices(1):end_sample_index));
	EndSoC_pct(row) = soc_pct(end_sample_index);
	AbsoluteDoD_pct(row) = 100 - MinSoC_pct(row);
	SoCDropToMinimum_pct(row) = StartSoC_pct(row) - MinSoC_pct(row);
	start_offset_sec = mission.time_in_orbit_sec(indices(1));
	starts_at_boundary = start_offset_sec <= nominal_step_sec + 1e-6;
	reaches_end_boundary = start_offset_sec + Duration_sec(row) >= ...
		cfg.orbit.period_sec - nominal_step_sec - 1e-6;
	IsCompleteOrbit(row) = starts_at_boundary && reaches_end_boundary;
	IsCompleteMissionSequence(row) = ~IsMissionOrbit(row) || ...
		MissionActive_sec(row) >= cfg.phase.total_duration_sec - ...
		nominal_step_sec - 1e-6;
end

summary.info.version = cfg.version;
summary.info.effective_generation_factor = eff_generation_factor;
summary.info.battery_load_efficiency = batsp.eff_pcm/100;
summary.info.zero_generation_during_mission_orbit = ...
	logical(cfg.orbit.zero_generation_during_mission_orbit);
summary.info.mission_sequence_duration_sec = cfg.phase.total_duration_sec;
summary.info.cycle_length_orbits = cfg.orbit.cycle_length_orbits;
summary.info.mission_positions = cfg.orbit.mission_positions;
summary.info.nominal_step_sec = nominal_step_sec;
summary.info.phase_timing_quantization_bound_sec = nominal_step_sec;
summary.config = cfg;
summary.orbit_table = table(ModelVersion, ZeroGenerationDuringMissionOrbit, ...
	OrbitPeriod_sec, OrbitIndex, CyclePosition, IsMissionOrbit, ...
	Duration_sec, MissionActive_sec, Load_Wh, RawGeneration_Wh, ...
	AvailableRawGeneration_Wh, ...
	EffectiveGeneration_Wh, BatteryLoad_Wh, ChargeCurtailment_Wh, ...
	TheoreticalNetBatteryEnergy_Wh, NetBatteryEnergy_Wh, ...
	StartSoC_pct, MinSoC_pct, EndSoC_pct, AbsoluteDoD_pct, ...
	SoCDropToMinimum_pct, ...
	IsCompleteOrbit, IsCompleteMissionSequence);

summary.total.mission_orbit_count_started = numel(unique( ...
	double(mission.orbit_index(mission.flag_active))));
summary.total.mission_orbit_count_completed = sum(IsMissionOrbit & ...
	IsCompleteOrbit & IsCompleteMissionSequence);
% A sequence may finish even when the surrounding orbit is truncated by the
% simulation end, so report sequence and complete-orbit counts separately.
summary.total.mission_sequence_count_started = ...
	summary.total.mission_orbit_count_started;
summary.total.mission_sequence_count_completed = sum(IsMissionOrbit & ...
	IsCompleteMissionSequence);
summary.total.minimum_soc_pct = min(soc_pct);
summary.total.maximum_absolute_dod_pct = 100 - summary.total.minimum_soc_pct;
summary.total.final_soc_pct = soc_pct(end);
summary.total.load_energy_Wh = sum(load_W(1:end-1) .* dt) / 3600;
summary.total.raw_generation_Wh = sum(generation_W(1:end-1) .* dt) / 3600;
summary.total.available_raw_generation_Wh = ...
	sum(available_generation_W(1:end-1) .* dt) / 3600;
summary.total.effective_generation_Wh = sum(generation_eff_W(1:end-1) .* dt) / 3600;
summary.total.charge_curtailment_Wh = ...
	sum(curtailment_W(1:end-1) .* dt) / 3600;
summary.total.net_battery_energy_Wh = summary.total.effective_generation_Wh - ...
	summary.total.charge_curtailment_Wh - ...
	sum(battery_load_W(1:end-1) .* dt) / 3600;

complete_mission = IsMissionOrbit & IsCompleteOrbit & IsCompleteMissionSequence;
complete_generation = ~IsMissionOrbit & IsCompleteOrbit;
summary.validation.complete_mission_orbit_count = sum(complete_mission);
summary.validation.complete_generation_orbit_count = sum(complete_generation);
summary.validation.orbit_table_load_energy_Wh = sum(Load_Wh);
summary.validation.orbit_table_raw_generation_Wh = sum(RawGeneration_Wh);
summary.validation.load_energy_reconciliation_error_Wh = ...
	summary.validation.orbit_table_load_energy_Wh - summary.total.load_energy_Wh;
summary.validation.raw_generation_reconciliation_error_Wh = ...
	summary.validation.orbit_table_raw_generation_Wh - summary.total.raw_generation_Wh;
summary.validation.mean_mission_orbit_load_Wh = mean_or_nan(Load_Wh(complete_mission));
summary.validation.mean_generation_orbit_load_Wh = mean_or_nan(Load_Wh(complete_generation));
summary.validation.mean_generation_orbit_generation_Wh = ...
	mean_or_nan(RawGeneration_Wh(complete_generation));
summary.validation.target_mission_orbit_load_Wh = ...
	cfg.validation.target_mission_orbit_load_Wh;
summary.validation.period_normalization_factor = ...
	cfg.validation.document_orbit_period_sec / cfg.orbit.period_sec;
summary.validation.mean_mission_orbit_load_normalized_to_document_period_Wh = ...
	summary.validation.mean_mission_orbit_load_Wh * ...
	summary.validation.period_normalization_factor;
summary.validation.mission_energy_relative_error = relative_error( ...
	summary.validation.mean_mission_orbit_load_normalized_to_document_period_Wh, ...
	cfg.validation.target_mission_orbit_load_Wh);
summary.validation.mission_energy_matches_target = ...
	summary.validation.mission_energy_relative_error <= ...
	cfg.validation.energy_match_tolerance_fraction;
summary.validation.target_generation_orbit_load_Wh = ...
	cfg.validation.target_generation_orbit_load_Wh;
summary.validation.mean_generation_orbit_load_normalized_to_document_period_Wh = ...
	summary.validation.mean_generation_orbit_load_Wh * ...
	summary.validation.period_normalization_factor;
summary.validation.generation_load_relative_error = relative_error( ...
	summary.validation.mean_generation_orbit_load_normalized_to_document_period_Wh, ...
	cfg.validation.target_generation_orbit_load_Wh);
summary.validation.generation_load_matches_target = ...
	summary.validation.generation_load_relative_error <= ...
	cfg.validation.energy_match_tolerance_fraction;
summary.validation.target_generation_orbit_generation_Wh = ...
	cfg.validation.target_generation_orbit_generation_Wh;
summary.validation.mean_generation_orbit_generation_normalized_to_document_period_Wh = ...
	summary.validation.mean_generation_orbit_generation_Wh * ...
	summary.validation.period_normalization_factor;
summary.validation.generation_energy_relative_error = relative_error( ...
	summary.validation.mean_generation_orbit_generation_normalized_to_document_period_Wh, ...
	cfg.validation.target_generation_orbit_generation_Wh);
summary.validation.generation_energy_matches_target = ...
	summary.validation.generation_energy_relative_error <= ...
	cfg.validation.energy_match_tolerance_fraction;

summary.constraints.dod_life_goal_pct = cfg.constraints.dod_life_goal_pct;
summary.constraints.dod_design_limit_pct = cfg.constraints.dod_design_limit_pct;
summary.constraints.dod_requirement_pct = cfg.constraints.dod_requirement_pct;
summary.constraints.maximum_complete_mission_soc_drop_pct = ...
	max_or_nan(SoCDropToMinimum_pct(complete_mission));
summary.constraints.meets_life_goal = summary.total.maximum_absolute_dod_pct <= ...
	cfg.constraints.dod_life_goal_pct;
summary.constraints.meets_design_limit = summary.total.maximum_absolute_dod_pct < ...
	cfg.constraints.dod_design_limit_pct;
summary.constraints.meets_requirement = summary.total.maximum_absolute_dod_pct < ...
	cfg.constraints.dod_requirement_pct;
end


function value = mean_or_nan(values)
if isempty(values)
	value = NaN;
else
	value = mean(values);
end
end


function value = max_or_nan(values)
if isempty(values)
	value = NaN;
else
	value = max(values);
end
end


function value = relative_error(actual, target)
if isnan(actual) || target == 0
	value = NaN;
else
	value = abs(actual - target) / abs(target);
end
end
