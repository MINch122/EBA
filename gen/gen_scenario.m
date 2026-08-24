%% Choose Scenario
ind_standby = find(~flag_contact);                         % 통신 불가 시간 전체
ind_contday = find(flag_contact & ~flag_eclipse_SAT);      % 통신+햇빛
ind_contecl = find(flag_contact & flag_eclipse_SAT);       % 통신+그림자

% ind_contecl = 7000:8341;

if (flag_scn == flag_standby)
	% ind_ch = ind_standby;      % ind_standby(1) = start / ind_standby(3683) = eclipse
elseif flag_scn == flag_contday
	% ind_ch = ind_contday;
elseif flag_scn == flag_contecl
	% ind_ch = ind_contecl;
else
	ind_ch = 1:length(Pgen);
end


t_ch = simspan(ind_ch) - simspan(ind_ch(1));
Pgen_ch = Pgen(ind_ch);

flag_eclipse_SAT_ch = flag_eclipse_SAT(ind_ch);
flag_contact_ch = flag_contact(ind_ch);
flag_sunpointing_ch = flag_sunpointing(ind_ch);
% ------------------------------------------------------------------- % ------- END: PREDEFINED POWER CONSUMPTION MODES FOR COMPONENTS ---- %
% ------------------------------------------------------------------- %

INFO_FIELD = struct(   "len"               , [], ...
	"time_in_sec"         , [], ...
	"flag_eclipse"         , [], ...
	"flag_contact"         , [], ...
	"flag_sunpointing"      , [], ...
	"voltage_kind"         , [], ...
	"eload_total"         , []);
CHANNEL_FIELD = struct(   "OBC"               , [], ...
	"SANT_TMTC"                  , [], ...
	"STRX_TMTC"               , [], ...
	"SANT_DATA"                  , [], ...
	"STRX_DATA"               , [], ...
	"UANT"               , [], ...
	"UTX"                   , [], ...
	"Cubecomputer"         , [], ...
	"Cubesense_Sun"         , [], ...
	"Cubesense_Earth"      , [], ...
	"CubeMag_Deployable"   , [], ...
	"CubeWheel_3V3"         , [], ...
	"CubeWheel_VBAT"      , [], ...
	"CubeTorquers"         , [], ...
	"Solar_Array1"         , [], ...
	"Solar_Array2"         , [], ...
	"PCDU"                  , [], ...
	"GRX"               , [], ...
	"CAM"         , [], ...
	"PAY"       , []);

% SCENARIO LIST 0: EARLY ORBIT         EO      Detumbling & Deploying deployable elements 1: STAND-BY            SB      Sun Pointing & Minimum cross-sectional area (Velocity or Nadir Pointing) 2:
% STRX AT DAYSIDE      SD      S-band Communication at Dayside 3: STRX AT ECLIPSE      SE      S-band Communication at Eclipse

SCN.SC00EO.info = INFO_FIELD;
SCN.SC01SB.info = INFO_FIELD;
SCN.SC02SD.info = INFO_FIELD;
SCN.SC03SE.info = INFO_FIELD;
SCN.SC24HR.info = INFO_FIELD;

SCN.SC00EO.eload = CHANNEL_FIELD;
SCN.SC01SB.eload = CHANNEL_FIELD;
SCN.SC02SD.eload = CHANNEL_FIELD;
SCN.SC03SE.eload = CHANNEL_FIELD;
SCN.SC24HR.eload = CHANNEL_FIELD;



switch flag_scn
	%-----------------------------------------------------------------------------------------------------------------------------
	%% Early Orbit
	case flag_earlyorb
		len_sc = length(t_ch);
		SCN.SC00EO.info.len					= len_sc;
		SCN.SC00EO.info.time_in_sec			= t_ch;
		SCN.SC00EO.info.flag_eclipse		= flag_eclipse_SAT_ch;
		SCN.SC00EO.info.flag_contact		= flag_contact_ch;
		SCN.SC00EO.info.flag_sunpointing	= flag_sunpointing_ch;
		SCN.SC00EO.info.mode_payload		= zeros(len_sc,1); % Original: mode_payload is all zeros for EO

		SCN.SC00EO.eload.OBC               = ones(len_sc,1) * POWER_MODES.OBC.ON;

		SCN.SC00EO.eload.SANT_TMTC               = ones(len_sc,1) * POWER_MODES.SANT_TMTC.ON;
		SCN.SC00EO.eload.STRX_TMTC               = ones(len_sc,1) * POWER_MODES.STRX_TMTC.ON;
		% SCN.SC00EO.eload.STRX_TMTC(SCN.SC00EO.info.flag_contact,1) = POWER_MODES.STRX_TMTC.TX;
		SCN.SC00EO.eload.STRX_TMTC(mod(SCN.SC00EO.info.time_in_sec,10) == 0,1) = POWER_MODES.STRX_TMTC.TX;

		SCN.SC00EO.eload.SANT_DATA               = ones(len_sc,1) * POWER_MODES.SANT_DATA.ON;
		% SCN.SC00EO.eload.SANT_DATA(SCN.SC00EO.info.flag_contact,1) = POWER_MODES.SANT_DATA.TX;
		SCN.SC00EO.eload.STRX_DATA               = ones(len_sc,1) * POWER_MODES.STRX_DATA.ON;
		% SCN.SC00EO.eload.STRX_DATA(SCN.SC00EO.info.flag_contact,1) = POWER_MODES.STRX_DATA.TX;

		SCN.SC00EO.eload.UANT            = ones(len_sc,1) * POWER_MODES.UANT.ON;
		SCN.SC00EO.eload.UTX            = ones(len_sc,1) * POWER_MODES.UTX.ON;
		SCN.SC00EO.eload.UTX(mod(SCN.SC00EO.info.time_in_sec,10) == 0,1) = POWER_MODES.UTX.TX;

		SCN.SC00EO.eload.PCDU               = ones(len_sc,1) * POWER_MODES.PCDU.ON;

		SCN.SC00EO.eload.Cubecomputer         = ones(len_sc,1) * POWER_MODES.Cubecomputer.ON;
		SCN.SC00EO.eload.Cubesense_Sun      = zeros(len_sc,1) * POWER_MODES.Cubesense_Sun.BASE;
		% SCN.SC00EO.eload.Cubesense_Sun(SCN.SC00EO.info.flag_sunpointing,1) = POWER_MODES.Cubesense_Sun.SUN_POINTING;
		SCN.SC00EO.eload.Cubesense_Earth      = zeros(len_sc,1) * POWER_MODES.Cubesense_Earth.ON;
		SCN.SC00EO.eload.CubeMag_Deployable   = ones(len_sc,1) * POWER_MODES.CubeMag_Deployable.ON;
		SCN.SC00EO.eload.CubeWheel_3V3      = ones(len_sc,1) * POWER_MODES.CubeWheel_3V3.BASE;
		% SCN.SC00EO.eload.CubeWheel_3V3(SCN.SC00EO.info.flag_contact,1) = POWER_MODES.CubeWheel_3V3.CONTACT;
		SCN.SC00EO.eload.CubeWheel_VBAT      = ones(len_sc,1) * POWER_MODES.CubeWheel_VBAT.BASE;
		% SCN.SC00EO.eload.CubeWheel_VBAT(SCN.SC00EO.info.flag_contact,1) = POWER_MODES.CubeWheel_VBAT.CONTACT;
		SCN.SC00EO.eload.CubeTorquers         = ones(len_sc,1) * POWER_MODES.CubeTorquers.ON * 0.8;

		SCN.SC00EO.eload.GRX            = zeros(len_sc,1) * POWER_MODES.GRX.ON;
		% SCN.SC00EO.eload.GRX(SCN.SC00EO.info.time_in_sec < 300,1) = POWER_MODES.GRX.ON;

		SCN.SC00EO.eload.PAY               = ones(len_sc,1) * POWER_MODES.PAY.Max; % Original: ones(len_sc,1)*8;

		SCN.SC00EO.eload.CAM               = zeros(len_sc,1) * POWER_MODES.CAM.ON; % Original: zeros(len_sc,1);
		% Original commented out: SCN.SC00EO.eload.CAM(SCN.SC00EO.info.mode_payload == 1,1) = 2;
		SCN.SC00EO = UpdateTotalLoad(SCN.SC00EO);

		%-----------------------------------------------------------------------------------------------------------------------------
		%% Stand-By
	case flag_standby
		len_sc = length(t_ch);
		SCN.SC01SB.info.len					= len_sc;
		SCN.SC01SB.info.time_in_sec			= t_ch;
		SCN.SC01SB.info.flag_eclipse		= flag_eclipse_SAT_ch;
		SCN.SC01SB.info.flag_contact		= flag_contact_ch;
		SCN.SC01SB.info.flag_sunpointing	= flag_sunpointing_ch;
		SCN.SC01SB.info.mode_payload		= zeros(len_sc,1); % Original: mode_payload is all zeros for EO

		SCN.SC01SB.eload.OBC               = ones(len_sc,1) * POWER_MODES.OBC.ON;

		SCN.SC01SB.eload.SANT_TMTC               = ones(len_sc,1) * POWER_MODES.SANT_TMTC.ON;
		SCN.SC01SB.eload.STRX_TMTC               = ones(len_sc,1) * POWER_MODES.STRX_TMTC.ON;
		SCN.SC01SB.eload.STRX_TMTC(SCN.SC01SB.info.flag_contact,1) = POWER_MODES.STRX_TMTC.TX;
		SCN.SC01SB.eload.STRX_TMTC(mod(SCN.SC01SB.info.time_in_sec,10) == 0,1) = POWER_MODES.STRX_TMTC.TX;

		SCN.SC01SB.eload.SANT_DATA               = ones(len_sc,1) * POWER_MODES.SANT_DATA.ON;
		SCN.SC01SB.eload.SANT_DATA(SCN.SC01SB.info.flag_contact,1) = POWER_MODES.SANT_DATA.TX;
		SCN.SC01SB.eload.STRX_DATA               = ones(len_sc,1) * POWER_MODES.STRX_DATA.ON;
		SCN.SC01SB.eload.STRX_DATA(SCN.SC01SB.info.flag_contact,1) = POWER_MODES.STRX_DATA.TX;

		SCN.SC01SB.eload.UANT            = ones(len_sc,1) * POWER_MODES.UANT.ON;
		SCN.SC01SB.eload.UTX            = ones(len_sc,1) * POWER_MODES.UTX.ON;
		SCN.SC01SB.eload.UTX(mod(SCN.SC01SB.info.time_in_sec,10) == 0,1) = POWER_MODES.UTX.TX;

		SCN.SC01SB.eload.PCDU               = ones(len_sc,1) * POWER_MODES.PCDU.ON;

		SCN.SC01SB.eload.Cubecomputer         = ones(len_sc,1) * POWER_MODES.Cubecomputer.ON;
		SCN.SC01SB.eload.Cubesense_Sun      = ones(len_sc,1) * POWER_MODES.Cubesense_Sun.BASE;
		SCN.SC01SB.eload.Cubesense_Sun(SCN.SC01SB.info.flag_sunpointing,1) = POWER_MODES.Cubesense_Sun.SUN_POINTING;
		SCN.SC01SB.eload.Cubesense_Earth      = ones(len_sc,1) * POWER_MODES.Cubesense_Earth.ON;
		SCN.SC01SB.eload.CubeMag_Deployable   = ones(len_sc,1) * POWER_MODES.CubeMag_Deployable.ON;
		SCN.SC01SB.eload.CubeWheel_3V3      = ones(len_sc,1) * POWER_MODES.CubeWheel_3V3.BASE;
		SCN.SC01SB.eload.CubeWheel_3V3(SCN.SC01SB.info.flag_contact,1) = POWER_MODES.CubeWheel_3V3.CONTACT;
		SCN.SC01SB.eload.CubeWheel_VBAT      = ones(len_sc,1) * POWER_MODES.CubeWheel_VBAT.BASE;
		SCN.SC01SB.eload.CubeWheel_VBAT(SCN.SC01SB.info.flag_contact,1) = POWER_MODES.CubeWheel_VBAT.CONTACT * 0.1;
		SCN.SC01SB.eload.CubeTorquers         = ones(len_sc,1) * POWER_MODES.CubeTorquers.ON * 0.0;

		SCN.SC01SB.eload.GRX            = ones(len_sc,1) * POWER_MODES.GRX.ON;
		% SCN.SC01SB.eload.GRX(SCN.SC01SB.info.time_in_sec < 300,1) = POWER_MODES.GRX.ON;

		SCN.SC01SB.eload.PAY               = ones(len_sc,1) * POWER_MODES.PAY.Max; % Original: ones(len_sc,1)*8;

		SCN.SC01SB.eload.CAM               = zeros(len_sc,1) * POWER_MODES.CAM.ON; % Original: zeros(len_sc,1);
		% Original commented out: SCN.SC01SB.eload.CAM(SCN.SC01SB.info.mode_payload == 1,1) = 2;
		SCN.SC01SB = UpdateTotalLoad(SCN.SC01SB);

		%-----------------------------------------------------------------------------------------------------------------------------
		%% S-band TRX at Dayside
	case flag_contday
		len_sc = length(t_ch);
		SCN.SC02SD.info.len					= len_sc;
		SCN.SC02SD.info.time_in_sec			= t_ch;
		SCN.SC02SD.info.flag_eclipse		= flag_eclipse_SAT_ch;
		SCN.SC02SD.info.flag_contact		= flag_contact_ch;
		SCN.SC02SD.info.flag_sunpointing	= flag_sunpointing_ch;
		SCN.SC02SD.info.mode_payload		= zeros(len_sc,1); % Original: mode_payload is all zeros for EO

		SCN.SC02SD.eload.OBC               = ones(len_sc,1) * POWER_MODES.OBC.ON;

		SCN.SC02SD.eload.SANT_TMTC               = ones(len_sc,1) * POWER_MODES.SANT_TMTC.ON;
		SCN.SC02SD.eload.STRX_TMTC               = ones(len_sc,1) * POWER_MODES.STRX_TMTC.ON;
		SCN.SC02SD.eload.STRX_TMTC(SCN.SC02SD.info.flag_contact,1) = POWER_MODES.STRX_TMTC.TX;
		SCN.SC02SD.eload.STRX_TMTC(mod(SCN.SC02SD.info.time_in_sec,10) == 0,1) = POWER_MODES.STRX_TMTC.TX;

		SCN.SC02SD.eload.SANT_DATA               = ones(len_sc,1) * POWER_MODES.SANT_DATA.ON;
		SCN.SC02SD.eload.SANT_DATA(SCN.SC02SD.info.flag_contact,1) = POWER_MODES.SANT_DATA.TX;
		SCN.SC02SD.eload.STRX_DATA               = ones(len_sc,1) * POWER_MODES.STRX_DATA.ON;
		SCN.SC02SD.eload.STRX_DATA(SCN.SC02SD.info.flag_contact,1) = POWER_MODES.STRX_DATA.TX;

		SCN.SC02SD.eload.UANT            = ones(len_sc,1) * POWER_MODES.UANT.ON;
		SCN.SC02SD.eload.UTX            = ones(len_sc,1) * POWER_MODES.UTX.ON;
		SCN.SC02SD.eload.UTX(mod(SCN.SC02SD.info.time_in_sec,10) == 0,1) = POWER_MODES.UTX.TX;

		SCN.SC02SD.eload.PCDU               = ones(len_sc,1) * POWER_MODES.PCDU.ON;

		SCN.SC02SD.eload.Cubecomputer         = ones(len_sc,1) * POWER_MODES.Cubecomputer.ON;
		SCN.SC02SD.eload.Cubesense_Sun      = ones(len_sc,1) * POWER_MODES.Cubesense_Sun.BASE;
		SCN.SC02SD.eload.Cubesense_Sun(SCN.SC02SD.info.flag_sunpointing,1) = POWER_MODES.Cubesense_Sun.SUN_POINTING;
		SCN.SC02SD.eload.Cubesense_Earth      = ones(len_sc,1) * POWER_MODES.Cubesense_Earth.ON;
		SCN.SC02SD.eload.CubeMag_Deployable   = ones(len_sc,1) * POWER_MODES.CubeMag_Deployable.ON;
		SCN.SC02SD.eload.CubeWheel_3V3      = ones(len_sc,1) * POWER_MODES.CubeWheel_3V3.BASE;
		SCN.SC02SD.eload.CubeWheel_3V3(SCN.SC02SD.info.flag_contact,1) = POWER_MODES.CubeWheel_3V3.CONTACT;
		SCN.SC02SD.eload.CubeWheel_VBAT      = ones(len_sc,1) * POWER_MODES.CubeWheel_VBAT.BASE;
		SCN.SC02SD.eload.CubeWheel_VBAT(SCN.SC02SD.info.flag_contact,1) = POWER_MODES.CubeWheel_VBAT.CONTACT * 0.1;
		SCN.SC02SD.eload.CubeTorquers         = ones(len_sc,1) * POWER_MODES.CubeTorquers.ON * 0.0;

		SCN.SC02SD.eload.GRX            = ones(len_sc,1) * POWER_MODES.GRX.ON;
		% SCN.SC02SD.eload.GRX(SCN.SC02SD.info.time_in_sec < 300,1) = POWER_MODES.GRX.ON;

		SCN.SC02SD.eload.PAY               = ones(len_sc,1) * POWER_MODES.PAY.Max; % Original: ones(len_sc,1)*8;

		SCN.SC02SD.eload.CAM               = zeros(len_sc,1) * POWER_MODES.CAM.ON; % Original: zeros(len_sc,1);
		% Original commented out: SCN.SC02SD.eload.CAM(SCN.SC02SD.info.mode_payload == 1,1) = 2;
		SCN.SC02SD = UpdateTotalLoad(SCN.SC02SD);


		%-----------------------------------------------------------------------------------------------------------------------------
		%% S-band TRX at Eclipise (Note: Power values are identical to Dayside Contact in original)
	case flag_contecl
		len_sc = length(t_ch);
		SCN.SC03SE.info.len					= len_sc;
		SCN.SC03SE.info.time_in_sec			= t_ch;
		SCN.SC03SE.info.flag_eclipse		= flag_eclipse_SAT_ch;
		SCN.SC03SE.info.flag_contact		= flag_contact_ch;
		SCN.SC03SE.info.flag_sunpointing	= flag_sunpointing_ch;
		SCN.SC03SE.info.mode_payload		= zeros(len_sc,1); % Original: mode_payload is all zeros for EO

		SCN.SC03SE.eload.OBC               = ones(len_sc,1) * POWER_MODES.OBC.ON;

		SCN.SC03SE.eload.SANT_TMTC               = ones(len_sc,1) * POWER_MODES.SANT_TMTC.ON;
		SCN.SC03SE.eload.STRX_TMTC               = ones(len_sc,1) * POWER_MODES.STRX_TMTC.ON;
		SCN.SC03SE.eload.STRX_TMTC(SCN.SC03SE.info.flag_contact,1) = POWER_MODES.STRX_TMTC.TX;
		% SCN.SC03SE.eload.STRX_TMTC(mod(SCN.SC03SE.info.time_in_sec,10) == 0,1) = POWER_MODES.STRX_TMTC.TX;

		SCN.SC03SE.eload.SANT_DATA               = ones(len_sc,1) * POWER_MODES.SANT_DATA.ON;
		SCN.SC03SE.eload.SANT_DATA(SCN.SC03SE.info.flag_contact,1) = POWER_MODES.SANT_DATA.TX;
		SCN.SC03SE.eload.STRX_DATA               = ones(len_sc,1) * POWER_MODES.STRX_DATA.ON;
		SCN.SC03SE.eload.STRX_DATA(SCN.SC03SE.info.flag_contact,1) = POWER_MODES.STRX_DATA.TX;

		SCN.SC03SE.eload.UANT            = ones(len_sc,1) * POWER_MODES.UANT.ON;
		SCN.SC03SE.eload.UTX            = ones(len_sc,1) * POWER_MODES.UTX.ON;
		SCN.SC03SE.eload.UTX(mod(SCN.SC03SE.info.time_in_sec,10) == 0,1) = POWER_MODES.UTX.TX;

		SCN.SC03SE.eload.PCDU               = ones(len_sc,1) * POWER_MODES.PCDU.ON;

		SCN.SC03SE.eload.Cubecomputer         = ones(len_sc,1) * POWER_MODES.Cubecomputer.ON;
		SCN.SC03SE.eload.Cubesense_Sun      = ones(len_sc,1) * POWER_MODES.Cubesense_Sun.BASE;
		SCN.SC03SE.eload.Cubesense_Sun(SCN.SC03SE.info.flag_sunpointing,1) = POWER_MODES.Cubesense_Sun.SUN_POINTING;
		SCN.SC03SE.eload.Cubesense_Earth      = ones(len_sc,1) * POWER_MODES.Cubesense_Earth.ON;
		SCN.SC03SE.eload.CubeMag_Deployable   = ones(len_sc,1) * POWER_MODES.CubeMag_Deployable.ON;
		SCN.SC03SE.eload.CubeWheel_3V3      = ones(len_sc,1) * POWER_MODES.CubeWheel_3V3.BASE;
		SCN.SC03SE.eload.CubeWheel_3V3(SCN.SC03SE.info.flag_contact,1) = POWER_MODES.CubeWheel_3V3.CONTACT;
		SCN.SC03SE.eload.CubeWheel_VBAT      = ones(len_sc,1) * POWER_MODES.CubeWheel_VBAT.BASE;
		SCN.SC03SE.eload.CubeWheel_VBAT(SCN.SC03SE.info.flag_contact,1) = POWER_MODES.CubeWheel_VBAT.CONTACT * 0.1;
		SCN.SC03SE.eload.CubeTorquers         = ones(len_sc,1) * POWER_MODES.CubeTorquers.ON * 0.0;

		SCN.SC03SE.eload.GRX            = ones(len_sc,1) * POWER_MODES.GRX.ON;
		% SCN.SC03SE.eload.GRX(SCN.SC03SE.info.time_in_sec < 300,1) = POWER_MODES.GRX.ON;

		SCN.SC03SE.eload.PAY               = ones(len_sc,1) * POWER_MODES.PAY.Max; % Original: ones(len_sc,1)*8;

		SCN.SC03SE.eload.CAM               = zeros(len_sc,1) * POWER_MODES.CAM.ON; % Original: zeros(len_sc,1);
		% Original commented out: SCN.SC03SE.eload.CAM(SCN.SC03SE.info.mode_payload == 1,1) = 2;
		SCN.SC03SE = UpdateTotalLoad(SCN.SC03SE);


		%-----------------------------------------------------------------------------------------------------------------------------

	case 99
		scenario_24hr
end
