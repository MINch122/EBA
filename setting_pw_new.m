if flag_data_power_update
%% Initialize if there is no structure
pwr = struct();
pwr.info.satname		= SatName;
pwr.info.timestamp		= tmp_tnow;


%% Vkind: Kind of Supplied Voltage
% % 0 = V_Battery / 1 = 3.3 V / 2 = 5 V / 3 = 12 V / 4 = 18 V

%% OBC			[ NST ]
pwr.OBC.Vkind			= 1;
pwr.OBC.ON				= 0.12	* 3.3;


%% Secondary OBC [YONSEI-OBC]
pwr.YSOBC.Vkind         = 1;
pwr.YSOBC.ON            = 0.6;
pwr.YSOBC.Max           = 1;


%% SANT - Data	[ Enduro ]	S-band
pwr.SANT_DATA.Vkind		= 3;
pwr.SANT_DATA.ON		= 800e-3;	% RX mode
pwr.SANT_DATA.TX		= 2.5;	% TX mode


%% STRX - Data	[ Enduro ]	STX
pwr.STRX_DATA.Vkind		= 3;     % 12V
pwr.STRX_DATA.ON		= 0.42;  %5.8;  % RX mode
pwr.STRX_DATA.TX		= 6.2;  % TX mode (30 dBm)
% CARES mission-mode operating points from the supplied power workbook.
% Keep TX above for compatibility with previous cases; the explicit states
% below make the RF output choice auditable in the mission configuration.
pwr.STRX_DATA.TX_27DBM	= 4.5;
pwr.STRX_DATA.TX_30DBM	= 6.2;
pwr.STRX_DATA.TX_33DBM	= 9.0;


%% UANT			[ GOM ]	 NanoCom ANT-6F UHF
pwr.UANT_MCU.Vkind			= 1;
pwr.UANT_MCU.ON				= 0.165;

pwr.UANT_BURN.Vkind             = 2;
pwr.UANT_BURN.OFF               = 0;
pwr.UANT_BURN.DEPLOY			= 5;  % Burn peak


%% UTX			[ GOM ]	AX100
pwr.UTX.Vkind			= 1;
pwr.UTX.ON				= 3.3*0.120; % RX mode (Max)
pwr.UTX.TX				= 3.3*1.000; % TX mode (Extreme Temp max)

% reference value
pwr.UTX.RX_TYP			= 0.1815;    % 55 mA
pwr.UTX.RX_PEAK			= 0.396;     % 120 mA
pwr.UTX.TX_TYP			= 2.64;      % 800 mA
pwr.UTX.TX_PEAK			= 2.805;     % 850 mA (Nominal Temp)


%% Solar Array	[ GOM ]	NanoPower MSP
pwr.Solar_Array1.Vkind	= 1;
pwr.Solar_Array2.Vkind	= 1;
pwr.Solar_Array1.ON		= 3.3*0.0026;  % Solar Array 1 (+Y축)
pwr.Solar_Array2.ON		= 3.3*0.0026;  % Solar Array 2 (-Y축)

pwr.Solar_Array1.DEPLOY = 5*1;  % Solar Array 1 (+Y축), 5V 1A, 30 sec
pwr.Solar_Array2.DEPLOY = 5*1;  % Solar Array 2 (-Y축)


%% PCDU			[ GOM ]	P80
pwr.PCDU.Vkind			= 0;
pwr.PCDU.ON				= 0.6;		% P60(PDU + ACU) Standby power 600 mW


%% ADCS			[ CubeSpace ]	CubeADCS
pwr.Cubecomputer.Vkind	= 1;
pwr.Cubecomputer.ON		= 0.281;
pwr.Cubecomputer.InRush = 0.627;

pwr.CubeMag_Deployable.Vkind	= 1;
pwr.CubeMag_Deployable.ON       = 0.23;
pwr.CubeMag_Deployable.DEPLOY	= 2.35;

pwr.Cubesense_Earth.Vkind		= 1;
pwr.Cubesense_Earth.NRD         = 0.126;
pwr.Cubesense_Earth.CONTACT     = 0.126;

pwr.CubeTorquers.Vkind			= 2;
pwr.CubeTorquers.ON				= 3 * 0.8 * 5 * 0.127; % 2 W @ 100 %

pwr.Cubesense_Sun.Vkind			= 1;
pwr.Cubesense_Sun.BASE			= 0.093;
pwr.Cubesense_Sun.SUN_POINTING	= 0.26;
pwr.Cubesense_Sun.InRush		= 0.324 * 3.3; % inrush time ~ 1 ms

pwr.CubeWheel_3V3.Vkind			= 1;
pwr.CubeWheel_3V3.BASE			= 0.106 * 4; % Approx 0.3168 W
pwr.CubeWheel_3V3.CONTACT		= 0.261 * 4; % Approx 0.7821 W
pwr.CubeWheel_3V3.InRush		= 0.891 * 4; % inrush time ~ 0.005 ms

pwr.CubeWheel_12V.Vkind		    = 0;
pwr.CubeWheel_12V.SUN			= 4 * 0.6; % 0.6 W
pwr.CubeWheel_12V.NRD			= 4 * 0.8; % 0.8 W
pwr.CubeWheel_12V.InRush		= 4 * 12 * 0.11; % inrush time ~ 0.08 ms
pwr.CubeWheel_12V.CONTACT		= 4 * 2.7;%* 12 * 0.952;  % 3.0 W

% Aggregate CubeADCS 6U Stack states for mission-mode replacement.  During
% mission phases these values replace, rather than add to, the individual
% Cubecomputer/sensor/wheel channels already used by the standby model.
pwr.ADCS_STACK.Vkind		= 0;
pwr.ADCS_STACK.IDLE		= 0.6;
pwr.ADCS_STACK.AVG		= 3.7;
pwr.ADCS_STACK.PEAK		= 12.2;


%% GPS RX		[ NovAtel]	OEM 719
pwr.GRX.Vkind			= 1;
pwr.GRX.ON				= 1.3;   % GPS/GLONASS L1/L2


%% CARES optical payload and onboard AI processor
pwr.HyperScout2.Vkind		= 3;
pwr.HyperScout2.OFF			= 0;
pwr.HyperScout2.CAPTURE		= 12.0;
pwr.HyperScout2.PROCESSING	= 0.6;

pwr.AI_Processor.Vkind		= 2;
pwr.AI_Processor.OFF			= 0;
pwr.AI_Processor.OPERATING	= 5.0;

% The heater is defined but remains off until a thermal duty-cycle model is
% supplied.  This prevents an undocumented thermostat assumption.
pwr.Battery_Heater.Vkind	= 0;
pwr.Battery_Heater.OFF		= 0;
pwr.Battery_Heater.ON		= 6.0;


%%
tmp_fldnames = string(fieldnames(pwr));
pwr.info.fieldnames = tmp_fldnames(2:end);

if strlength(pwr.info.satname)
	pwr.info.tag = "pwr_" + pwr.info.satname + "_";
else
	pwr.info.tag = "pwr_" + "NoName_";
end
pwr.info.tag = pwr.info.tag + "fldnum" + string(length(pwr.info.fieldnames)) + "_";
pwr.info.tag = pwr.info.tag + replace(replace(string(pwr.info.timestamp),":","_")," ","_");

end

save(filename_power,'pwr');
