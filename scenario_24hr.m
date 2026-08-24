% Full-duration CARES energy-balance scenario.
%
% The existing standby load is the baseline.  Mission phases replace the
% state of the affected subsystem so aggregate component specifications are
% never double-counted with their standby component channels.

len_sc = length(t_ch);
scn.SC24HR.info.len = len_sc;
scn.SC24HR.info.time_in_sec = t_ch;
scn.SC24HR.info.flag_eclipse = flag_eclipse_ch;
scn.SC24HR.info.flag_contact = flag_contact_ch;
scn.SC24HR.info.flag_sunpointing = flag_sunpointing_ch;

mission = flag.mission;
scn.SC24HR.info.flag_mission = mission.flag_active;
scn.SC24HR.info.flag_mission_orbit = mission.flag_mission_orbit;
scn.SC24HR.info.mode_code = mission.phase_code;
scn.SC24HR.info.mode_payload = double(mission.flag_payload_capture | ...
	mission.flag_payload_processing);
scn.SC24HR.info.orbit_index = mission.orbit_index;
scn.SC24HR.info.cycle_position = mission.cycle_position;
scn.SC24HR.info.mission_config = mission_config;

%% Legacy standby/generation baseline (preserved)
scn.SC24HR.eload.OBC = ones(len_sc,1) * pwr.OBC.ON;
scn.SC24HR.eload.YSOBC = ones(len_sc,1) * pwr.YSOBC.ON;
scn.SC24HR.eload.UANT_MCU = ones(len_sc,1) * pwr.UANT_MCU.ON;

scn.SC24HR.eload.UTX = ones(len_sc,1) * pwr.UTX.TX;

scn.SC24HR.eload.PCDU = ones(len_sc,1) * pwr.PCDU.ON;

scn.SC24HR.eload.Cubecomputer = ones(len_sc,1) * pwr.Cubecomputer.ON;
scn.SC24HR.eload.Cubesense_Sun = ones(len_sc,1) * pwr.Cubesense_Sun.BASE;
scn.SC24HR.eload.Cubesense_Sun(scn.SC24HR.info.flag_sunpointing,1) = ...
	pwr.Cubesense_Sun.SUN_POINTING;
scn.SC24HR.eload.CubeMag_Deployable = ones(len_sc,1) * pwr.CubeMag_Deployable.ON;
scn.SC24HR.eload.CubeWheel_3V3 = ones(len_sc,1) * pwr.CubeWheel_3V3.BASE;
scn.SC24HR.eload.CubeWheel_12V = ones(len_sc,1) * pwr.CubeWheel_12V.SUN;
scn.SC24HR.eload.CubeTorquers = zeros(len_sc,1);

% GNSS 풀가동 (항상 1.3W)
scn.SC24HR.eload.GRX = ones(len_sc,1) * pwr.GRX.ON;


%% Mission-only channels default to OFF
scn.SC24HR.eload.ADCS_STACK = zeros(len_sc,1);
scn.SC24HR.eload.HyperScout2 = zeros(len_sc,1);
scn.SC24HR.eload.AI_Processor = zeros(len_sc,1);

scn.SC24HR.eload.Battery_Heater = zeros(len_sc,1);

% [수정] S-band는 평소 대기(0.42W), 임무 중에만 9.0 W로 오버레이됨
scn.SC24HR.eload.STRX_DATA = ones(len_sc,1) * pwr.STRX_DATA.ON;

%% CARES mission overlay
if mission.enabled && any(mission.flag_active)
	mission_active = mission.flag_active;

	% Replace the individual CubeADCS component channels with the aggregate
	% CubeADCS Stack state from the mission power table.
	adcs_component_fields = { ...
		'Cubecomputer', 'Cubesense_Sun', 'CubeMag_Deployable', ...
		'CubeWheel_3V3', 'CubeWheel_12V', 'CubeTorquers'};
	for field_idx = 1:numel(adcs_component_fields)
		field_name = adcs_component_fields{field_idx};
		scn.SC24HR.eload.(field_name)(mission_active,1) = 0;
	end

	scn.SC24HR.eload.ADCS_STACK(mission.flag_adcs_average,1) = ...
		pwr.ADCS_STACK.(char(mission_config.power.adcs_point_state));
	scn.SC24HR.eload.ADCS_STACK(mission.flag_adcs_peak,1) = ...
		pwr.ADCS_STACK.(char(mission_config.power.adcs_slew_state));

	% UHF uplink replaces the standby UHF transmitter state for this phase.
	scn.SC24HR.eload.UTX(mission.flag_uhf_uplink,1) = ...
		pwr.UTX.(char(mission_config.power.uhf_uplink_state));

	scn.SC24HR.eload.HyperScout2(mission.flag_payload_capture,1) = ...
		pwr.HyperScout2.(char(mission_config.power.payload_capture_state));
	scn.SC24HR.eload.HyperScout2(mission.flag_payload_processing,1) = ...
		pwr.HyperScout2.(char(mission_config.power.payload_processing_state));
	scn.SC24HR.eload.AI_Processor(mission.flag_ai_inference,1) = ...
		pwr.AI_Processor.(char(mission_config.power.ai_state));
	scn.SC24HR.eload.STRX_DATA(mission.flag_sband_downlink,1) = ...
		pwr.STRX_DATA.(char(mission_config.power.sband_tx_state));
end

%% Channel metadata and final total (must remain after every overlay)
tmpnamelist = fieldnames(CHANNEL_FIELD);
for k = 1:length(tmpnamelist)
	scn.SC24HR.info.voltage_kind.(tmpnamelist{k}) = pwr.(tmpnamelist{k}).Vkind;
end

scn.SC24HR = UpdateTotalLoad(scn.SC24HR);
