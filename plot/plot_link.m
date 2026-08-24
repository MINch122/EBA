lm_up_full   = nan(size(time_data_utc));
lm_down_full = nan(size(time_data_utc));

% --- 3. 교신 구간 인덱스를 사용하여 계산된 링크 마진 값을 삽입 ---
% idx_contact를 이용해 정확한 시간 위치에 링크 마진 데이터를 배치합니다.
lm_up_full(idx_contact)   = result.link_margin_up;
lm_down_full(idx_contact) = result.link_margin_down;

% --- 4. 그래프 생성 ---
figure; % 새로운 Figure 창 생성

% Uplink Link Margin 플로팅
% NaN 값은 plot에서 자동으로 생략되어 선이 끊어져 보입니다.
plot(time_data_utc, lm_up_full, '.-', 'LineWidth', 1.5, 'DisplayName', 'Uplink Margin');

hold on; % 현재 그래프 위에 겹쳐서 그리기 활성화

% Downlink Link Margin 플로팅
plot(time_data_utc, lm_down_full, '.-', 'LineWidth', 1.5, 'DisplayName', 'Downlink Margin');

% 링크 마진 요구사항 (예: 2dB)에 기준선 추가
yline(rf.Eb_N0_req, 'r--', 'Threshold', 'LineWidth', 1.5, 'LabelVerticalAlignment', 'bottom');

hold off; % 겹쳐 그리기 비활성화

% --- 5. 그래프 디자인 및 정보 추가 ---
title('전체 시간에 대한 위성 링크 마진');
xlabel('시뮬레이션 시간 (UTC)');
ylabel('링크 마진 (dB)');
grid on;
legend('Location', 'best');

datetick('x', 'HH:MM:SS', 'keeplimits');
xtickangle(15);

fprintf('전체 시간에 대한 링크 마진 플롯 생성이 완료되었습니다.\n');