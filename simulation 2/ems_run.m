function k = ems_run(mode,TL,dirn,V0)
% One 16 s trip in the switching model. mode: 0 none, 1 rule, 2 RL
m='ThreephaseOf_elevator_RL'; load_system(m); ems_load_agent;
in=Simulink.SimulationInput(m); in=in.setModelParameter('ReturnWorkspaceOutputs','on');
in=in.setVariable('ems_mode',mode,'Workspace',m); in=in.setVariable('scn_TL',TL,'Workspace',m);
in=in.setVariable('scn_dir',dirn,'Workspace',m); in=in.setVariable('scn_Vsc0',V0,'Workspace',m);
o=sim(in); k=ems_metrics(o); k.mode=mode; k.TL=TL; k.dirn=dirn; k.V0=V0;
k.t=(1:0.01:16)'; n={'Pelec','Pgrid','Vsc','Isc','Vdc'}; for j=1:5, S=o.get([n{j} '_log']); k.(n{j})=interp1(S.Time,squeeze(S.Data),k.t,'linear','extrap'); end
end
