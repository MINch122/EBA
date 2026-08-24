%%설명
%------------------------------------------------------
%mltan utc 시간 기반 r,v 계산 코드
%ttt_centuries - number of julian centuries (Jdate-2451545.0)/36525 간략화
%T_mil =- number of julian centuries (Jdate-2451545.0)/365250 %정밀 계산에 사용
%L_0 =  the mean longitude of the Sun 태양의 평균 경도
%L0_deg = 280.4664567 + 360007.6982779*T_mil + 0.03032028*(T_mil^2)+ (T_mil^3)/49931 - (T_mil^4)/15299 - (T_mil^5)/1988000;
% a_semimajor_axis - 장반경
%p_semilatus_rectum - 반직현
%alpha_m = alpha_a + EqT
%alpha_m은  right ascension of the mean Sun
%n_mean_motion 초기 평균 운동은 케플러 공식 기반으로 계산. 
% RAAN_dot_SSO_rad_per_usage는 시뮬레이션 간격에 따른 raan 증가값

%공식의 흐름은 다음과 같다.
%태양이므로 beta 값은 0으로 둔다. ecliptic latitude
%MLTAN = (RAAN-alpha_m)/15+12
%RAAN = alpha_m + 15(MTLAN-12)

%1. 입력 UTC 기반 율리우스력 계산
%2. 초기 RAAN 계산을 위해 T_mil 계산
%3. T_mil로 L0 계산
%4. epsilon = obliquity of the ecliptic 은 nutation 함수를 사용해서 계산
%5. alpha_m =arctan 2(cos(epsilon)sin(L), cos(L))
%6. 초기 RAAN 계산 이후 시간 설정에 맞게 RAAN 증가. incl은 동일
%7. RAAN 변화량을 토대로 incl 계산
%8. coe2rv를 사용하여 rv 계산
%------------------------------------------------------


%% Initialization
addpath(genpath(pwd))
% --- 초기 입력 값 ---

%SSO이므로 아래와 같이 설정
raan_dot_sso_deg_per_day = 360/365.2422; % RAAN 변화율 (도/일)

%% Read Time
datetime_initial_utc = datetime([rvt.date_val,rvt.time_val],'InputFormat','uuuu,MM,dd,HH,mm,ss','TimeZone','UTC');
jdate_initial = juliandate(datetime_initial_utc);
propagate_time = rvt.weeks_after*7 + rvt.days_after;
target_date = propagate_time+datetime_initial_utc;

%시간 설정

disp('태양 동기 궤도 생성 정보.');
disp(['MLTAN: ', num2str(rvt.MLTAN)]);
disp(['DATE_INITIAL_UTC: ', datestr(datetime_initial_utc)]);
disp(['PROPAGATE_TIME: ', num2str(propagate_time)]);

%% Get Initial RAAN
disp('--- 초기 RAAN 계산 시작 ---');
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

MLTAN_hours = rvt.MLTAN(1) + rvt.MLTAN(2)/60 + rvt.MLTAN(3)/3600;

RAAN_initial_deg = alpha_m_deg + 15 * (MLTAN_hours - 12);
RAAN_initial_deg = mod(RAAN_initial_deg, 360);

disp(['초기 RAAN (Omega_0): ', num2str(RAAN_initial_deg, '%.5f'), ' 도']);
disp('--- 초기 RAAN 계산 완료 ---');
disp(['궤도 전파를 확인할 날짜 및 시간: ', datestr(target_date)]);
disp('--- 태양동기궤도 필요 궤도 경사각 및 기타 궤도 요소 계산 ---');

%% GET COE
a_semimajor_axis = rvt.R_E_for_J2_calc + rvt.h;
n_mean_motion = sqrt(rvt.mu_earth / a_semimajor_axis^3);
p_semilatus_rectum = a_semimajor_axis * (1 - rvt.e^2);

%incl 계산에서 raan의 변화량 1초 단위이다.
RAAN_dot_SSO_rad_per_sec = raan_dot_sso_deg_per_day * (pi/180) / (24*3600);

cos_i_numerator = 2 * RAAN_dot_SSO_rad_per_sec * (a_semimajor_axis^(3.5)) * (1 - rvt.e^2)^2;
cos_i_denominator = 3 * rvt.J2_earth * rvt.R_E_for_J2_calc^2 * sqrt(rvt.mu_earth);
cos_i = - cos_i_numerator / cos_i_denominator;

i_inclination_deg = NaN;
if cos_i >= -1 && cos_i <= 1
    i_inclination_rad = acos(cos_i);
    i_inclination_deg = i_inclination_rad * (180/pi);
    disp(['궤도 장반경 (a): ', num2str(a_semimajor_axis), ' km']);
    disp(['태양동기궤도 유지를 위한 필요 궤도 경사각 (i): ', num2str(i_inclination_deg, '%.5f'), ' 도']);
else
    disp('오류: cos(i) 값이 유효 범위 [-1, 1]을 벗어났습니다. 궤도 경사각 계산 불가.');
end
disp('--- 궤도 경사각 등 계산 완료 ---');
disp(' ');

RAAN_precession_rate_deg_per_usage = raan_dot_sso_deg_per_day / (24 * rvt.simulation_time_interval); 
%목적에 맞게 RAAN 증가량 쪼개기. 즉 한 타임 스텝 당 raan이 얼마나 증가하는가.
number_of_steps = round(rvt.simulation_duration_secs / rvt.sim_time_inter);
%총 스텝 수는 시간 당 스텝 수 * 시간. round로  반올림
total_iterations = number_of_steps + 1; % 초기 상태 포함

% COE2RV 입력 준비 (변하지 않는 값들)
p_coe = p_semilatus_rectum; %반직현
ecc_coe = rvt.e; %이심률
incl_coe_rad = i_inclination_deg * (pi/180); %경사각을 rad단위로
%이 아래 인자들은 시뮬레이션에서 궤도의 시작점 위치를 결정
argp_coe_rad = 0.0; %근지점 인자 - 근지점이 어디에 존재하는가. 0이면 승교점
arglat_param_coe = 0.0; %위도 인자
truelon_param_coe = 0.0; %true longitude
lonper_param_coe = 0.0; %longitude of periapsis

% 상태 변수 초기화 (루프용)
%% Beginning of Propagation (t0 + weeks_after*7 + days_after)
loop_datetime_utc = target_date;
raan_change_deg = propagate_time * raan_dot_sso_deg_per_day;
time_elapsed_seconds = propagate_time*24*3600;
loop_RAAN_deg = mod(RAAN_initial_deg + raan_change_deg, 360); % 기존 loop_RAAN_deg를 덮어씀

initial_arglat_rad = 0.0; % 초기 위치는 0으로 가정
arglat_change_rad = n_mean_motion * time_elapsed_seconds;
loop_arglat_rad = mod(initial_arglat_rad + arglat_change_rad, 2*pi); % 기존 loop_arglat_rad를 덮어씀




% 궤적 데이터 저장을 위한 임시 변수
time_data_utc = NaT(1, total_iterations, 'TimeZone', 'UTC');
trajectory_x_data = NaN(1, total_iterations);
trajectory_y_data = NaN(1, total_iterations);
trajectory_z_data = NaN(1, total_iterations);

trajectory_vx_data = NaN(1, total_iterations);
trajectory_vy_data = NaN(1, total_iterations);
trajectory_vz_data = NaN(1, total_iterations);

trajectory_RAAN_deg = NaN(1, total_iterations);
trajectory_nu_rad = NaN(1, total_iterations);
if ~isnan(i_inclination_deg)
    for k_idx = 1:total_iterations
        if k_idx > 1 % 초기 스텝 이후 값 업데이트
            loop_datetime_utc = loop_datetime_utc + seconds(rvt.sim_time_inter); 
            loop_RAAN_deg = mod(loop_RAAN_deg + RAAN_precession_rate_deg_per_usage, 360);
            loop_arglat_rad = mod(loop_arglat_rad + n_mean_motion * rvt.sim_time_inter, 2*pi); % 10초 만큼 증가 시간 수정!!!
        end
        
        time_data_utc(k_idx) = loop_datetime_utc; %시간 저장 추가
        omega_coe_rad = loop_RAAN_deg * (pi/180);
        nu_coe_rad = loop_arglat_rad;
        
        trajectory_RAAN_deg(k_idx) = loop_RAAN_deg;
        trajectory_nu_rad(k_idx) = loop_arglat_rad;

        [r_ijk, v_ijk] = coe2rv(p_coe, ecc_coe, incl_coe_rad, omega_coe_rad, argp_coe_rad, nu_coe_rad, ...
                                arglat_param_coe, truelon_param_coe, lonper_param_coe);
        
  
        trajectory_x_data(k_idx) = r_ijk(1);
        trajectory_y_data(k_idx) = r_ijk(2);
        trajectory_z_data(k_idx) = r_ijk(3);
        
        trajectory_vx_data(k_idx) = v_ijk(1);
        trajectory_vy_data(k_idx) = v_ijk(2);
        trajectory_vz_data(k_idx) = v_ijk(3);
    end
    
end
disp('--- RAAN, r, v 업데이트 종료 ---');

disp('---r,v time 저장 시작 ---');
output_filename = 'sat_data.mat';
rvt.time_data_utc = time_data_utc;
rvt.a_coe = a_semimajor_axis;
rvt.p_coe = p_coe;
rvt.ecc_coe = rvt.e;
rvt.incl_coe_rad = incl_coe_rad;
rvt.argp_coe_rad = argp_coe_rad;
rvt.arglat_param_coe = arglat_param_coe;
rvt.truelon_param_coe = truelon_param_coe;
rvt.lonper_param_coe = lonper_param_coe;
rvt.omega_coe_deg =  trajectory_RAAN_deg;
rvt.nu_coe_rad = trajectory_nu_rad;

rvt.position_eci_km = [trajectory_x_data; trajectory_y_data; trajectory_z_data]'; % N x 3 행렬
rvt.velocity_eci_kmps = [trajectory_vx_data; trajectory_vy_data; trajectory_vz_data]'; % N x 3 행렬

save(output_filename,'rvt');
disp('궤도 데이터 저장 완료');

