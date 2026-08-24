% SatName = "YOURSATNAME";

predata_fields = string(fieldnames(predata));
state_orb_suffix = "_orb_ECI";
state_att_suffix = "_att_ECI2Body";
state_anv_suffix = "_anv_ECI2Body_Body";

sat_prefix = string(SatName);
orbit_field = "state_" + sat_prefix + state_orb_suffix;

if ~ismember(orbit_field, predata_fields)
	candidate_orbit_fields = predata_fields(endsWith(predata_fields, state_orb_suffix) & startsWith(predata_fields, "state_"));
	if isempty(candidate_orbit_fields)
		error("No orbit state field matching '*%s' was found in the attitude result file.", state_orb_suffix);
	elseif numel(candidate_orbit_fields) == 1
		orbit_field = candidate_orbit_fields(1);
		sat_prefix = extractBefore(extractAfter(orbit_field, "state_"), state_orb_suffix);
	else
		error("SatName '%s' did not match any field in the attitude result file. Candidates: %s", ...
			SatName, strjoin(candidate_orbit_fields, ", "));
	end
end

att_field = "state_" + sat_prefix + state_att_suffix;
anv_field = "state_" + sat_prefix + state_anv_suffix;

if ~ismember(att_field, predata_fields)
	error("Required attitude field '%s' was not found in the attitude result file.", att_field);
end
if ~ismember(anv_field, predata_fields)
	error("Required angular-rate field '%s' was not found in the attitude result file.", anv_field);
end

istep = rvt.userdef.sim_time_inter;
tmp_if = predata.ind_sim_last + 2;
ispan = 1:istep:tmp_if;
if ispan(end) ~= tmp_if
	ispan = [ispan, tmp_if];
end

tmp_epoch = predata.time_sim_epoch;
tmp_tspan = predata.time_sim_span(ispan);
len = length(tmp_tspan);

% Time
rvt.userdef.epoch = tmp_epoch;
rvt.userdef.simulation_duration_hours = tmp_tspan(end) / 3600;
rvt.userdef.simulation_duration_secs = tmp_tspan(end);

time_data_utc = NaT(1, len, 'TimeZone', 'UTC');
time_data_juliandate = zeros(1, len);
for k = 1:len
	time_data_utc(k) = datetime(tmp_epoch, 'TimeZone', 'UTC') + seconds(tmp_tspan(k));
	time_data_juliandate(k) = juliandate(time_data_utc(k));
end

rvt.generated.len = len;
rvt.generated.ispan = 1:len;
rvt.generated.tspan_sec = tmp_tspan;
rvt.generated.time_data_utc = time_data_utc;
rvt.generated.time_data_juliandate = time_data_juliandate;

% Orbit
tmp_rvarr = predata.(orbit_field);
rvt.generated.position_eci_km = tmp_rvarr(ispan,1:3)' * 1e-3;
rvt.generated.velocity_eci_kmps = tmp_rvarr(ispan,4:6)' * 1e-3;

% Recompute derived orbit products to keep the downstream EBA pipeline consistent.
position_ecef_km = NaN(3, len);
velocity_ecef_kmps = NaN(3, len);
gs_eci_km = NaN(3, len);
sat_aer_gs = NaN(3, len);
sun_eci_km = NaN(3, len);

gs_ecef = zeros(3,1);
gs_ecef(1) = (rvt.const.R + rvt.userdef.gs_alt) * cosd(rvt.userdef.gs_lat) * cosd(rvt.userdef.gs_lon);
gs_ecef(2) = (rvt.const.R + rvt.userdef.gs_alt) * cosd(rvt.userdef.gs_lat) * sind(rvt.userdef.gs_lon);
gs_ecef(3) = (rvt.const.R + rvt.userdef.gs_alt) * sind(rvt.userdef.gs_lat);

R_ECEF2NEN = Rot2(-(rvt.userdef.gs_lat * pi/180 + pi/2)) * Rot3(rvt.userdef.gs_lon * pi/180);
auer = 149597870.0 / 6378.1363;

for k = 1:len
	R_ECI2ECEF_k = ECI2ECEF_simple(time_data_juliandate(k));

	position_ecef_km(:,k) = R_ECI2ECEF_k * rvt.generated.position_eci_km(:,k);
	velocity_ecef_kmps(:,k) = R_ECI2ECEF_k * ...
		(rvt.generated.velocity_eci_kmps(:,k) - cross([0;0;1] * rvt.const.w_earth, rvt.generated.position_eci_km(:,k)));

	gs_eci_km(:,k) = R_ECI2ECEF_k' * gs_ecef;

	tmp_sat_gs = R_ECEF2NEN * (position_ecef_km(:,k) - gs_ecef);
	tmp_rho = norm(tmp_sat_gs);
	tmp_elv = -asin(tmp_sat_gs(3) / tmp_rho);
	tmp_azm = atan2(tmp_sat_gs(2), tmp_sat_gs(1));
	sat_aer_gs(:,k) = [tmp_azm * 180/pi; tmp_elv * 180/pi; tmp_rho];

	tmp_sun_eci_km = sun(time_data_juliandate(k));
	sun_eci_km(:,k) = auer * tmp_sun_eci_km';
end

rvt.generated.position_ecef_km = position_ecef_km;
rvt.generated.velocity_ecef_kmps = velocity_ecef_kmps;
rvt.generated.gs_ecef_km = gs_ecef;
rvt.generated.gs_eci_km = gs_eci_km;
rvt.generated.sat_aer_gs = sat_aer_gs;
rvt.generated.sun_eci_km = sun_eci_km;

% Attitude
rvt.generated.quaternion = predata.(att_field)(ispan,:);
rvt.quaternion = rvt.generated.quaternion;

rvt.generated.angularrate_radps = predata.(anv_field)(ispan,:);
rvt.angularrate_radps = rvt.generated.angularrate_radps;

if isfield(predata, 'bus_shape_status')
	rvt.generated.bus_shape_status = predata.bus_shape_status;
end

save("data_rvt_tmp.mat",'rvt');
