%-------------------------------------------------------------------
% rf 관련 입력 값 정의
% P - power
% gs - 지상국
% sat - 위성
% G - 안테나 이득
% L - loss
%--------------------------------------------------------------------

rf = struct();
% --- 파라미터 정의 (여기서 정의) ---

rf.c = 299792458; % [m/s] 광속
% % 지상국
 rf.P_gs = 1000;               % 지상국 송신 전력 [W]
 rf.G_gs = 53.17;               %  지상국 안테나 이득 [dBi]
 rf.pointing_error_gs = 0.2;  % 지상국 포인팅 오차 [deg]
 rf.HPBW_gs = 0.2;           % 지상국 HPBW [deg]
 rf.VSWR_gs = 1.5;           % 지상국 VSWR
 rf.L_gs = -1;               % 지상국 line 손실 [dB]
% 
% % sat
 rf.P_sat = 0.7;               % 위성 송신 전력 [W]
 rf.G_sat = 11;               % 위성 안테나 이득 [dBi]
 rf.pointing_error_sat = 10;  % 위성 포인팅 오차 [deg]
 rf.HPBW_sat = 72;           % 위성 HPBW [deg]
 rf.VSWR_sat = 1.5;
 rf.L_sat = -1;               % 위성 손실 [dB]
 rf.total_noise_gs = 1037.06;
% 
% 
% % Data
 rf.freq = 2200e6;           %  통신 주파수 [Hz]
 rf.lambda = rf.c/rf.freq;       % 파장 [m]
 rf.data_rate = 48000;       % 전송률 [bps]
 rf.Eb_N0_req = 8.4;         % 요구 Eb/N0 [dB]
% 
% % Constants
 rf.k = 1.38e-23;            % 볼츠만 상수 [J/K]
 rf.T_ref = 290;             % 기준 온도 [K]
%parameter
rf.polar_loss_up = -3;
rf.abos_loss_up = -0.1;
rf.rain_loss_up = -0.3;
rf.atom_loss_up = -0.2;
rf.Line_loss_up = -2.5;

rf.total_noise = 340; %K

rf.req_link_margin = 10; % 요구 link margin