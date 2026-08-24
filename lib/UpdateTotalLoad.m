function scn_name = UpdateTotalLoad(scn_name)

tmp_fields = fieldnames(scn_name.eload);
tmp_sum_arr = zeros(scn_name.info.len,1);

for i = 1:size(tmp_fields,1)
	tmp_eload = scn_name.eload.(tmp_fields{i});
	if ~isempty(tmp_eload)
	tmp_sum_arr = tmp_sum_arr + tmp_eload;
	end	
end

scn_name.info.eload_total = tmp_sum_arr;