function ems_load_agent()
% Load the trained agent saved next to this file (works from any current folder)
f=fullfile(fileparts(mfilename('fullpath')),'ems_agent.mat');
if isfile(f)
    S=load(f,'emsAgent'); assignin('base','emsAgent',S.emsAgent);
else
    warning('ems:noAgent','ems_agent.mat not found - using an UNTRAINED agent.');
    assignin('base','emsAgent',ems_new_agent());
end
end
