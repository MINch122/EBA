% Parameters for Orbit
if flag_data_orbit < 2
	%% Initialize if there is no structure
	if ~exist('rvt', 'var')
		rvt = struct();

		flag_data_orbit_update = 1;
	else
		rvt_old = rvt;

		flag_data_orbit_update = 0;
	end

	rvt.info.satname		= SatName;
	rvt.info.timestamp		= tmp_tnow;

	%%  Constants
	rvt.const.R = 6378.137;	% [km]
	rvt.const.mu_earth = 398600.4418;	% [km^3/s^2]
	rvt.const.J2_earth = 0.0010826267;
	rvt.const.w_earth = 7.292115e-5;	% [rad/s]

	%% User Defined
	rvt.userdef.h = Altitude; % [km]
	rvt.userdef.e = Eccentricity;
	rvt.userdef.epoch = EpochTime;
	rvt.userdef.mltan = MLTAN;
	rvt.userdef.simulation_duration_hours = SimDuration;
	rvt.userdef.simulation_duration_secs = SimDuration * 3600;
	rvt.userdef.sim_time_inter = SimStep;

	rvt.userdef.gs_lat = GroundStationSPH(1);
	rvt.userdef.gs_lon = GroundStationSPH(2);
	rvt.userdef.gs_alt = GroundStationSPH(3);
	rvt.userdef.min_elevation = GroundStationElv;

	%% Check if there is previous structure
	if ~flag_data_orbit_update
		tmp_names_rvt_ud = fieldnames(rvt_old.userdef);
		tmp_cmp_names = true(length(tmp_names_rvt_ud),1);
		for k = 1:length(tmp_names_rvt_ud)
			tmp_cmp_names(k,1) = sum(rvt_old.userdef.(tmp_names_rvt_ud{k}) == rvt.userdef.(tmp_names_rvt_ud{k}));
		end

		if sum(~tmp_cmp_names) == 0
			flag_data_orbit_update = 0;
			rvt = rvt_old;
		else
			flag_data_orbit_update = 1;
		end
	end
end

%% Generate Orbit Data
if flag_data_orbit_update
	raan_dot_sso_deg_per_day = 360/365.2422;	% [deg/day]

	datetime_initial_utc = datetime(rvt.userdef.epoch,'InputFormat','uuuu,MM,dd,HH,mm,ss','TimeZone','UTC');
	jdate_initial = juliandate(datetime_initial_utc);

	ttt_centuries = (jdate_initial - 2451545.0) / 36525.0;
	T_mil = ttt_centuries/10;

	[~, ~, meaneps_rad, ~, ~] = nutation(ttt_centuries, 0, 0);

	L0_deg = 280.4664567 + 360007.6982779*T_mil + 0.03032028*(T_mil^2) ...
		+ (T_mil^3)/49931 - (T_mil^4)/15299 - (T_mil^5)/1988000;
	L0_deg = mod(L0_deg, 360);

	L0_rad = L0_deg * (pi/180);

	alpha_m_rad = atan2(cos(meaneps_rad) * sin(L0_rad), cos(L0_rad));
	alpha_m_deg = alpha_m_rad * (180/pi);
	if alpha_m_deg < 0
		alpha_m_deg = alpha_m_deg + 360;
	end

	MLTAN_hours = rvt.userdef.mltan(1) + rvt.userdef.mltan(2)/60 + rvt.userdef.mltan(3)/3600;

	RAAN_initial_deg = alpha_m_deg + 15 * (MLTAN_hours - 12);
	RAAN_initial_deg = mod(RAAN_initial_deg, 360);

	a_semimajor_axis = rvt.const.R + rvt.userdef.h;
	n_mean_motion = sqrt(rvt.const.mu_earth / a_semimajor_axis^3);
	p_semilatus_rectum = a_semimajor_axis * (1 - rvt.userdef.e^2);

	RAAN_dot_SSO_rad_per_sec = raan_dot_sso_deg_per_day * (pi/180) / (24*3600);

	cos_i_numerator = 2 * RAAN_dot_SSO_rad_per_sec * (a_semimajor_axis^(3.5)) * (1 - rvt.userdef.e^2)^2;
	cos_i_denominator = 3 * rvt.const.J2_earth * rvt.const.R^2 * sqrt(rvt.const.mu_earth);
	cos_i = - cos_i_numerator / cos_i_denominator;

	i_inclination_deg = NaN;
	if cos_i >= -1 && cos_i <= 1
		i_inclination_rad = acos(cos_i);
		i_inclination_deg = i_inclination_rad * (180/pi);
	end

	RAAN_precession_rate_deg_per_usage = raan_dot_sso_deg_per_day / (rvt.userdef.simulation_duration_secs / rvt.userdef.sim_time_inter);
	number_of_steps = round(rvt.userdef.simulation_duration_secs / rvt.userdef.sim_time_inter);
	total_iterations = number_of_steps + 1; % 초기 상태 포함

	p_coe = p_semilatus_rectum;
	ecc_coe = rvt.userdef.e;
	incl_coe_rad = i_inclination_deg * (pi/180);
	argp_coe_rad = 0.0;
	arglat_param_coe = 0.0;
	truelon_param_coe = 0.0;
	lonper_param_coe = 0.0;

	loop_datetime_utc = datetime_initial_utc;
	raan_change_deg = 0 * raan_dot_sso_deg_per_day;
	time_elapsed_seconds = 0 * rvt.userdef.simulation_duration_secs;
	loop_RAAN_deg = mod(RAAN_initial_deg + raan_change_deg, 360); % 기존 loop_RAAN_deg를 덮어씀

	initial_arglat_rad = 0.0; % 초기 위치는 0으로 가정
	arglat_change_rad = n_mean_motion * time_elapsed_seconds;
	loop_arglat_rad = mod(initial_arglat_rad + arglat_change_rad, 2*pi); % 기존 loop_arglat_rad를 덮어씀

	time_data_utc = NaT(1, total_iterations, 'TimeZone', 'UTC');
	time_data_juliandate = zeros(1, total_iterations);

	position_eci_km = NaN(3, total_iterations);
	velocity_eci_kmps = NaN(3, total_iterations);

	position_ecef_km = NaN(3, total_iterations);
	velocity_ecef_kmps = NaN(3, total_iterations);

	trajectory_RAAN_deg = NaN(1, total_iterations);
	trajectory_nu_rad = NaN(1, total_iterations);

	gs_eci_km = NaN(3, total_iterations);

	sat_aer_gs = NaN(3, total_iterations);

	sun_eci_km = NaN(3, total_iterations);

	if ~isnan(i_inclination_deg)
		gs_ecef = zeros(3,1);
		gs_ecef(1) = (rvt.const.R + rvt.userdef.gs_alt) * cosd(rvt.userdef.gs_lat) * cosd(rvt.userdef.gs_lon);
		gs_ecef(2) = (rvt.const.R + rvt.userdef.gs_alt) * cosd(rvt.userdef.gs_lat) * sind(rvt.userdef.gs_lon);
		gs_ecef(3) = (rvt.const.R + rvt.userdef.gs_alt) * sind(rvt.userdef.gs_lat);

		R_ECEF2NEN = Rot2( -(rvt.userdef.gs_lat * pi/180 + pi/2)) * Rot3(rvt.userdef.gs_lon * pi/180);

		for k_idx = 1:total_iterations
			if k_idx > 1 % 초기 스텝 이후 값 업데이트
				loop_datetime_utc = loop_datetime_utc + seconds(rvt.userdef.sim_time_inter);
				loop_RAAN_deg = mod(loop_RAAN_deg + RAAN_precession_rate_deg_per_usage, 360);
				loop_arglat_rad = mod(loop_arglat_rad + n_mean_motion * rvt.userdef.sim_time_inter, 2*pi);
			end

			time_data_utc(k_idx) = loop_datetime_utc; %시간 저장 추가
			time_data_juliandate(k_idx) = juliandate(loop_datetime_utc);

			omega_coe_rad = loop_RAAN_deg * (pi/180);
			nu_coe_rad = loop_arglat_rad;

			trajectory_RAAN_deg(k_idx) = loop_RAAN_deg;
			trajectory_nu_rad(k_idx) = loop_arglat_rad;

			[r_ijk, v_ijk] = coe2rv(p_coe, ecc_coe, incl_coe_rad, omega_coe_rad, argp_coe_rad, nu_coe_rad, ...
				arglat_param_coe, truelon_param_coe, lonper_param_coe);


			position_eci_km(:,k_idx) = [r_ijk(1); r_ijk(2); r_ijk(3)];
			velocity_eci_kmps(:,k_idx) = [v_ijk(1); v_ijk(2); v_ijk(3)];

			R_ECI2ECEF_k = ECI2ECEF_simple(time_data_juliandate(k_idx));
			
			position_ecef_km(:,k_idx) = R_ECI2ECEF_k * position_eci_km(:,k_idx);
			velocity_ecef_kmps(:,k_idx) = R_ECI2ECEF_k * (velocity_eci_kmps(:,k_idx) - cross([0;0;1]*rvt.const.w_earth,position_eci_km(:,k_idx)));

			gs_eci_km(:,k_idx) = R_ECI2ECEF_k' * gs_ecef;
			
			tmp_sat_gs = R_ECEF2NEN * (position_ecef_km(:,k_idx) - gs_ecef);
			tmp_rho = norm(tmp_sat_gs);
			tmp_elv = -asin(tmp_sat_gs(3)/tmp_rho);
			tmp_azm = atan2(tmp_sat_gs(2), tmp_sat_gs(1));
			sat_aer_gs(:,k_idx) = [tmp_azm*180/pi, tmp_elv*180/pi, tmp_rho];

			auer = 149597870.0 /6378.1363;
			tmp_sun_eci_km = sun( time_data_juliandate(k_idx) );
			sun_eci_km(:,k_idx) = auer*tmp_sun_eci_km';
		end
	end

	tspan_sec = (time_data_juliandate - time_data_juliandate(1)) * 86400;
	ispan = 1:total_iterations;

	rvt.generated.len = total_iterations;
	rvt.generated.ispan = ispan;
	rvt.generated.tspan_sec = tspan_sec;
	rvt.generated.time_data_utc = time_data_utc;
	rvt.generated.time_data_juliandate = time_data_juliandate;
	rvt.generated.a_coe = a_semimajor_axis;
	rvt.generated.p_coe = p_coe;
	rvt.generated.ecc_coe = rvt.userdef.e;
	rvt.generated.incl_coe_rad = incl_coe_rad;
	rvt.generated.argp_coe_rad = argp_coe_rad;
	rvt.generated.arglat_param_coe = arglat_param_coe;
	rvt.generated.truelon_param_coe = truelon_param_coe;
	rvt.generated.lonper_param_coe = lonper_param_coe;
	rvt.generated.omega_coe_deg =  trajectory_RAAN_deg;
	rvt.generated.nu_coe_rad = trajectory_nu_rad;

	rvt.generated.position_eci_km = position_eci_km;		% [3 X N]
	rvt.generated.velocity_eci_kmps = velocity_eci_kmps;	% [3 X N]

	rvt.generated.position_ecef_km = position_ecef_km;		% [3 X N]
	rvt.generated.velocity_ecef_kmps = velocity_ecef_kmps;	% [3 X N]

	rvt.generated.gs_ecef_km = gs_ecef;		% [3 X 1]
	rvt.generated.gs_eci_km = gs_eci_km;		% [3 X N]

	rvt.generated.sat_aer_gs = sat_aer_gs;	% [3 X N]

	rvt.generated.sun_eci_km = sun_eci_km;

	%%
	tmp_fldnames = string(fieldnames(rvt));
	rvt.info.fieldnames = tmp_fldnames(2:end);

	if strlength(rvt.info.satname)
		rvt.info.tag = "rvt_" + rvt.info.satname + "_";
	else
		rvt.info.tag = "rvt_" + "NoName_";
	end
	rvt.info.tag = rvt.info.tag + "fldnum" + string(length(rvt.info.fieldnames)) + "_";
	rvt.info.tag = rvt.info.tag + replace(replace(string(rvt.info.timestamp),":","_")," ","_");

end

save("data_rvt_tmp.mat",'rvt');