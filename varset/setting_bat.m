%%설명
%------------------------------------------------------
%Npvs - 시리얼 연결된 태양 패널
%Npvp - 패러럴 연결된 태양 패널
%Vmp_eol - end of life에서 Vmp
%Imp_eol - end of life에서 Imp
%SOC - state of charge
%OCV - open circuit voltage
%Ns - 시리얼 연결 배터리
%Np - 패러럴 연결 배터리
%------------------------------------------------------
bat =struct();



%% PV Cell
%			  #2
%   		  -Y (TSP)
%   		 ↙
%   	 /￢￢￢￢/|
%   	/￢ -Z ￢/ |
%  #4   |````````| |  #3
%  -X → |   #1   | |← +X
%  (3U)	|   +Y   | | (3U)
%   	| (TSP)  | |
%   	|        | /
%   	|........|/
%   	    ↑
%   	   +Z

% Array					Stowed	Deploy
% Index		# of Cells	Axis	Axis
% 1:		8S-1P		+Y		-Z
% 2:		7S-1P		-Y		-Z
% 3:		8S-1P		0		-Z
% 4:		7S-1P		0		-Z
% 5:		8S-1P		0		-Z
% 6:		7S-1P		0		-Z
% 7:		8S-1P		+Y		-Z
% 8:		7S-1P		-Y		-Z
% 9:		8S-1P		0		-Z
% 10:		7S-1P		0		-Z
% 11:		8S-1P		0		-Z
% 12:		7S-1P		0		-Z
% 13:		6S-1P		+X		+X
% 14:		6S-1P		-X		-X
% bat.NumArray = 12 + 2;
% bat.Npvs = [8, 7, 8, 7, 8, 7, 8, 7, 8, 7, 8, 7, 6, 6];	% array(1, NumArray)
% bat.Npvp = [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1];	% array(1, NumArray)
bat.NumArray = 12;
bat.Npvs = [8, 7, 8, 7, 8, 7, 8, 7, 8, 7, 8, 7];	% array(1, NumArray)
bat.Npvp = [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1];	% array(1, NumArray)

% Stowed
bat.cellaxis_stw = zeros(3,bat.NumArray);
k = 1;
bat.cellaxis_stw(:,k) = [0;+1;0]; k = k + 1;
bat.cellaxis_stw(:,k) = [0;-1;0]; k = k + 1;
bat.cellaxis_stw(:,k) = [0;0;0]; k = k + 1;
bat.cellaxis_stw(:,k) = [0;0;0]; k = k + 1;
bat.cellaxis_stw(:,k) = [0;0;0]; k = k + 1;
bat.cellaxis_stw(:,k) = [0;0;0]; k = k + 1;
bat.cellaxis_stw(:,k) = [0;+1;0]; k = k + 1;
bat.cellaxis_stw(:,k) = [0;-1;0]; k = k + 1;
bat.cellaxis_stw(:,k) = [0;0;0]; k = k + 1;
bat.cellaxis_stw(:,k) = [0;0;0]; k = k + 1;
bat.cellaxis_stw(:,k) = [0;0;0]; k = k + 1;
bat.cellaxis_stw(:,k) = [0;0;0]; k = k + 1;
bat.cellaxis_stw(:,k) = [+1;0;0]; k = k + 1;
bat.cellaxis_stw(:,k) = [-1;0;0]; k = k + 1;

% Deploy
bat.cellaxis_dep = zeros(3,bat.NumArray);
k = 1;
bat.cellaxis_dep(:,k) = [0;0;-1]; k = k + 1;
bat.cellaxis_dep(:,k) = [0;0;-1]; k = k + 1;
bat.cellaxis_dep(:,k) = [0;0;-1]; k = k + 1;
bat.cellaxis_dep(:,k) = [0;0;-1]; k = k + 1;
bat.cellaxis_dep(:,k) = [0;0;-1]; k = k + 1;
bat.cellaxis_dep(:,k) = [0;0;-1]; k = k + 1;
bat.cellaxis_dep(:,k) = [0;0;-1]; k = k + 1;
bat.cellaxis_dep(:,k) = [0;0;-1]; k = k + 1;
bat.cellaxis_dep(:,k) = [0;0;-1]; k = k + 1;
bat.cellaxis_dep(:,k) = [0;0;-1]; k = k + 1;
bat.cellaxis_dep(:,k) = [0;0;-1]; k = k + 1;
bat.cellaxis_dep(:,k) = [0;0;-1]; k = k + 1;
bat.cellaxis_dep(:,k) = [+1;0;0]; k = k + 1;
bat.cellaxis_dep(:,k) = [-1;0;0]; k = k + 1;

bat.Vmp_eol = 2.32;
bat.Imp_eol = 0.490;
% Vmp_eol = 2.345;
% Imp_eol = 0.5032;


%% Battery
bat.SOC0 = 80; % Initial Battery SOC, %

bat.cap = 3.0; % Battery Capcity per Cell, Ah
% OCV: Open Circuit Voltage, V
% OCV = [3
%     3.61
%     3.67
%     3.7
%     3.72
%     3.74
%     3.76
%     3.77
%     3.78
%     3.79
%     3.8
%     3.82
%     3.85
%     3.88
%     3.92
%     3.95
%     3.98
%     4.03
%     4.07
%     4.14
%     4.2
%     ];
bat.SOC_OCV_array = [0	2.9071925754060324
	0.0125	3.0487238979118327
	0.025	3.148491879350348
	0.043750000000000004	3.234338747099768
	0.07	3.276102088167053
	0.105	3.327146171693735
	0.15875	3.380510440835267
	0.2125	3.4361948955916475
	0.27625	3.482598607888631
	0.37	3.5359628770301628
	0.44125000000000003	3.575406032482599
	0.48875	3.6102088167053363
	0.54625	3.6612529002320184
	0.63625	3.7494199535962878
	0.74875	3.8561484918793503
	0.8300000000000001	3.9466357308584685
	0.89	3.9953596287703017
	0.92625	4.009280742459397
	0.94375	4.023201856148492
	0.965	4.039443155452436
	0.9775	4.0533642691415315
	0.99625	4.106728538283063
	1.00000 4.2];
bat.OCV = bat.SOC_OCV_array(:,2);
% Ri_cell = (140+190)/2*1e-3; % Internal Impedence of Battery, mOhm
bat.Ri_cell = 20e-3; % Internal Impedence of Battery, mOhm
bat.Ns = 8; % Number of Battery Cells in Series Connection, -
bat.Np = 2; % Number of Battery Cells in Parallel Connection, -
% V_ulim = 8.26; % Upper Limit to Prevent Battery Over Charging, V
bat.V_ulim = 4.15*4; % Upper Limit to Prevent Battery Over Charging, V
% V_ulim = 4.0*4; % Upper Limit to Prevent Battery Over Charging, V

%% Etc.
% eff_tmp = 100; % Efficiency for Charging due to Temperature of PV Cell, % 
% eff_id = 90; % Efficiency for Charging due to Inherent Degradation, %
% eff_bcr = 90; % Conversion Efficiency for Charging Battery, %
% eff_pcm = 90; % Conversion Efficiency for Regulation, %
bat.eff_tmp = 90; % Efficiency for Charging due to Temperature of PV Cell, % 
bat.eff_id = 90; % Efficiency for Charging due to Inherent Degradation, %
bat.eff_bcr = 85; % Conversion Efficiency for Charging Battery, %
bat.eff_pcm = 90; % Conversion Efficiency for Regulation, %
% bat.eff_pcm_3V3 = 88;
% bat.eff_pcm_5V = 90;
% bat.eff_pcm_12V = 94;
% bat.eff_pcm_18V = 95;

% bat.eff_tmp = 90; % Efficiency for Charging due to Temperature of PV Cell, % 
% bat.eff_id = 90; % Efficiency for Charging due to Inherent Degradation, %
% bat.eff_bcr = 95; % Conversion Efficiency for Charging Battery, %
% bat.eff_pcm = 95; % Conversion Efficiency for Regulation, %