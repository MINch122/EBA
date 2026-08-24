addpath(genpath(pwd))
% tmp_tnow = datetime('now');

%% Get Angle b.t.w. Sun & Solar Cells
% 0		rad -> full charging / pointing Sun
% pi/2	rad -> non-charging
% @Eclipse:: all values are "pi/2"
%--Basic Equation for Nadir Pointing--%
% angle_SUN_CELL = acos(dot(pos_SAT_ECI,pos_rel_SAT2SUN_ECI)/norm(pos_SAT_ECI)/norm(pos_rel_SAT2SUN_ECI));
%-------------------------------------%

% Ground Target pointing mode
% p_ANT = [0,0,1];	p_SolarCell = [0,0,-1];		%	it means that pos_rel_GS2SAT_ECI == p_SolarCell_ECI

analy_res.pwrgen.info.satname		= SatName;
analy_res.pwrgen.info.timestamp		= tmp_tnow;

len = rvt.generated.len;

% Vector in ECI
pos_SAT_ECI = rvt.generated.position_eci_km';
pos_SUN_ECI = rvt.generated.sun_eci_km';
pos_rel_SAT2SUN_ECI = pos_SUN_ECI - pos_SAT_ECI;
pos_GS_ECI = rvt.generated.gs_eci_km';
pos_rel_GS2SAT_ECI = pos_SAT_ECI - pos_GS_ECI;

if ~flag_att_apply
	batsp.NumArray = 1;

	angle_sun_cell = acos(sum(pos_SAT_ECI.*pos_rel_SAT2SUN_ECI,2) ./ sqrt(sum(pos_SAT_ECI.^2,2)) ./ sqrt(sum(pos_rel_SAT2SUN_ECI.^2,2))); % [rad]

	angle_sun_cell(flag.flag_sunpointing&flag.flag_dayside,1) = 0;			% Set to 0 @Sun pointing
	if isfield(flag, 'flag_gspointing')
		flag_gs_for_power = flag.flag_gspointing;
	else
		flag_gs_for_power = flag.flag_contact;
	end
	gs_dayside = flag_gs_for_power & flag.flag_dayside;
	angle_sun_cell(gs_dayside,1) = acos(sum(pos_rel_GS2SAT_ECI(gs_dayside,:).*pos_rel_SAT2SUN_ECI(gs_dayside,:),2) ./ sqrt(sum(pos_rel_GS2SAT_ECI(gs_dayside,:).^2,2)) ./ sqrt(sum(pos_rel_SAT2SUN_ECI(gs_dayside,:).^2,2)));
	if isfield(flag, 'flag_slewpointing') && exist('mission_config','var')
		slew_factor = mission_config.power.slew_generation_factor;
		angle_sun_cell(flag.flag_slewpointing,1) = acos(slew_factor);
	end
	angle_sun_cell(angle_sun_cell > pi/2,1) = pi/2;	% Cut values over pi/2
	angle_sun_cell(flag.flag_eclipse,1) = pi/2;		% Set to pi/2 @Eclipse

else

	angle_sun_cell = zeros(len,batsp.NumArray);
	q_hist = rvt.generated.quaternion;

	if (flag.bus_shape_status == 0)
		batsp.cellaxis = batsp.cellaxis_stw;
	else
		batsp.cellaxis = batsp.cellaxis_dep;
	end

	for k = 1:len
		R_ECI2Body = quat2dcm(q_hist(k,:));
		for j = 1:batsp.NumArray
			if nnz(batsp.cellaxis(:,j) ~= 0)
				tmp_cell_vec_eci = R_ECI2Body'*batsp.cellaxis(:,j);	% Body -> ECI
				angle_sun_cell(k,j) = acos(dot(tmp_cell_vec_eci,pos_rel_SAT2SUN_ECI(k,:)') ./ norm(tmp_cell_vec_eci) ./ norm(pos_rel_SAT2SUN_ECI(k,:)')); % [rad]
			else
				angle_sun_cell(k,j) = pi/2;
			end

		end
	end

	for j = 1:batsp.NumArray
		% ↓UHF 통신을 위해서 딱히 지상국 지향을 안 하기 때문에 주석 처리 함↓
		% angle_SUN_CELL(flag.flag_contact&flag.flag_dayside,j) = acos(sum(pos_rel_GS2SAT_ECI(flag.flag_contact&flag.flag_dayside,:).*pos_rel_SAT2SUN_ECI(flag.flag_contact&flag.flag_dayside,:),2) ./ sqrt(sum(pos_rel_GS2SAT_ECI(flag.flag_contact&flag.flag_dayside,:).^2,2)) ./ sqrt(sum(pos_rel_SAT2SUN_ECI(flag.flag_contact&flag.flag_dayside,:).^2,2)));

		angle_sun_cell(angle_sun_cell(:,j) > pi/2,j) = pi/2;   % Cut values over pi/2
		angle_sun_cell(flag.flag_eclipse,j) = pi/2;		% Set to pi/2 @Eclipse

		% ↓Early Orbit에서 자세 지향 안 했을 때를 분석하는 것이기 때문에 주석 처리함↓
		% angle_SUN_CELL(flag.flag_sunpointing,j) = 0;			% Set to 0 @Sun pointing
	end
end

%% Power generation
tspan_sec = rvt.generated.tspan_sec;

deltp = zeros(len, 1);
power = zeros(len, 1);


if ~flag_att_apply
	Pmp = zeros(len,1);
	Pgen = zeros(len,1);

	for i = 1:len

		Pmp(i, 1) = sum(batsp.Npvs.*batsp.Npvp)*(batsp.Vmp_eol*batsp.Imp_eol)*cos(angle_sun_cell(i,1));

		Pgen(i, :) = sum(Pmp(i, :));
	end

else
	Pmp = zeros(len,batsp.NumArray);
	Pgen = zeros(len,1);

	for i = 1:len
		for j = 1:batsp.NumArray
			Pmp(i, j) = (batsp.Npvs(j)*batsp.Npvp(j))*(batsp.Vmp_eol*batsp.Imp_eol)*cos(angle_sun_cell(i,j));
		end
		Pgen(i, :) = sum(Pmp(i, :));
	end

end

% Preserve physically available generation before any conservative derating
% or mission-orbit inhibit is applied.
Pmp_available = Pmp;
Pgen_available = Pgen;

% The source workbook uses zero generation for the entire mission orbit as
% a conservative energy-balance case.  This is configurable so an actual
% attitude-dependent generation result can be retained for sensitivity runs.
generation_inhibited = false(len,1);
if isfield(flag, 'mission') && flag.mission.enabled && ...
		flag.mission.zero_generation_during_mission_orbit
	generation_inhibited = flag.mission.flag_mission_orbit;
	Pgen(generation_inhibited,1) = 0;
	Pmp(generation_inhibited,:) = 0;
end

if ~flag_scn && ~flag_att_apply
	Pgen(:) = 0;
end

for i=1:len-1
	deltp(i+1,1) = Pgen(i,1) * (tspan_sec(i+1)-tspan_sec(i));
	power(i+1,1) = power(i,1) + deltp(i+1,1)/3600;
end


%% Re-arrange Results
analy_res.pwrgen.info.src_tag = [rvt.info.tag; flag.info.tag; pwr.info.tag; batsp.info.tag];
analy_res.pwrgen.info.timestamp = tmp_tnow;

analy_res.pwrgen.angle_sun_cell = angle_sun_cell;
analy_res.pwrgen.Pmp = Pmp;
analy_res.pwrgen.Pgen = Pgen;
analy_res.pwrgen.Pmp_available = Pmp_available;
analy_res.pwrgen.Pgen_available = Pgen_available;
analy_res.pwrgen.flag_generation_inhibited = generation_inhibited;
analy_res.pwrgen.deltp = deltp;
analy_res.pwrgen.power = power;

tmp_fldnames = string(fieldnames(analy_res.pwrgen));
analy_res.pwrgen.info.fieldnames = tmp_fldnames(2:end);

if strlength(analy_res.pwrgen.info.satname)
	analy_res.pwrgen.info.tag = "pwrgen_" + analy_res.pwrgen.info.satname + "_";
else
	analy_res.pwrgen.info.tag = "pwrgen_" + "NoName_";
end
analy_res.pwrgen.info.tag = analy_res.pwrgen.info.tag + "fldnum" + string(length(analy_res.pwrgen.info.fieldnames)) + "_";
analy_res.pwrgen.info.tag = analy_res.pwrgen.info.tag + replace(replace(string(analy_res.pwrgen.info.timestamp),":","_")," ","_");
