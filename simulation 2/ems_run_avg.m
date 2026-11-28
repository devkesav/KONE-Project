function k = ems_run_avg(mode,TL,dirn,V0,agent)
% Same trip in the averaged model
env=EMSAveragedEnv; env.Mode=mode; env.Fixed=[TL dirn V0]; ob=reset(env); done=false; R=0;
while ~done
  a=0; if mode==2, a=getAction(agent,{ob}); a=a{1}; end
  [ob,r,done]=step(env,a); R=R+r;
end
k=env.Log; k.reward=R; k.dEsc=0.6*(k.Vend^2-k.V0^2); k.NetCost=k.Egrid-0.9*k.dEsc;
end
