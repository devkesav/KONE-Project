function p = ems_profile(TL,dirn,dt)
% Motor-side load profile (averaged) for one 16 s trip
t=(0:dt:16)'; tau=min(max(t-0.5,0),15);
ref=dirn*interp1([0 0.2 2.25 12.2 14.25 15],[0 0 10 10 0 0],tau);
a=exp(-dt/0.3); wref=filter(1-a,[1 -a],ref);
wm=wref; Tload=min(TL,2*TL*max(t-0.65,0));
Te=(Tload+0.5*wm+26.5*[0;diff(wm)]/dt).*(t>=0.65);
Pe=Te.*wm+0.75*(Te/9.36).^2;
b=exp(-dt/0.02); p.t=t; p.wref=wref; p.wm=wm; p.Te=Te; p.Pelec=filter(1-b,[1 -b],Pe);
end
