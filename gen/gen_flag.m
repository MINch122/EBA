%% 설명
%------------------------------------------------------
% 위성 궤도 및 지상국 접촉/일식 판별, 상태 데이터 구성 스크립트
%입력 - rvt 구조체에서 지상국 위치, 위성의 r,v 그리고 min_elevation과 UTC time data
%출력 : flag - eclipse, contact을 통해 flag_sunpointing flag_nadirpointing 생산
%1. 시간 데이터 변환
%2. 일식(Eclipse) 판별 Vallado의 light 함수 사용
% 3. 지상국 접촉 여부 판별
% 4. 상태 배열 구성
% 5. 데이터 파싱 및 벡터 계산
% 6. 플래그 생성
%------------------------------------------------------

wgs84 = wgs84Ellipsoid('kilometer');
[x,y,z] = geodetic2ecef(wgs84,rvt.gs_lat,rvt.gs_lon,rvt.gs_alt); %x,y,z in ecef coordinates
%정보 가져오기
jd_arr = juliandate(rvt.time_data_utc); %utc time을 jd_arr로 변환

%flag_arr(:,1)에 eclipse 여부 저장
n = size(rvt.position_eci_km,1);
flag_arr = zeros(n,2); % (2열: [Eclipse 여부, Contact 여부]) ← 여기선 Eclipse만 설정

%% flag eclipse 생성
for i = 1:n
    r = rvt.position_eci_km(i,:);   % ECI 좌표 (1x3)
    jd = jd_arr(i);             % Julian Date
    
    lit = light(r, jd, 'e');    % 'e' = 타원체 지구 모델
    
    if strcmp(lit, 'yes')
        flag_arr(i,1) = 0;  % 햇빛 받음 (Dayside)
    else
        flag_arr(i,1) = 1;  % 그림자 (Eclipse)
    end
end

%% flag_contact 생성 state_arr 채우기
% 입력 데이터
state_arr = zeros(n, 18);
gs_ecef = [x,y,z]; %지상국 ecef
%flag contact
for i = 1:n
    r_eci = rvt.position_eci_km(i,:);
    v_eci = rvt.velocity_eci_kmps(i,:);
    utc = rvt.time_data_utc(i);

    [r_ecef, v_ecef] = eci2ecef(utc, r_eci, v_eci);
    state_arr(i, 7:12) = [r_ecef(:)', v_ecef(:)'];
    X = r_ecef(1);
    Y = r_ecef(2);
    Z = r_ecef(3);
     [az, elev, slantRange] = ecef2aer(X, Y, Z, rvt.gs_lat, rvt.gs_lon, rvt.gs_alt, wgs84);
     if elev >= rvt.min_elevation
        flag_arr(i, 2) = 1; 
    else
        flag_arr(i, 2) = 0;
    end
end



for i = 1:n
    % 입력 데이터
    r_eci = rvt.position_eci_km(i,:);
    v_eci = rvt.velocity_eci_kmps(i,:);
    utcDT = rvt.time_data_utc(i);  % datetime 형식
    
    % 1. ECI
    state_arr(i, 1:6) = [r_eci, v_eci];
    
   
    % 3. 고정된 지상국 ECEF
    state_arr(i, 13:15) = gs_ecef;
    
    % 4. 태양 위치 (ECI 좌표, km)
    sun_eci = planetEphemeris(jd_arr(i), 'Earth', 'Sun', '421');  % km
    state_arr(i, 16:18) = sun_eci;
end

% 'time_data_utc','position_eci_km','velocity_eci_km_s'가 저장되어 있음. 
% flag_mode = NaN;
flag_earlyorb = 0;
flag_standby = 1;
flag_contday = 2;
flag_contecl = 3;

% flag_scn = flag_earlyorb;
flag_scn = flag_standby;
% flag_scn = flag_contday;
% flag_scn = flag_contecl;

%% Parsing GMAT data
RV_ECI_X = state_arr(:,1);
RV_ECI_Y = state_arr(:,2);
RV_ECI_Z = state_arr(:,3);
RV_ECEF_X = state_arr(:,7);
RV_ECEF_Y = state_arr(:,8);
RV_ECEF_Z = state_arr(:,9);
GSYS_ECEF_X = state_arr(:,13);
GSYS_ECEF_Y = state_arr(:,14);
GSYS_ECEF_Z = state_arr(:,15);
SUN_ECI_X = state_arr(:,16);
SUN_ECI_Y = state_arr(:,17);
SUN_ECI_Z = state_arr(:,18);



pos_SAT_ECI = [RV_ECI_X,	RV_ECI_Y,	RV_ECI_Z];
pos_SUN_ECI = [SUN_ECI_X,	SUN_ECI_Y, SUN_ECI_Z];
pos_SAT_ECEF = [RV_ECEF_X,	RV_ECEF_Y,	RV_ECEF_Z];
pos_GSYS_ECEF = [GSYS_ECEF_X,	GSYS_ECEF_Y, GSYS_ECEF_Z];

%% Vector in ECI
pos_rel_SAT2SUN_ECI = pos_SUN_ECI - pos_SAT_ECI;

pos_GSYS_ECI = zeros(n,3);
for i = 1:n
    
    pos_GSYS_ECI(i,:) = ecef2eci(rvt.time_data_utc(i), pos_GSYS_ECEF(i,:));
end

pos_rel_GSYS2SAT_ECI = pos_SAT_ECI - pos_GSYS_ECI;


%% Get Eclipse
flag_eclipse_SAT = logical(flag_arr(:,1));
flag_dayside_SAT = ~flag_eclipse_SAT;
%% Divide Mission Period 및 flag 생성
if flag_scn
% Find contact pass
flag_contact = logical(flag_arr(:,2));

% Sun pointing mode
% flag_sunpointing = ~flag_contact & flag_dayside_SAT;
flag_sunpointing = ~flag_contact;

% Nadir pointing mode
flag_nadirpointing = ~flag_contact & ~flag_sunpointing;
else
flag_contact = false(n,1);
flag_sunpointing = false(n,1);
flag_nadirpointing = false(n,1);
end

%% Satellite Deployment Status
if flag_att
	bus_shape_status = predata.bus_shape_status;
else
	bus_shape_status = ~(~flag_scn);
end