cd(fileparts(mfilename('fullpath')));
m='ThreephaseOf_elevator_RL'; load_system(m); E=[m '/EMS'];
add_block('built-in/Subsystem',E,'Position',[2450 950 2650 1350]);
in={'t','mode','Vdc','Vsc','Isc','Pelec','wm','wref','Te','Pgrid','Pbrake','chgRelay','Ipi'};
for i=1:numel(in)
  y=40*i; add_block('built-in/Inport',[E '/' in{i}],'Position',[30 y 60 y+14]);
  add_block('simulink/Discrete/Zero-Order Hold',[E '/zoh_' in{i}],'SampleTime','1e-4','Position',[100 y-5 130 y+20]);
  add_block('simulink/Discrete/Unit Delay',[E '/d_' in{i}],'SampleTime','1e-4','Position',[160 y-5 190 y+20]);
  add_line(E,[in{i} '/1'],['zoh_' in{i} '/1']); add_line(E,['zoh_' in{i} '/1'],['d_' in{i} '/1']);
end
load_system('rllib');
add_block('rllib/RL Agent',[E '/RL Agent'],'Agent','emsAgent','Position',[800 400 900 480]);
add_block('simulink/User-Defined Functions/MATLAB Function',[E '/Supervisor'],'Position',[450 40 580 280]);
add_block('simulink/User-Defined Functions/MATLAB Function',[E '/ObsReward'],'Position',[450 320 580 600]);
S=sfroot; c=S.find('-isa','Stateflow.EMChart','Path',[E '/Supervisor']);
c.Script=sprintf(['function [Icmd,Ineg,enChg,enDis,chgOff,disOff] = fcn(t,mode,Vdc,Vsc,Pelec,chgRelay,Ipi,a)\n' ...
 'persistent s\nif isempty(s), s=struct(''full'',false,''empty'',false,''disOK'',true); end\n' ...
 '[Icmd,c,d,s]=ems_supervisor(s,t,mode,Vdc,Vsc,Pelec,double(chgRelay),Ipi,a);\n' ...
 'Ineg=min(Icmd,0); enChg=double(c); enDis=double(d); chgOff=1-enChg; disOff=1-enDis;\nend\n']);
c.ChartUpdate='DISCRETE'; c.SampleTime='1e-4';
c2=S.find('-isa','Stateflow.EMChart','Path',[E '/ObsReward']);
c2.Script=sprintf(['function [obs,r,done] = fcn(t,Vdc,Vsc,Isc,Pelec,wm,wref,Te,Pg,Pb,a)\n' ...
 'persistent n Eg Eb El dE vd ap rh\nif isempty(n), n=0; Eg=0; Eb=0; El=0; dE=0; vd=0; ap=0; rh=0; end\n' ...
 'dt=1e-4;\nif t>=1.0\n  Eg=Eg+Pg*dt; Eb=Eb+Pb*dt; El=El+1.9*Isc^2*dt; dE=dE+Vsc*Isc*dt;\n  vd=vd+(max(0,Vdc-640)+max(0,520-Vdc))/1000; n=n+1;\nend\n' ...
 'if n>=1000\n  rh=ems_reward(Eg,Eb,El,dE,vd/10,a-ap); ap=a; n=0; Eg=0; Eb=0; El=0; dE=0; vd=0;\nend\n' ...
 'obs=ems_obs(Vdc,Vsc,Isc,Pelec,wm,wref,Te,a); r=rh; done=false;\nend\n']);
c2.ChartUpdate='DISCRETE'; c2.SampleTime='1e-4';
o=c2.find('-isa','Stateflow.Data','Name','obs'); o.Props.Array.Size='[8 1]';
add_block('simulink/Discrete/Unit Delay',[E '/d_act'],'SampleTime','0.1','Position',[950 520 980 545]);
add_block('simulink/Discrete/Zero-Order Hold',[E '/zoh_act'],'SampleTime','1e-4','Position',[950 430 980 455]);
add_block('simulink/Discrete/Zero-Order Hold',[E '/zoh_actd'],'SampleTime','1e-4','Position',[1020 520 1050 545]);
ln=@(a,b) add_line(E,a,b,'autorouting','on');
sv={'t','mode','Vdc','Vsc','Pelec','chgRelay','Ipi'};
for i=1:numel(sv), ln(['d_' sv{i} '/1'],sprintf('Supervisor/%d',i)); end
ln('zoh_act/1','Supervisor/8');
ov={'t','Vdc','Vsc','Isc','Pelec','wm','wref','Te','Pgrid','Pbrake'};
for i=1:numel(ov), ln(['d_' ov{i} '/1'],sprintf('ObsReward/%d',i)); end
ln('ObsReward/1','RL Agent/1'); ln('ObsReward/2','RL Agent/2'); ln('ObsReward/3','RL Agent/3');
ln('RL Agent/1','zoh_act/1'); ln('RL Agent/1','d_act/1'); ln('d_act/1','zoh_actd/1'); ln('zoh_actd/1','ObsReward/11');
out={'Icmd','Ineg','enChg','enDis','chgOff','disOff'};
for i=1:6, add_block('built-in/Outport',[E '/' out{i}],'Position',[700 40*i 730 40*i+14]); ln(sprintf('Supervisor/%d',i),[out{i} '/1']); end
% top level wiring
cut=@(blk,i) delete_line(get_param(subsref(get_param([m '/' blk],'PortHandles'),substruct('.','Inport','()',{i})),'Line'));
cut('Saturation2',1); cut('Product5',2); cut('Sum2',2); cut('Err_gate',2); cut('Product7',2);
cut('EN_prod',1); cut('EN_prod',2); cut('Gain6',1); cut('Relay_S2',1);
delete_block([m '/Step']); delete_block([m '/EN_prod']); delete_block([m '/Gain6']); delete_block([m '/Relay_S2']); delete_block([m '/From3']);
delete_block([m '/From17']); delete_line(get_param(subsref(get_param([m '/Logical Operator'],'PortHandles'),substruct('.','Inport','()',{1})),'Line')); delete_block([m '/From18']);
dl=find_system(m,'FindAll','on','SearchDepth',1,'Type','line','Connected','off'); for h=dl', try, delete_line(h); catch, end, end
set_param([m '/Discrete PID Controller'],'ExternalReset','level');
for p={'Discrete PID Controller','Discrete PID Controller1'}, set_param([m '/' p{1}],'LimitOutput','on','UpperSaturationLimit','0.9','LowerSaturationLimit','0','AntiWindupMode','clamping'); end
set_param([m '/PI_v'],'LimitOutput','on','UpperSaturationLimit','15','LowerSaturationLimit','0','AntiWindupMode','clamping');
add_block('built-in/Clock',[m '/EMS_clock'],'Position',[2300 960 2320 980]);
add_block('built-in/Constant',[m '/EMS_mode'],'Value','ems_mode','Position',[2300 990 2340 1010]);
tags={'Vdc','V_Sc','','','wm','speed_ref','Te','P_grid','P_brake'}; names=in(3:11);
add_line(m,'EMS_clock/1','EMS/1','autorouting','on'); add_line(m,'EMS_mode/1','EMS/2','autorouting','on');
for i=1:9
  if ~isempty(tags{i}), b=['EMS_from_' names{i}]; add_block('built-in/From',[m '/' b],'GotoTag',tags{i},'Position',[2300 990+30*i 2350 1010+30*i]); add_line(m,[b '/1'],sprintf('EMS/%d',i+2),'autorouting','on'); end
end
add_line(m,'Discrete Transfer Fcn5/1','EMS/5','autorouting','on');
add_line(m,'Discrete Transfer Fcn2/1','EMS/6','autorouting','on');
add_line(m,'Relay_S1/1','EMS/12','autorouting','on'); add_line(m,'PI_v/1','EMS/13','autorouting','on');
add_block('simulink/Discontinuities/Saturation',[m '/Sat_Idis'],'UpperLimit','0','LowerLimit','-6','Position',[2700 1000 2730 1030]);
al=@(a,b) add_line(m,a,b,'autorouting','on');
al('EMS/1','Saturation2/1'); al('EMS/2','Sat_Idis/1'); al('Sat_Idis/1','Sum2/2');
al('EMS/3','Product5/2'); al('EMS/4','Err_gate/2'); al('EMS/4','Product7/2');
delete_line(get_param(subsref(get_param([m '/Discrete PID Controller1'],'PortHandles'),substruct('.','Inport','()',{2})),'Line')); delete_block([m '/Logical Operator']); al('EMS/5','Discrete PID Controller1/2');
al('EMS/6','Discrete PID Controller/2');
set_param(m,'InitFcn','addpath(fileparts(get_param(''ThreephaseOf_elevator_RL'',''FileName''))); if ~exist(''emsAgent'',''var''), ems_load_agent; end');
set_param(m,'PostLoadFcn','addpath(fileparts(get_param(''ThreephaseOf_elevator_RL'',''FileName''))); if ~exist(''emsAgent'',''var''), ems_load_agent; end; set_param(''ThreephaseOf_elevator_RL'',''SimulationCommand'',''update'');');
save_system(m); disp('EMS built')
