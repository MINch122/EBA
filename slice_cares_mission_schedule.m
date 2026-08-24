function sliced = slice_cares_mission_schedule(mission, valid_length)
%SLICE_CARES_MISSION_SCHEDULE Limit vector fields to a valid simulation prefix.

validateattributes(valid_length, {'numeric'}, {'scalar','integer','positive'});
sliced = mission;
field_names = fieldnames(mission);
full_length = numel(mission.phase_code);
assert(valid_length <= full_length, 'CARES:MissionSchedule', ...
	'Valid mission length exceeds the full schedule length.');

for k = 1:numel(field_names)
	name = field_names{k};
	value = mission.(name);
	if (isnumeric(value) || islogical(value)) && isvector(value) && ...
			numel(value) == full_length
		sliced.(name) = value(1:valid_length);
	end
end
end
