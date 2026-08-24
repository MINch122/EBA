%-------------------------------------------------------------------
% flag_contact(위성과 지상국 안테나 사이의 각이 min_elevation 이상일 때 1)
% 일 때 friss 공식 기반 P_r = P_t * G_t * (labmda/4*pi*d)^2

%--------------------------------------------------------------------



%필요 flag 가져오기 입력
addpath(genpath(pwd))
idx_contact = find(flag_contact);  % Contact 구간 인덱스
sat_pos_contact = pos_SAT_ECI(idx_contact, :);
gs_pos_contact = pos_GSYS_ECI(idx_contact, :);
time_contact = time_data_utc(idx_contact);
num_contact_points = length(idx_contact);
    result.time                 = NaT(num_contact_points, 1, 'TimeZone', 'UTC'); % datetime 형식으로 초기화
    result.range_km             = zeros(num_contact_points, 1);
    result.L_fs_dB              = zeros(num_contact_points, 1);
    result.P_rx_dBm_up          = zeros(num_contact_points, 1);
    result.link_margin_up       = zeros(num_contact_points, 1);
    result.flag_up              = zeros(num_contact_points, 1);
    result.EIRP_down            = zeros(num_contact_points, 1);
    result.P_rx_dBm_down        = zeros(num_contact_points, 1);
    result.Eb_N0_down           = zeros(num_contact_points, 1);
    result.link_margin_down     = zeros(num_contact_points, 1);
    result.flag_down            = zeros(num_contact_points, 1);

%for문으로 반복
for j = 1:num_contact_points
     current_time_utc    = time_contact(j);
     current_sat_pos_eci = sat_pos_contact(j, :); % 1x3 벡터
     current_gs_pos_eci  = gs_pos_contact(j, :);  % 1x3 벡터
% --- 거리 계산 ---
range_km = sqrt(sum((current_sat_pos_eci - current_gs_pos_eci).^2, 2));

% --- 경로 손실 (Free Space Path Loss) ---
L_fs_dB = 20*log10(4*pi*range_km*1e3* rf.freq/rf.c); % [dB]

% --- 수신 전력 계산 (Friis 공식 기반) uplink ---
P_tx_dBm = 10*log10( rf.P_gs*1e3); % [dBm]
mismatch_up = 10*log10(1-((rf.VSWR_gs-1)/(rf.VSWR_gs+1))^2);
pointing_loss_up = -12*(rf.pointing_error_gs/rf.HPBW_gs)^2;

EIRP_up = P_tx_dBm+rf.G_gs+rf.Line_loss_up+mismatch_up+pointing_loss_up;

Total_loss = -L_fs_dB+rf.polar_loss_up+rf.abos_loss_up+rf.rain_loss_up+rf.atom_loss_up;
pointing_loss_up_rx = -12*(rf.pointing_error_sat/rf.HPBW_sat)^2;
mismatch_up_rx = 10*log10(1-((rf.VSWR_sat-1)/(rf.VSWR_sat+1))^2);
P_rx_dBm_up = EIRP_up+Total_loss+pointing_loss_up_rx+mismatch_up_rx+rf.G_sat+rf.L_sat;
%noise

spectral_noise_density_up = 10*log10(rf.k*rf.total_noise)+30;
Eb_N0_up = P_rx_dBm_up-10*log10(rf.data_rate)-spectral_noise_density_up;
link_margin_up = Eb_N0_up-rf.Eb_N0_req;
if(link_margin_up>2)
    flag_up =1;
else 
    flag_up =0;
end

% =========================================================================
% --- 다운링크 계산 (위성 -> 지상국) ---
% =========================================================================
% 다운링크 송신단 (위성)
P_tx_dBm_sat_dl = 10*log10(rf.P_sat*1e3); % 다운링크: 위성 송신 전력 (dBm)
mismatch_tx_sat_dl = 10*log10(1-((rf.VSWR_sat-1)/(rf.VSWR_sat+1))^2); % 위성 송신단 부정합 손실
pointing_loss_tx_sat_dl = -12*(rf.pointing_error_sat/rf.HPBW_sat)^2; % 위성 송신단 포인팅 손실
% 위성 송신단 라인 손실은 L_sat 사용
EIRP_down = P_tx_dBm_sat_dl + rf.G_sat + rf.L_sat + mismatch_tx_sat_dl + pointing_loss_tx_sat_dl;

% 다운링크 경로 총 손실 효과 (업링크와 동일한 Total_loss_up 변수 값 사용)
% Total_loss_up 은 -L_fs_dB 와 대기손실들의 합으로 이미 계산됨 (큰 음수값)
% up과 down loss는 다를 가능성이 높으므로 상황에 맞게 설계해서 사용
 Total_loss_down = Total_loss;
% 다운링크 수신단 (지상국)
pointing_loss_rx_gs_dl = -12*(rf.pointing_error_gs/rf.HPBW_gs)^2; % 지상국 수신단 포인팅 손실
mismatch_rx_gs_dl = 10*log10(1-((rf.VSWR_gs-1)/(rf.VSWR_gs+1))^2); % 지상국 수신단 부정합 손실
% 지상국 수신단 안테나 이득은 G_gs, 라인 손실은 L_gs 사용

P_rx_dBm_down = EIRP_down + Total_loss_down  + rf.G_gs + rf.L_gs + pointing_loss_rx_gs_dl + mismatch_rx_gs_dl;

% 다운링크 잡음 (지상국 수신기)
spectral_noise_density_down = 10*log10(rf.k*rf.total_noise_gs)+30;
Eb_N0_down = P_rx_dBm_down-10*log10(rf.data_rate)-spectral_noise_density_down;
link_margin_down = Eb_N0_down-rf.Eb_N0_req;

if(link_margin_down>rf.req_link_margin)
    flag_down =1;
else 
    flag_down =0;
end

% --- 출력 결과 저장 ---
result.time(j) = current_time_utc;
result.range_km(j) = range_km;
result.L_fs_dB(j) = L_fs_dB;
result.P_rx_dBm_up(j) = P_rx_dBm_up;
result.link_margin_up(j) = link_margin_up;
result.flag_up(j) = flag_up;


% 다운링크 결과
result.EIRP_down(j) = EIRP_down;
result.P_rx_dBm_down(j) = P_rx_dBm_down;
result.Eb_N0_down(j) = Eb_N0_down;
result.link_margin_down(j) = link_margin_down;
result.flag_down(j) = flag_down;

end
try
    T = table(result.time, result.range_km, result.P_rx_dBm_up, result.link_margin_up, result.P_rx_dBm_down, result.link_margin_down, ...
              'VariableNames', {'Time_UTC', 'Range_km', 'P_rx_up_dBm', 'LM_up_dB', 'P_rx_down_dBm', 'LM_down_dB'});

    % 2. table을 CSV 파일로 저장합니다.
    %    datetime 형식은 'yyyy-MM-dd HH:mm:ss'와 같은 표준 형식으로 자동 변환됩니다.
    output_filename = 'link_budget_results.csv';
    writetable(T, output_filename);

    % 3. 사용자에게 저장 완료 메시지를 표시합니다.
    fprintf('링크버짓 결과가 ''%s'' 파일로 성공적으로 저장되었습니다.\n', output_filename);

catch ME
    fprintf('CSV 파일 저장 중 오류가 발생했습니다:\n');
    fprintf('%s\n', ME.message);
end