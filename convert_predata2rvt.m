satname = "cosmic";

istep = simulation_time_interval;
tmp_if = predata.ind_sim_last+2;
ispan = 1:istep:tmp_if;
if ispan(end) ~= tmp_if
	ispan = [ispan, tmp_if];
end

% Time
tmp_epoch = predata.time_sim_epoch;
rvt.date_val = tmp_epoch(1:3);
rvt.time_val = tmp_epoch(4:6);

tmp_tspan = predata.time_sim_span(ispan);
len = length(tmp_tspan);
time_data_utc = NaT(1, len, 'TimeZone', 'UTC');
for k = 1:len
	time_data_utc(k) = datetime(tmp_epoch, 'TimeZone', 'UTC') + duration([0, 0, tmp_tspan(k)]);
end
rvt.time_data_utc = time_data_utc;

rvt.simulation_duration_hours = tmp_tspan(end) / 3600 ;
rvt.simulation_duration_secs = tmp_tspan(end);
rvt.sim_time_inter = simulation_time_interval;
rvt.simulation_time_interval = 3600/rvt.sim_time_inter;


% Orbit
tmpvarname = "state_"+satname+"_orb_ECI";
tmp_rvarr = predata.(tmpvarname);
rvt.position_eci_km = tmp_rvarr(ispan,1:3);
rvt.velocity_eci_kmps = tmp_rvarr(ispan,4:6);

% Attitude
tmpvarname = "state_"+satname+"_att_ECI2Body";
rvt.quaternion = predata.(tmpvarname)(ispan,:);

tmpvarname = "state_"+satname+"_anv_ECI2Body_Body";
rvt.angularrate_radps = predata.(tmpvarname)(ispan,:);

