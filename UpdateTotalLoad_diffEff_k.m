function scn_name = UpdateTotalLoad_diffEff_k(scn_name,bat,k)

tmp_fields = fieldnames(scn_name.eload);
% tmp_sum_arr = zeros(scn_name.info.len,1);
tmp_sum_arr = 0;

for i = 1:size(tmp_fields,1)
	tmp_eload = scn_name.eload.(tmp_fields{i});
	if ~isempty(tmp_eload)
		switch scn_name.info.voltage_kind.(tmp_fields{i})
			case 0
				tmp_eff_pcm = 99;
			case 1
				tmp_eff_pcm = bat.eff_pcm_3V3;
			case 2
				tmp_eff_pcm = bat.eff_pcm_5V;
			case 3
				tmp_eff_pcm = bat.eff_pcm_12V;
			case 4
				tmp_eff_pcm = bat.eff_pcm_18V;

		end
		tmp_sum_arr = tmp_sum_arr + scn_name.eload.(tmp_fields{i})(k) /tmp_eff_pcm *100;
	end
end

scn_name.info.eload_total(k) = tmp_sum_arr;