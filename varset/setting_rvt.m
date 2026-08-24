%rvt.sim_time_inter는 초 단위
%rvt.simulation_time_interval는 1시간 안에 몇 개의 time step이 들어가는지 계산
rvt = struct();

% 궤도 정보
if ~flag_att
rvt.R = 6378; % 지구 반지름 (km)
rvt.h = 500;  % 위성 고도 (km)
rvt.e = 0.0001; % 이심률

% % 물리 상수
rvt.mu_earth = 398600.4418;       % 지구 중력상수 (km^3/s^2)
rvt.J2_earth = 0.0010826267;      % 지구 J2 계수
rvt.R_E_for_J2_calc = rvt.R;      % J2 계산 시 사용할 지구 반지름 


% 시간(Tepoch)(UTC)
rvt.date_val = [2026,06,26]; %수정되는 값
rvt.time_val = [16,09,28]; %수정되는 값
end

% MLTAN
rvt.MLTAN = [22,30,00]; % MLTAN 값 [시, 분, 초] 수정되는 값

% 궤도 전파 시점 조정
rvt.weeks_after = 0; 
rvt.days_after = 0; 

% 시뮬레이션 시간 설정
if ~flag_att
rvt.simulation_duration_hours = 24; %수정되는 값
rvt.simulation_duration_secs = rvt.simulation_duration_hours*3600; %총 시뮬레이션 초는 몇 초인가? 수정x
rvt.sim_time_inter = simulation_time_interval; % 초 단위 수정되는 값
rvt.simulation_time_interval = 3600/rvt.sim_time_inter; %1 시간 내에 몇 번의 궤도 정보가 생성되는가? 수정 x
end

% 지상국 정보 37.5664,126.9,0.1은 연세대학교 기준
rvt.gs_lat = 37.5664; % 위도 (deg)
rvt.gs_lon = 126.9;  % 경도 (deg)
rvt.gs_alt = 0.1;    % 고도 (km)
rvt.min_elevation = 20; % 최소 앙각 (deg)

% 지상국 정보: CONTEC 제주도 지상국 기준
rvt.gs_lat = 33.3875; % 위도 (deg)
rvt.gs_lon = 126.316944;  % 경도 (deg)
rvt.gs_alt = 0.05;    % 고도 (km)
rvt.min_elevation = 10; % 최소 앙각 (deg)
