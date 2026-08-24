% gen_flag_new
if (flag_data_flag < 2)
	%% Initialize if there is no structure
	if ~exist('flag', 'var')
		flag = struct();

		flag_data_flag_update = 1;
	else
		flag_old = flag;

		flag_data_flag_update = 0;
	end

end

% A cached flag file is valid only for the exact mission configuration.
if exist('mission_config','var') && flag_scn == 99
	mission_cache_is_current = exist('flag','var') && isfield(flag,'mission') && ...
		isfield(flag.mission,'config') && ...
		isequaln(flag.mission.config, mission_config);
	if ~mission_cache_is_current
		flag_data_flag_update = 1;
	end
end

if flag_data_flag_update || flag_data_orbit_update
	flag.info.satname		= SatName;
	flag.info.timestamp		= tmp_tnow;
	
	jd_arr = rvt.generated.time_data_juliandate;

	%flag_arr(:,1)에 eclipse 여부 저장
	len = rvt.generated.len;
	flag_arr = zeros(len,2); % (2열: [Eclipse 여부, Contact 여부]) ← 여기선 Eclipse만 설정

	for i = 1:len
		r = rvt.generated.position_eci_km(:,i);   % ECI 좌표 (1x3)
		jd = jd_arr(i);             % Julian Date

		lit = simpleEclipse(r, jd, 'e');    % 'e' = 타원체 지구 모델

		if strcmp(lit, 'yes')
			flag_arr(i,1) = 0;  % 햇빛 받음 (Dayside)
		else
			flag_arr(i,1) = 1;  % 그림자 (Eclipse)
		end
	end
	
	%flag contact
	for i = 1:len
		if rvt.generated.sat_aer_gs(2,i) >= rvt.userdef.min_elevation
			flag_arr(i, 2) = 1;
		else
			flag_arr(i, 2) = 0;
		end
	end

	% flag_mode = NaN;
	flag.flag_earlyorb = 0;
	flag.flag_standby = 1;
	flag.flag_contday = 2;
	flag.flag_contecl = 3;

	flag.flag_scn = flag_scn;


	%% Get Eclipse
	flag.flag_eclipse = logical(flag_arr(:,1));
	flag.flag_dayside = ~flag.flag_eclipse;
	%% Divide Mission Period 및 flag 생성
	if flag_scn
		% Find contact pass
		flag.flag_contact = logical(flag_arr(:,2));
	else
		flag.flag_contact = false(len,1);
	end

	if exist('mission_config','var') && flag_scn == 99
		mission_cfg_for_flags = mission_config;
	else
		mission_cfg_for_flags = cares_mission_config();
		mission_cfg_for_flags.enabled = false;
	end
	flag.mission = build_cares_mission_schedule(rvt.generated.tspan_sec, ...
		mission_cfg_for_flags);

	% Outside a CARES mission, retain the legacy contact-versus-sun logic.
	% During the mission sequence, the explicit phase attitude takes priority.
	flag.flag_sunpointing = (~flag.flag_contact & ~flag.mission.flag_active) | ...
		flag.mission.flag_sun_pointing;
	flag.flag_nadirpointing = flag.mission.flag_nadir_pointing | ...
		flag.mission.flag_target_pointing | flag.mission.flag_strip_pointing;
	flag.flag_targetpointing = flag.mission.flag_target_pointing;
	flag.flag_strippointing = flag.mission.flag_strip_pointing;
	flag.flag_gspointing = (flag.flag_contact & ~flag.mission.flag_active) | ...
		flag.mission.flag_gs_pointing;
	flag.flag_slewpointing = flag.mission.flag_slew;
	flag.flag_mission = flag.mission.flag_active;
	flag.flag_mission_orbit = flag.mission.flag_mission_orbit;

	%% Satellite Deployment Status
	if flag_att_apply
		flag.bus_shape_status = predata.bus_shape_status;
	else
		flag.bus_shape_status = ~(~flag_scn);
	end

	%%
	tmp_fldnames = string(fieldnames(flag));
	flag.info.fieldnames = tmp_fldnames(2:end);

	if strlength(flag.info.satname)
		flag.info.tag = "flag_" + flag.info.satname + "_";
	else
		flag.info.tag = "flag_" + "NoName_";
	end
	flag.info.tag = flag.info.tag + "fldnum" + string(length(flag.info.fieldnames)) + "_";
	flag.info.tag = flag.info.tag + replace(replace(string(flag.info.timestamp),":","_")," ","_");

end

save("data_flag_tmp.mat",'flag');
