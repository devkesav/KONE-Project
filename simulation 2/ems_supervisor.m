function [Icmd,enChg,enDis,s] = ems_supervisor(s,t,mode,Vdc,Vsc,Pelec,chgRelay,Ipi,a) %#codegen
% Safety supervisor shared by Simulink and the averaged model. mode: 0 none, 1 rule, 2 RL
if Vsc>=290, s.full=true; elseif Vsc<=288, s.full=false; end
if Vsc<=150, s.empty=true; elseif Vsc>=153, s.empty=false; end
if Vdc<595, s.disOK=true; elseif Vdc>610, s.disOK=false; end
Icmd=0; enChg=false; enDis=false; req=0;
if t<1.0 || mode==0, return, end
surplus = chgRelay>0.5;
% Regen capture always belongs to the DC-link PI loop; the agent decides discharge only
if surplus
    req=Ipi;
elseif mode==1
    if Pelec>500, req=-6; end                  % rule: full discharge under load
else
    req=-3*(min(max(a,-1),1)+1);               % RL: a in [-1,1] -> 0 to 6 A discharge
end
if req>0 && surplus && ~s.full
    Icmd=min([req, 15, 5*max(0,290-Vsc)]); enChg=true;
elseif req<0 && ~surplus && s.disOK && ~s.empty && Pelec>300
    Icmd=-min([-req, 6, 0.8*Pelec/max(Vsc,100)]); enDis=true;   % never exceed 80% of demand
end
end
