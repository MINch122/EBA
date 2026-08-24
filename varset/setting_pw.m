%% 장비 별 state 설명
% 항상 켜져있는 것: ON
% 스위치 채널로 ON/OFF 되는 것: ON/OFF
% 특정 상황에서 소모 전력이 변화: DEPLOY, TX, OPERATION, ...

POWER_MODES = struct();

% Vkind: Kind of Supplied Voltage
% % 0 = Battery / 1 = 3.3 V / 2 = 5 V / 3 = 12 V / 4 = 18 V

%%% Always ON with constant power (W) %%%
% OBC
POWER_MODES.OBC.Vkind	= 1;
POWER_MODES.OBC.ON		= 0.15	* 3.3;

% SANT - TMTC
POWER_MODES.SANT_TMTC.Vkind		= 1;
POWER_MODES.SANT_TMTC.ON		= 000e-3;

% STRX - TMTC
POWER_MODES.STRX_TMTC.Vkind	= 2;
POWER_MODES.STRX_TMTC.ON	= 0.115	* 5;  % RX mode
POWER_MODES.STRX_TMTC.TX	= 0.800	* 5;  % TX mode

% SANT - Data
POWER_MODES.SANT_DATA.Vkind		= 3;
POWER_MODES.SANT_DATA.ON		= 800e-3;	% RX mode
POWER_MODES.SANT_DATA.TX		= 11750e-3;	% TX mode

% STRX - Data
POWER_MODES.STRX_DATA.Vkind		= 0; % Battery voltage
POWER_MODES.STRX_DATA.ON		= 5.8;	% RX mode
POWER_MODES.STRX_DATA.TX		= 8;  % TX mode

% UANT
POWER_MODES.UANT.Vkind = 1;
POWER_MODES.UANT.ON= 0.04;

% UTX
POWER_MODES.UTX.Vkind = 1;
POWER_MODES.UTX.ON = 3.3*0.120; % RX mode
POWER_MODES.UTX.TX = 3.3*1.000; % TX mode

% Solar Array
POWER_MODES.Solar_Array1.Vkind = 2;
POWER_MODES.Solar_Array2.Vkind = 2;
POWER_MODES.Solar_Array1.ON= 5*0.225;  % Solar Array 1 (+Y축)
POWER_MODES.Solar_Array2.ON= 5*0.225;  % Solar Array 2 (-Y축)

% PCDU
POWER_MODES.PCDU.Vkind = 0;
POWER_MODES.PCDU.ON   = 0.5 + 0.45 + 0.3;		% PCDU가 소모하는 전력 (idle) - PMU X 1 + PDU X 1 + ACU X 1
% POWER_MODES.PCDU.ON   = 0.5 + 0.45 + 0.6;		% PCDU가 소모하는 전력 (idle) - PMU X 1 + PDU X 1 + ACU X 2

% ADCS
POWER_MODES.Cubecomputer.Vkind = 1;
POWER_MODES.Cubecomputer.ON= 0.281;
POWER_MODES.Cubecomputer.InRush = 0.627;

% GPS RX
POWER_MODES.GRX.Vkind = 1;
POWER_MODES.GRX.ON= 1.32;


%%% Deployment %%%
% Solar Array
POWER_MODES.Solar_Array1.DEPLOY          = 5*0.650;  % Solar Array 1 (+Y축)
POWER_MODES.Solar_Array2.DEPLOY          = 5*0.650;  % Solar Array 2 (-Y축)

% MMT
POWER_MODES.CubeMag_Deployable.Vkind = 1;
POWER_MODES.CubeMag_Deployable.DEPLOY	= 2.35;

% UANT
POWER_MODES.UANT.DEPLOY   = 2.3;



%%% Components with ON/OFF states %%%
% ADCS
POWER_MODES.Cubesense_Earth.Vkind = 1;
POWER_MODES.Cubesense_Earth.ON          = 0.28;
POWER_MODES.CubeMag_Deployable.ON       = 0.23;
POWER_MODES.CubeTorquers.Vkind = 2;
POWER_MODES.CubeTorquers.ON= 2 * 3; % 2 W @ 100 %

% CAM
POWER_MODES.CAM.Vkind = 1;
POWER_MODES.CAM.ON				= 3.3*0.06;		% ON
POWER_MODES.CAM.OPERATION		= 3.3*0.09;		% 사진 촬영



%%% Components with varying power levels when ON (or always ON but power varies) %%% 
% ADCS
POWER_MODES.Cubesense_Sun.Vkind = 1;
POWER_MODES.Cubesense_Sun.BASE				= 0.093;
POWER_MODES.Cubesense_Sun.SUN_POINTING		= 0.26;
POWER_MODES.Cubesense_Sun.InRush			= 0.324 * 3.3; % inrush time ~ 1 ms
POWER_MODES.CubeWheel_3V3.Vkind = 1;
POWER_MODES.CubeWheel_3V3.BASE				= 0.106 * 4; % Approx 0.3168 W
POWER_MODES.CubeWheel_3V3.CONTACT			= 0.261 * 4; % Approx 0.7821 W
POWER_MODES.CubeWheel_3V3.InRush			= 0.891 * 4; % inrush time ~ 0.005 ms
POWER_MODES.CubeWheel_VBAT.Vkind = 0;
POWER_MODES.CubeWheel_VBAT.BASE				= 4 * 0.77; % 0.75 W
POWER_MODES.CubeWheel_VBAT.InRush			= 4 * 12 * 0.11; % inrush time ~ 0.08 ms
POWER_MODES.CubeWheel_VBAT.CONTACT			= 4 * 12 * 0.952;  % 3.0 W




%% PAYALOD
POWER_MODES.PAY.Vkind = 4;
POWER_MODES.PAY.Nominal = 18;
POWER_MODES.PAY.Max = 45;