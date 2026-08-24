
addpath(genpath(pwd))

%% Get Angle b.t.w. Sun & Solar Cells
% 0		rad -> full charging / pointing Sun
% pi/2	rad -> non-charging
% @Eclipse:: all values are "pi/2"
%--Basic Equation for Nadir Pointing--%
% angle_SUN_CELL = acos(dot(pos_SAT_ECI,pos_rel_SAT2SUN_ECI)/norm(pos_SAT_ECI)/norm(pos_rel_SAT2SUN_ECI));
%-------------------------------------%

% Ground Target pointing mode
% p_ANT = [0,0,1];	p_SolarCell = [0,0,-1];		%	it means that pos_rel_GSYS2SAT_ECI == p_SolarCell_ECI

if ~flag_att
	bat.NumArray = 1;

	angle_SUN_CELL = acos(sum(pos_SAT_ECI.*pos_rel_SAT2SUN_ECI,2) ./ sqrt(sum(pos_SAT_ECI.^2,2)) ./ sqrt(sum(pos_rel_SAT2SUN_ECI.^2,2))); % [rad]

	angle_SUN_CELL(flag_sunpointing&flag_dayside_SAT,1) = 0;			% Set to 0 @Sun pointing
	angle_SUN_CELL(flag_contact&flag_dayside_SAT,1) = acos(sum(pos_rel_GSYS2SAT_ECI(flag_contact&flag_dayside_SAT,:).*pos_rel_SAT2SUN_ECI(flag_contact&flag_dayside_SAT,:),2) ./ sqrt(sum(pos_rel_GSYS2SAT_ECI(flag_contact&flag_dayside_SAT,:).^2,2)) ./ sqrt(sum(pos_rel_SAT2SUN_ECI(flag_contact&flag_dayside_SAT,:).^2,2)));
	angle_SUN_CELL(angle_SUN_CELL > pi/2,1) = pi/2;	% Cut values over pi/2
	angle_SUN_CELL(flag_eclipse_SAT,1) = pi/2;		% Set to pi/2 @Eclipse

else

	angle_SUN_CELL = zeros(n,bat.NumArray);

	if (bus_shape_status == 0)
		bat.cellaxis = bat.cellaxis_stw;
	else
		bat.cellaxis = bat.cellaxis_dep;
	end

	for k = 1:n
		R_ECI2Body = quat2dcm(rvt.quaternion(k,:));
		for j = 1:bat.NumArray
			if sum(bat.cellaxis(:,j) ~= 0)
				tmp_cell_vec_eci = R_ECI2Body'*bat.cellaxis(:,j);	% Body -> ECI
				angle_SUN_CELL(k,j) = acos(dot(tmp_cell_vec_eci,pos_rel_SAT2SUN_ECI(k,:)') ./ norm(tmp_cell_vec_eci) ./ norm(pos_rel_SAT2SUN_ECI(k,:)')); % [rad]
			else
				angle_SUN_CELL(k,j) = pi/2;
			end

		end
	end

	for j = 1:bat.NumArray
		% ↓UHF 통신을 위해서 딱히 지상국 지향을 안 하기 때문에 주석 처리 함↓
		% angle_SUN_CELL(flag_contact&flag_dayside_SAT,j) = acos(sum(pos_rel_GSYS2SAT_ECI(flag_contact&flag_dayside_SAT,:).*pos_rel_SAT2SUN_ECI(flag_contact&flag_dayside_SAT,:),2) ./ sqrt(sum(pos_rel_GSYS2SAT_ECI(flag_contact&flag_dayside_SAT,:).^2,2)) ./ sqrt(sum(pos_rel_SAT2SUN_ECI(flag_contact&flag_dayside_SAT,:).^2,2)));

		angle_SUN_CELL(angle_SUN_CELL(:,j) > pi/2,j) = pi/2;   % Cut values over pi/2
		angle_SUN_CELL(flag_eclipse_SAT,j) = pi/2;		% Set to pi/2 @Eclipse

		% ↓Early Orbit에서 자세 지향 안 했을 때를 분석하는 것이기 때문에 주석 처리함↓
		% angle_SUN_CELL(flag_sunpointing,j) = 0;			% Set to 0 @Sun pointing
	end
end

%% Power generation
simspan = (jd_arr - jd_arr(1))*86400;
simspan = round(simspan,2);

% simspan이 행벡터인 경우 (1 x n) 열벡터 (n x 1)로 변환
if size(simspan,1) == 1 && size(simspan,2) == n
	simspan = simspan';
end

t = simspan;

deltp = zeros(n, 1);
power = zeros(n, 1);


if ~flag_att
	for i = 1:n

		Pmp(i, 1) = sum(bat.Npvs.*bat.Npvp)*(bat.Vmp_eol*bat.Imp_eol)*cos(angle_SUN_CELL(i,1));

		Pgen(i, :) = sum(Pmp(i, :));
	end

else
	for i = 1:n
		for j = 1:bat.NumArray
			Pmp(i, j) = (bat.Npvs(j)*bat.Npvp(j))*(bat.Vmp_eol*bat.Imp_eol)*cos(angle_SUN_CELL(i,j));
		end
		Pgen(i, :) = sum(Pmp(i, :));
	end

end

if ~flag_scn && ~flag_att
	Pgen(:) = 0;
end

power(1)=Pgen(1,1);
for i=1:n-1
	deltp(i+1,1) =  Pgen(i+1,1)*(simspan(i+1,1)-simspan(i,1));
	power(i+1,1) = (power(1)+sum(deltp(1:i+1,1)))/3600;
end

% mean(Pgen)

SOC_init = bat.SOC0*0.01;
SOC = bat.SOC_OCV_array(:,1)*100;