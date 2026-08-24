
addpath(genpath(pwd))
wgs84 = wgs84Ellipsoid('kilometer');



trajectory_x_data = rvt.position_eci_km(:,1);
trajectory_y_data = rvt.position_eci_km(:,2);
trajectory_z_data = rvt.position_eci_km(:,3);


    gs_x = pos_GSYS_ECI(:,1);
    gs_y = pos_GSYS_ECI(:,2);
    gs_z = pos_GSYS_ECI(:,3);


% --- 3D 플롯 생성 ---
if ~isnan(i_inclination_deg) 
    main_figure_handle = figure;
    ax_main = axes('Parent', main_figure_handle);
    hold(ax_main, 'on');
    
    sphere_resolution = 50;
    [xE, yE, zE] = sphere(sphere_resolution);
    surf(ax_main, xE*R_earth_plot, yE*R_earth_plot, zE*R_earth_plot, ...
         'FaceColor', 'blue', 'EdgeColor', 'none', 'FaceAlpha', 0.5);
         
    xlabel(ax_main, 'X_E_C_I (km)'); ylabel(ax_main, 'Y_E_C_I (km)'); zlabel(ax_main, 'Z_E_C_I (km)');
    grid(ax_main, 'on'); axis(ax_main, 'equal'); view(ax_main, 30, 30); rotate3d(ax_main, 'on');
    
    max_plot_radius = max(norm(position_eci_km(1,:))*1.2, a_semimajor_axis * 1.5); 
    xlim(ax_main, [-max_plot_radius, max_plot_radius]);
    ylim(ax_main, [-max_plot_radius, max_plot_radius]);
    zlim(ax_main, [-max_plot_radius, max_plot_radius]);
    
    satellite_marker_handle = plot3(ax_main, NaN, NaN, NaN, 'ro', 'MarkerFaceColor', 'r', 'MarkerSize', 8, 'DisplayName', 'Satellite');
    trajectory_line_handle = plot3(ax_main, NaN, NaN, NaN, 'm-', 'DisplayName', 'Trajectory');
    gs_marker_handle = plot3(ax_main, NaN, NaN, NaN, 'gs', 'MarkerFaceColor', 'g', 'MarkerSize', 10, 'DisplayName', 'Ground Station'); 
    sun_edge_indicator_handle = plot3(ax_main, NaN, NaN, NaN, 'o', ...
                                     'MarkerFaceColor', 'yellow', ...
                                     'MarkerEdgeColor', 'black', ...
                                     'MarkerSize', 12, ...
                                     'DisplayName', 'Sun Direction');
    contact_line_handle = plot3(ax_main, NaN, NaN, NaN, 'c-', 'LineWidth', 1.5, 'DisplayName', 'Contact Link'); 

    legend(ax_main, 'show', 'Location', 'northeastoutside'); 
    hold(ax_main, 'off');
    
else
    disp('궤도 경사각(i_inclination_deg)이 유효하지 않아 시각화를 시작할 수 없습니다.');
    return; 
end

% --- 애니메이션 속도 정의 ---
pause_normal_duration = 0; % 평상시 속도 (빠르게, 0에 가까울수록 빠름)
pause_contact_duration = 0.05; % Contact 시 속도 (느리게, 예: 0.05초 ~ 0.1초)

% 애니메이션 루프
num_frames = size(trajectory_x_data,1);
for k_idx = 1:num_frames
    current_sim_time = time_data_utc(min(k_idx, end)); 
    if isdatetime(current_sim_time)
        time_str_utc = datestr(current_sim_time, 'yyyy-mm-dd HH:MM:SS UTC');
    elseif ischar(current_sim_time) || isstring(current_sim_time)
        time_str_utc = char(current_sim_time); 
    else
        time_str_utc = 'N/A'; 
    end
    dynamic_title = sprintf('위성 3D 궤도 (ECI) - %s', time_str_utc);
    title(ax_main, dynamic_title);
    
    set(satellite_marker_handle, 'XData', trajectory_x_data(k_idx), 'YData', trajectory_y_data(k_idx), 'ZData', trajectory_z_data(k_idx));
    set(trajectory_line_handle, 'XData', trajectory_x_data(1:k_idx), ...
                                'YData', trajectory_y_data(1:k_idx), ...
                                'ZData', trajectory_z_data(1:k_idx));
    
    gs_data_idx = min(k_idx, size(gs_x,1)); 
    if ~isempty(gs_x) && ~isempty(gs_y) && ~isempty(gs_z) 
       set(gs_marker_handle, 'XData', gs_x(gs_data_idx), 'YData', gs_y(gs_data_idx), 'ZData', gs_z(gs_data_idx));
    end
    
    sun_idx = min(k_idx, size(pos_SUN_ECI,1));
    current_sun_eci_vec = pos_SUN_ECI(sun_idx,:);
    norm_sun_vec = norm(current_sun_eci_vec);
    sun_dir_global_normalized = [NaN NaN NaN];
    if norm_sun_vec > 1e-9
        sun_dir_global_normalized = current_sun_eci_vec / norm_sun_vec;
    end
    
    if any(isnan(sun_dir_global_normalized)) || any(isinf(sun_dir_global_normalized))
        set(sun_edge_indicator_handle, 'Visible', 'off');
    else
        dx = sun_dir_global_normalized(1);
        dy = sun_dir_global_normalized(2);
        dz = sun_dir_global_normalized(3);
        max_abs_comp = max([abs(dx), abs(dy), abs(dz)]);
        
        if max_abs_comp < 1e-9
            set(sun_edge_indicator_handle, 'Visible', 'off');
        else
            t_edge = max_plot_radius / max_abs_comp;
            sun_indicator_pos_on_edge = t_edge * sun_dir_global_normalized;
            set(sun_edge_indicator_handle, ...
                'XData', sun_indicator_pos_on_edge(1), ...
                'YData', sun_indicator_pos_on_edge(2), ...
                'ZData', sun_indicator_pos_on_edge(3), ...
                'Visible', 'on');
        end
    end
    
    % --- GS-SAT 연결선 업데이트 및 현재 pause 시간 결정 ---
    current_pause_val = pause_normal_duration; % 기본은 평상시 속도
    current_contact_flag_idx = min(k_idx, length(flag_contact)); 
    if flag_contact(current_contact_flag_idx) == 1 
        if ~isnan(gs_x(gs_data_idx)) && ~isnan(trajectory_x_data(k_idx)) 
            set(contact_line_handle, ...
                'XData', [trajectory_x_data(k_idx); gs_x(gs_data_idx)], ...
                'YData', [trajectory_y_data(k_idx); gs_y(gs_data_idx)], ...
                'ZData', [trajectory_z_data(k_idx); gs_z(gs_data_idx)], ...
                'Visible', 'on');
            current_pause_val = pause_contact_duration; % Contact 시 느린 속도로 변경
        else
            set(contact_line_handle, 'Visible', 'off'); 
        end
    else 
        set(contact_line_handle, 'Visible', 'off');
    end
    % --- GS-SAT 연결선 업데이트 및 현재 pause 시간 결정 끝 ---
        
    drawnow; % limitrate 없이 사용, pause로 속도 제어
    pause(current_pause_val); % 동적으로 결정된 pause 시간 적용
end