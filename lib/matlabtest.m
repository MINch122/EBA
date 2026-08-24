% --- 시나리오 설정 ---
% 시뮬레이션 시작 시간 설정 (TLE Epoch와 동일하게 권장)
startTime = datetime(2025,6,28,12,0,0); % TLE의 Epoch 시간과 일치시키는 것이 중요합니다.

% 시뮬레이션 종료 시간 설정 (6시간 후)
stopTime = startTime + hours(12);

% 샘플 시간 설정 (예: 60초)
sampleTime = 10; % 초 단위

% satelliteScenario 객체 생성
sc = satelliteScenario(startTime, stopTime, sampleTime);

% --- TLE 파일 경로 ---
tleFilePath = 'sso_mltan12.tle'; % <--- 사용자의 TLE 파일 이름/경로

% --- 위성 정의 ---
sat = satellite(sc,tleFilePath,"Name","test");

  % --- 지상국 정의 (연세대학교) ---
    gs_lat = 37.5664;  % 위도 (degrees)
    gs_lon = 126.9387; % 경도 (degrees)
    gs_alt = 0.1;      % 고도 (km)
    min_elevation_angle = 20; % 최소 앙각 (degrees)
    gs = groundStation(sc, ...
    'Latitude', gs_lat, ...
    'Longitude', gs_lon, ...
    'Altitude', gs_alt, ...
    'MinElevationAngle', min_elevation_angle, ...
    'Name', 'YonseiGS'); % 이름은 선택사항
    ac = access(sat,gs);
    intvls = accessIntervals(ac)
    play(sc)