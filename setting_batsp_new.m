if flag_data_batsp_update
%% Initialize if there is no structure
batsp = struct();
batsp.info.satname			= SatName;
batsp.info.timestamp		= tmp_tnow;


%% PV Cell
%			  #2
%   		  -Y (DSP)
%   		 ↙
%   	 /￢(msp)￢/|
%   	/￢ -Z ￢/ |
%  #4   |````````| |  #3
%  -X → |   #1   | |← +X
%    	|   +Y   | | (3U)
%   	| (DSP)  | |
%   	|        | /
%   	|........|/
%   	    ↑
%   	   +Z

% Array					Stowed	Deploy
% Index		# of Cells	Axis	Axis
% 1:		4S-3P		+Y		-Z
% 2:		4S-3P		-Y		-Z
% 3:		6S-2P		-Z		-Z
% 4:		0S-0P		0		-Z
% 5:		0S-0P		0		-Z
% 6:		0S-0P		0		-Z
% 7:		0S-0P		+Y		-Z
% 8:		0S-0P		-Y		-Z
% 9:		0S-0P		0		-Z
% 10:		0S-0P		0		-Z
% 11:		0S-0P		0		-Z
% 12:		0S-0P		0		-Z
% 13:		3S-1P		+X		+X
% 14:		0S-0P		-X		-X

% +-Y 방향 Nanopower MSP B-4-4 부착(4S4P), 전개 이후 -Z 방향 보게 됨
batsp.Npvs = [4, 4, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];	% array(1, NumArray)
batsp.Npvp = [4, 4, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];	% array(1, NumArray)

% NumArray is the number of panel groups, not the total number of cells.
batsp.NumArray = numel(batsp.Npvs);

% Stowed
batsp.cellaxis_stw = zeros(3,batsp.NumArray);
k = 1;
batsp.cellaxis_stw(:,k) = [0;+1;0]; k = k + 1;   % +y
batsp.cellaxis_stw(:,k) = [0;-1;0]; k = k + 1;   % -y, 어차피 이 밑으로는 Npvs, Npvp 둘다 0이라서 별 의미 없음
batsp.cellaxis_stw(:,k) = [0;0;-1]; k = k + 1;   % -z
batsp.cellaxis_stw(:,k) = [0;0;0]; k = k + 1;    % +0
batsp.cellaxis_stw(:,k) = [0;0;0]; k = k + 1;    % +0
batsp.cellaxis_stw(:,k) = [0;0;0]; k = k + 1;    % +0
batsp.cellaxis_stw(:,k) = [0;+1;0]; k = k + 1;   % +y
batsp.cellaxis_stw(:,k) = [0;-1;0]; k = k + 1;   % -y
batsp.cellaxis_stw(:,k) = [0;0;0]; k = k + 1;    % +0
batsp.cellaxis_stw(:,k) = [0;0;0]; k = k + 1;    % +0
batsp.cellaxis_stw(:,k) = [0;0;0]; k = k + 1;    % +0
batsp.cellaxis_stw(:,k) = [0;0;0]; k = k + 1;    % +0
batsp.cellaxis_stw(:,k) = [+1;0;0]; k = k + 1;   % +x
batsp.cellaxis_stw(:,k) = [-1;0;0];              % -x



% Deploy
batsp.cellaxis_dep = zeros(3,batsp.NumArray);
k = 1;
batsp.cellaxis_dep(:,k) = [0;0;-1]; k = k + 1;
batsp.cellaxis_dep(:,k) = [0;0;-1]; k = k + 1;
batsp.cellaxis_dep(:,k) = [0;0;-1]; k = k + 1;
batsp.cellaxis_dep(:,k) = [0;0;-1]; k = k + 1;
batsp.cellaxis_dep(:,k) = [0;0;-1]; k = k + 1;
batsp.cellaxis_dep(:,k) = [0;0;-1]; k = k + 1;
batsp.cellaxis_dep(:,k) = [0;0;-1]; k = k + 1;
batsp.cellaxis_dep(:,k) = [0;0;-1]; k = k + 1;
batsp.cellaxis_dep(:,k) = [0;0;-1]; k = k + 1;
batsp.cellaxis_dep(:,k) = [0;0;-1]; k = k + 1;
batsp.cellaxis_dep(:,k) = [0;0;-1]; k = k + 1;
batsp.cellaxis_dep(:,k) = [0;0;-1]; k = k + 1;
batsp.cellaxis_dep(:,k) = [+1;0;0]; k = k + 1;%+x
batsp.cellaxis_dep(:,k) = [-1;0;0]; k = k + 1;%-x

% Electrical characteristics - AZUR cell, EOL 5.0e14
batsp.Vmp_eol = 2.29;
batsp.Imp_eol = 0.499;

%% Battery - Nanopower BPX 100Wh
batsp.SOC0 = 80; % Initial Battery SOC, %

batsp.cap = 3.5; % Battery Capcity per Cell, Ah

% OCV: Open Circuit Voltage, V
% SOC: State of Charge
% 표준 18650 Li-ion 배터리의 방전곡선 사용
batsp.SOC_OCV_array = [...
	0		2.9071925754060324
	0.0125	3.0487238979118327
	0.025	3.148491879350348
	0.04375	3.234338747099768
	0.07	3.276102088167053
	0.105	3.327146171693735
	0.15875	3.380510440835267
	0.2125	3.4361948955916475
	0.27625	3.482598607888631
	0.37	3.5359628770301628
	0.44125	3.575406032482599
	0.48875	3.6102088167053363
	0.54625	3.6612529002320184
	0.63625	3.7494199535962878
	0.74875	3.8561484918793503
	0.83000	3.9466357308584685
	0.89	3.9953596287703017
	0.92625	4.009280742459397
	0.94375	4.023201856148492
	0.965	4.039443155452436
	0.9775	4.0533642691415315
	0.99625	4.106728538283063
	1.00000 4.2];
batsp.OCV = batsp.SOC_OCV_array(:,2);

batsp.Ns = 4; % Number of Battery Cells in Series Connection, -
batsp.Np = 2; % Number of Battery Cells in Parallel Connection, -
batsp.V_ulim = 4.2 * batsp.Ns; % Upper Limit to Prevent Battery Over Charging, V
batsp.Ri_cell = 20e-3; % Cell internal resistance, ohm; pack scaling occurs in analy_soc_new

%% Efficiency

% Best Case
% eff_tmp = 100; % Efficiency for Charging due to Temperature of PV Cell, % 
% eff_id = 90;   % Efficiency for Charging due to Inherent Degradation, %
% eff_bcr = 90;  % Conversion Efficiency for Charging Battery, %
% eff_pcm = 90;  % Conversion Efficiency for Regulation, %

% Worst Case
batsp.eff_tmp = 90; % Efficiency for Charging due to Temperature of PV Cell, % 
batsp.eff_id = 90;  % Efficiency for Charging due to Inherent Degradation, %
batsp.eff_bcr = 85; % Conversion Efficiency for Charging Battery, %
batsp.eff_pcm = 90; % Conversion Efficiency for Regulation, %

% Slightly Good Case
% batsp.eff_tmp = 90; % Efficiency for Charging due to Temperature of PV Cell, % 
% batsp.eff_id = 90;  % Efficiency for Charging due to Inherent Degradation, %
% batsp.eff_bcr = 95; % Conversion Efficiency for Charging Battery, %
% batsp.eff_pcm = 95; % Conversion Efficiency for Regulation, %

% Various Efficiency for each channel
% batsp.eff_pcm_3V3 = 88;
% batsp.eff_pcm_5V = 90;
% batsp.eff_pcm_12V = 94;
% batsp.eff_pcm_18V = 95;

%%
tmp_fldnames = string(fieldnames(batsp));
batsp.info.fieldnames = tmp_fldnames(2:end);

if strlength(batsp.info.satname)
	batsp.info.tag = "batsp_" + batsp.info.satname + "_";
else
	batsp.info.tag = "batsp_" + "NoName_";
end
batsp.info.tag = batsp.info.tag + "fldnum" + string(length(batsp.info.fieldnames)) + "_";
batsp.info.tag = batsp.info.tag + replace(replace(string(batsp.info.timestamp),":","_")," ","_");

end

save(filename_batsp,'batsp');
