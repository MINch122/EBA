project_root = fileparts(fileparts(mfilename('fullpath')));
addpath(genpath(project_root));
test_cares_mission_schedule();
fprintf('All CARES mission-mode unit tests passed.\n');
