if flag_data_scn_update
	%% Choose Scenario
	ind_standby = find(~flag.flag_contact);                         % 통신 불가 시간 전체
	ind_contday = find(flag.flag_contact & ~flag.flag_eclipse);      % 통신+햇빛
	ind_contecl = find(flag.flag_contact & flag.flag_eclipse);       % 통신+그림자

	if flag.flag_scn == flag.flag_standby
		ind_ch = ind_standby;      % ind_standby(1) = start / ind_standby(3683) = eclipse
	elseif flag.flag_scn == flag.flag_contday
		ind_ch = ind_contday;
	elseif flag.flag_scn == flag.flag_contecl
		ind_ch = ind_contecl;
	else
		ind_ch = rvt.generated.ispan;
	end


	t_ch = rvt.generated.tspan_sec(ind_ch);
	% Pgen_ch = analy_res.pwrgen.Pgen(ind_ch);

	flag_eclipse_ch = flag.flag_eclipse(ind_ch);
	flag_contact_ch = flag.flag_contact(ind_ch);
	flag_sunpointing_ch = flag.flag_sunpointing(ind_ch);
	detumb_rate_threshold = 0.5*pi/180;
	if isfield(rvt.generated, 'angularrate_radps')
		angrate_norm_ch = vecnorm(rvt.generated.angularrate_radps(ind_ch,:), 2, 2);
	else
		angrate_norm_ch = zeros(length(ind_ch), 1);
	end
	% ------------------------------------------------------------------- %
	% ------- END: PREDEFINED POWER CONSUMPTION MODES FOR COMPONENTS ---- %
	% ------------------------------------------------------------------- %
	SCENARIO_ARRAY_STR = ["SC00EO";	"SC01SB";	"SC02SD";	"SC03SE";	"SC24HR"];
	SCENARIO_ARRAY_NUM = [0;		1;			2;			3;			99		];

	INFO_FIELD = struct(   "len"               , [], ...
		"time_in_sec"         , [], ...
		"flag_eclipse"         , [], ...
		"flag_contact"         , [], ...
		"flag_sunpointing"      , [], ...
		"voltage_kind"         , [], ...
		"eload_total"         , []);
	CHANNEL_FIELD = struct();
	for k = 1:length(pwr.info.fieldnames)
		CHANNEL_FIELD.(pwr.info.fieldnames{k}) = [];
	end

	% SCENARIO LIST
	% 00: EARLY ORBIT		EO		Detumbling & Deploying deployable elements
	% 01: STAND-BY			SB		Sun Pointing & Minimum cross-sectional area (Velocity or Nadir Pointing)
	% 02: STRX AT DAYSIDE	SD		S-band Communication at Dayside
	% 03: STRX AT ECLIPSE	SE		S-band Communication at Eclipse

	scn.info.satname			= SatName;
	scn.info.timestamp			= tmp_tnow;
	scn.info.selectedScn_num	= flag.flag_scn;
	scn.info.selectedScn_str	= SCENARIO_ARRAY_STR(SCENARIO_ARRAY_NUM == flag.flag_scn);

	for k = 1:length(SCENARIO_ARRAY_NUM)
		% Initialize scenario-specific fields
		scn.(SCENARIO_ARRAY_STR(k)).info = INFO_FIELD;
		scn.(SCENARIO_ARRAY_STR(k)).eload = CHANNEL_FIELD;
	end


	switch flag.flag_scn
		%% Early Orbit
		case flag.flag_earlyorb
			len_sc = length(t_ch);
			flag_mtq_active = true(len_sc,1);
			ind_detumble_done = find(angrate_norm_ch < detumb_rate_threshold, 1, 'first');
			if ~isempty(ind_detumble_done)
				flag_mtq_active(ind_detumble_done:end) = false;
			end

			scn.SC00EO.info.len					= len_sc;
			scn.SC00EO.info.time_in_sec			= t_ch;
			scn.SC00EO.info.flag_eclipse		= flag_eclipse_ch;
			scn.SC00EO.info.flag_contact		= flag_contact_ch;
			scn.SC00EO.info.flag_sunpointing	= flag_sunpointing_ch;
			scn.SC00EO.info.mode_payload		= zeros(len_sc,1); % Original: mode_payload is all zeros for EO
			scn.SC00EO.info.flag_mtq_active = flag_mtq_active;

			scn.SC00EO.eload.OBC               = ones(len_sc,1) * pwr.OBC.ON;
            scn.SC00EO.eload.YSOBC             = ones(len_sc,1) * pwr.YSOBC.ON;
            
			scn.SC00EO.eload.SANT_TMTC               = zeros(len_sc,1);
			scn.SC00EO.eload.STRX_TMTC               = zeros(len_sc,1);
			scn.SC00EO.eload.SANT_DATA               = zeros(len_sc,1);
			scn.SC00EO.eload.STRX_DATA               = zeros(len_sc,1);

			scn.SC00EO.eload.UANT_MCU       = ones(len_sc,1) * pwr.UANT_MCU.ON;
            scn.SC00EO.eload.UANT_BURN      = zeros(len_sc,1);
            scn.SC00EO.eload.UANT_BURN(1:20)= pwr.UANT_BURN.DEPLOY;

			scn.SC00EO.eload.UTX            = ones(len_sc,1) * pwr.UTX.ON;
			scn.SC00EO.eload.UTX(mod(scn.SC00EO.info.time_in_sec,30) == 0,1) = pwr.UTX.TX;

			scn.SC00EO.eload.PCDU               = ones(len_sc,1) * pwr.PCDU.ON;

			scn.SC00EO.eload.Cubecomputer         = ones(len_sc,1) * pwr.Cubecomputer.ON;
			% scn.SC00EO.eload.Cubesense_Sun      = zeros(len_sc,1) * pwr.Cubesense_Sun.BASE;
			% scn.SC00EO.eload.Cubesense_Earth      = zeros(len_sc,1) * pwr.Cubesense_Earth.ON;
			% scn.SC00EO.eload.CubeMag_Deployable   = ones(len_sc,1) * pwr.CubeMag_Deployable.ON;
			% scn.SC00EO.eload.CubeWheel_3V3      = zeros(len_sc,1) * pwr.CubeWheel_3V3.BASE;
			% scn.SC00EO.eload.CubeWheel_VBAT      = zeros(len_sc,1) * pwr.CubeWheel_12V.BASE;
			scn.SC00EO.eload.CubeTorquers         = double(flag_mtq_active) * pwr.CubeTorquers.ON;

			scn.SC00EO.eload.GRX            = zeros(len_sc,1) * pwr.GRX.ON;

			% scn.SC00EO.eload.PAY               = ones(len_sc,1) * pwr.PAY.Max; % Original: ones(len_sc,1)*8;

			% scn.SC00EO.eload.CAM               = zeros(len_sc,1) * pwr.CAM.ON; % Original: zeros(len_sc,1);

			scn.SC00EO = UpdateTotalLoad(scn.SC00EO);

			%-----------------------------------------------------------------------------------------------------------------------------
			%% Stand-By
		case flag.flag_standby
			len_sc = length(t_ch);
			scn.SC01SB.info.len					= len_sc;
			scn.SC01SB.info.time_in_sec			= t_ch;
			scn.SC01SB.info.flag_eclipse		= flag_eclipse_ch;
			scn.SC01SB.info.flag_contact		= flag_contact_ch;
			scn.SC01SB.info.flag_sunpointing	= flag_sunpointing_ch;
			scn.SC01SB.info.mode_payload		= zeros(len_sc,1); % Original: mode_payload is all zeros for EO

			scn.SC01SB.eload.OBC               = ones(len_sc,1) * pwr.OBC.ON;
            scn.SC01SB.eload.YSOBC             = ones(len_sc,1) * pwr.YSOBC.ON;

			scn.SC01SB.eload.SANT_TMTC               = ones(len_sc,1) * pwr.SANT_TMTC.ON;
			scn.SC01SB.eload.STRX_TMTC               = ones(len_sc,1) * pwr.STRX_TMTC.ON;
			scn.SC01SB.eload.STRX_TMTC(scn.SC01SB.info.flag_contact,1) = pwr.STRX_TMTC.TX;
			scn.SC01SB.eload.STRX_TMTC(mod(scn.SC01SB.info.time_in_sec,10) == 0,1) = pwr.STRX_TMTC.TX;

			scn.SC01SB.eload.SANT_DATA               = ones(len_sc,1) * pwr.SANT_DATA.ON;
			scn.SC01SB.eload.SANT_DATA(scn.SC01SB.info.flag_contact,1) = pwr.SANT_DATA.TX;
			scn.SC01SB.eload.STRX_DATA               = ones(len_sc,1) * pwr.STRX_DATA.ON;
			scn.SC01SB.eload.STRX_DATA(scn.SC01SB.info.flag_contact,1) = pwr.STRX_DATA.TX;

			scn.SC01SB.eload.UANT_MCU       = ones(len_sc,1) * pwr.UANT_MCU.ON;
            scn.SC01SB.eload.UANT_BURN      = zeros(len_sc,1);
			scn.SC01SB.eload.UTX            = ones(len_sc,1) * pwr.UTX.ON;
			scn.SC01SB.eload.UTX(mod(scn.SC01SB.info.time_in_sec,10) == 0,1) = pwr.UTX.TX;

			scn.SC01SB.eload.PCDU               = ones(len_sc,1) * pwr.PCDU.ON;

			scn.SC01SB.eload.Cubecomputer         = ones(len_sc,1) * pwr.Cubecomputer.ON;
			scn.SC01SB.eload.Cubesense_Sun      = ones(len_sc,1) * pwr.Cubesense_Sun.BASE;
			scn.SC01SB.eload.Cubesense_Sun(scn.SC01SB.info.flag_sunpointing,1) = pwr.Cubesense_Sun.SUN_POINTING;
			scn.SC01SB.eload.Cubesense_Earth      = ones(len_sc,1) * pwr.Cubesense_Earth.ON;
			scn.SC01SB.eload.CubeMag_Deployable   = ones(len_sc,1) * pwr.CubeMag_Deployable.ON;
			scn.SC01SB.eload.CubeWheel_3V3      = ones(len_sc,1) * pwr.CubeWheel_3V3.BASE;
			scn.SC01SB.eload.CubeWheel_3V3(scn.SC01SB.info.flag_contact,1) = pwr.CubeWheel_3V3.CONTACT;
			scn.SC01SB.eload.CubeWheel_VBAT      = ones(len_sc,1) * pwr.CubeWheel_VBAT.BASE;
			scn.SC01SB.eload.CubeWheel_VBAT(scn.SC01SB.info.flag_contact,1) = pwr.CubeWheel_VBAT.CONTACT * 0.1;
			scn.SC01SB.eload.CubeTorquers         = ones(len_sc,1) * pwr.CubeTorquers.ON * 0.0;

			scn.SC01SB.eload.GRX            = ones(len_sc,1) * pwr.GRX.ON;
			% scn.SC01SB.eload.GRX(scn.SC01SB.info.time_in_sec < 300,1) = pwr.GRX.ON;

			scn.SC01SB.eload.PAY               = ones(len_sc,1) * pwr.PAY.Max; % Original: ones(len_sc,1)*8;

			scn.SC01SB.eload.CAM               = zeros(len_sc,1) * pwr.CAM.ON; % Original: zeros(len_sc,1);
			% Original commented out: scn.SC01SB.eload.CAM(scn.SC01SB.info.mode_payload == 1,1) = 2;
			scn.SC01SB = UpdateTotalLoad(scn.SC01SB);

			%-----------------------------------------------------------------------------------------------------------------------------
			%% S-band TRX at Dayside
		case flag.flag_contday
			len_sc = length(t_ch);
			scn.SC02SD.info.len					= len_sc;
			scn.SC02SD.info.time_in_sec			= t_ch;
			scn.SC02SD.info.flag_eclipse		= flag_eclipse_ch;
			scn.SC02SD.info.flag_contact		= flag_contact_ch;
			scn.SC02SD.info.flag_sunpointing	= flag_sunpointing_ch;
			scn.SC02SD.info.mode_payload		= zeros(len_sc,1); % Original: mode_payload is all zeros for EO

			scn.SC02SD.eload.OBC               = ones(len_sc,1) * pwr.OBC.ON;
            scn.SC02SD.eload.YSOBC             = ones(len_sc,1) * pwr.YSOBC.ON;

			scn.SC02SD.eload.SANT_TMTC               = ones(len_sc,1) * pwr.SANT_TMTC.ON;
			scn.SC02SD.eload.STRX_TMTC               = ones(len_sc,1) * pwr.STRX_TMTC.ON;
			scn.SC02SD.eload.STRX_TMTC(scn.SC02SD.info.flag_contact,1) = pwr.STRX_TMTC.TX;
			scn.SC02SD.eload.STRX_TMTC(mod(scn.SC02SD.info.time_in_sec,10) == 0,1) = pwr.STRX_TMTC.TX;

			scn.SC02SD.eload.SANT_DATA               = ones(len_sc,1) * pwr.SANT_DATA.ON;
			scn.SC02SD.eload.SANT_DATA(scn.SC02SD.info.flag_contact,1) = pwr.SANT_DATA.TX;
			scn.SC02SD.eload.STRX_DATA               = ones(len_sc,1) * pwr.STRX_DATA.ON;
			scn.SC02SD.eload.STRX_DATA(scn.SC02SD.info.flag_contact,1) = pwr.STRX_DATA.TX;

			scn.SC02SD.eload.UANT_MCU       = ones(len_sc,1) * pwr.UANT_MCU.ON;
            scn.SC02SD.eload.UANT_BURN      = zeros(len_sc,1);
			scn.SC02SD.eload.UTX            = ones(len_sc,1) * pwr.UTX.ON;
			scn.SC02SD.eload.UTX(mod(scn.SC02SD.info.time_in_sec,10) == 0,1) = pwr.UTX.TX;

			scn.SC02SD.eload.PCDU               = ones(len_sc,1) * pwr.PCDU.ON;

			scn.SC02SD.eload.Cubecomputer         = ones(len_sc,1) * pwr.Cubecomputer.ON;
			scn.SC02SD.eload.Cubesense_Sun      = ones(len_sc,1) * pwr.Cubesense_Sun.BASE;
			scn.SC02SD.eload.Cubesense_Sun(scn.SC02SD.info.flag_sunpointing,1) = pwr.Cubesense_Sun.SUN_POINTING;
			scn.SC02SD.eload.Cubesense_Earth      = ones(len_sc,1) * pwr.Cubesense_Earth.ON;
			scn.SC02SD.eload.CubeMag_Deployable   = ones(len_sc,1) * pwr.CubeMag_Deployable.ON;
			scn.SC02SD.eload.CubeWheel_3V3      = ones(len_sc,1) * pwr.CubeWheel_3V3.BASE;
			scn.SC02SD.eload.CubeWheel_3V3(scn.SC02SD.info.flag_contact,1) = pwr.CubeWheel_3V3.CONTACT;
			scn.SC02SD.eload.CubeWheel_VBAT      = ones(len_sc,1) * pwr.CubeWheel_VBAT.BASE;
			scn.SC02SD.eload.CubeWheel_VBAT(scn.SC02SD.info.flag_contact,1) = pwr.CubeWheel_VBAT.CONTACT * 0.1;
			scn.SC02SD.eload.CubeTorquers         = ones(len_sc,1) * pwr.CubeTorquers.ON * 0.0;

			scn.SC02SD.eload.GRX            = ones(len_sc,1) * pwr.GRX.ON;
			% scn.SC02SD.eload.GRX(scn.SC02SD.info.time_in_sec < 300,1) = pwr.GRX.ON;

			scn.SC02SD.eload.PAY               = ones(len_sc,1) * pwr.PAY.Max; % Original: ones(len_sc,1)*8;

			scn.SC02SD.eload.CAM               = zeros(len_sc,1) * pwr.CAM.ON; % Original: zeros(len_sc,1);
			% Original commented out: scn.SC02SD.eload.CAM(scn.SC02SD.info.mode_payload == 1,1) = 2;
			scn.SC02SD = UpdateTotalLoad(scn.SC02SD);


			%-----------------------------------------------------------------------------------------------------------------------------
			%% S-band TRX at Eclipise (Note: Power values are identical to Dayside Contact in original)
		case flag.flag_contecl
			len_sc = length(t_ch);
			scn.SC03SE.info.len					= len_sc;
			scn.SC03SE.info.time_in_sec			= t_ch;
			scn.SC03SE.info.flag_eclipse		= flag_eclipse_ch;
			scn.SC03SE.info.flag_contact		= flag_contact_ch;
			scn.SC03SE.info.flag_sunpointing	= flag_sunpointing_ch;
			scn.SC03SE.info.mode_payload		= zeros(len_sc,1); % Original: mode_payload is all zeros for EO

			scn.SC03SE.eload.OBC               = ones(len_sc,1) * pwr.OBC.ON;
            scn.SC03SE.eload.YSOBC             = ones(len_sc,1) * pwr.YSOBC.ON;

			scn.SC03SE.eload.SANT_TMTC               = ones(len_sc,1) * pwr.SANT_TMTC.ON;
			scn.SC03SE.eload.STRX_TMTC               = ones(len_sc,1) * pwr.STRX_TMTC.ON;
			scn.SC03SE.eload.STRX_TMTC(scn.SC03SE.info.flag_contact,1) = pwr.STRX_TMTC.TX;
			% scn.SC03SE.eload.STRX_TMTC(mod(scn.SC03SE.info.time_in_sec,10) == 0,1) = pwr.STRX_TMTC.TX;

			scn.SC03SE.eload.SANT_DATA               = ones(len_sc,1) * pwr.SANT_DATA.ON;
			scn.SC03SE.eload.SANT_DATA(scn.SC03SE.info.flag_contact,1) = pwr.SANT_DATA.TX;
			scn.SC03SE.eload.STRX_DATA               = ones(len_sc,1) * pwr.STRX_DATA.ON;
			scn.SC03SE.eload.STRX_DATA(scn.SC03SE.info.flag_contact,1) = pwr.STRX_DATA.TX;

			scn.SC03SE.eload.UANT_MCU       = ones(len_sc,1) * pwr.UANT_MCU.ON;
            scn.SC03SE.eload.UANT_BURN      = zeros(len_sc,1);
			scn.SC03SE.eload.UTX            = ones(len_sc,1) * pwr.UTX.ON;
			scn.SC03SE.eload.UTX(mod(scn.SC03SE.info.time_in_sec,10) == 0,1) = pwr.UTX.TX;

			scn.SC03SE.eload.PCDU               = ones(len_sc,1) * pwr.PCDU.ON;

			scn.SC03SE.eload.Cubecomputer         = ones(len_sc,1) * pwr.Cubecomputer.ON;
			scn.SC03SE.eload.Cubesense_Sun      = ones(len_sc,1) * pwr.Cubesense_Sun.BASE;
			scn.SC03SE.eload.Cubesense_Sun(scn.SC03SE.info.flag_sunpointing,1) = pwr.Cubesense_Sun.SUN_POINTING;
			scn.SC03SE.eload.Cubesense_Earth      = ones(len_sc,1) * pwr.Cubesense_Earth.ON;
			scn.SC03SE.eload.CubeMag_Deployable   = ones(len_sc,1) * pwr.CubeMag_Deployable.ON;
			scn.SC03SE.eload.CubeWheel_3V3      = ones(len_sc,1) * pwr.CubeWheel_3V3.BASE;
			scn.SC03SE.eload.CubeWheel_3V3(scn.SC03SE.info.flag_contact,1) = pwr.CubeWheel_3V3.CONTACT;
			scn.SC03SE.eload.CubeWheel_VBAT      = ones(len_sc,1) * pwr.CubeWheel_VBAT.BASE;
			scn.SC03SE.eload.CubeWheel_VBAT(scn.SC03SE.info.flag_contact,1) = pwr.CubeWheel_VBAT.CONTACT * 0.1;
			scn.SC03SE.eload.CubeTorquers         = ones(len_sc,1) * pwr.CubeTorquers.ON * 0.0;

			scn.SC03SE.eload.GRX            = ones(len_sc,1) * pwr.GRX.ON;
			% scn.SC03SE.eload.GRX(scn.SC03SE.info.time_in_sec < 300,1) = pwr.GRX.ON;

			scn.SC03SE.eload.PAY               = ones(len_sc,1) * pwr.PAY.Max; % Original: ones(len_sc,1)*8;

			scn.SC03SE.eload.CAM               = zeros(len_sc,1) * pwr.CAM.ON; % Original: zeros(len_sc,1);
			% Original commented out: scn.SC03SE.eload.CAM(scn.SC03SE.info.mode_payload == 1,1) = 2;
			scn.SC03SE = UpdateTotalLoad(scn.SC03SE);


			%-----------------------------------------------------------------------------------------------------------------------------
			%% 24 hour Scenario (or 1 week)
		case 99
			scenario_24hr
	end

	scn.info.src_tag = [rvt.info.tag; flag.info.tag; pwr.info.tag];

	if strlength(scn.info.satname)
		scn.info.tag = "scn_" + scn.info.satname + "_";
	else
		scn.info.tag = "scn_" + "NoName_";
	end
	scn.info.tag = scn.info.tag + "scnnum" + string(num2str(scn.info.selectedScn_num,"%.2d")) + "_";
	scn.info.tag = scn.info.tag + replace(replace(string(scn.info.timestamp),":","_")," ","_");

end

save(filename_scn,'scn');
