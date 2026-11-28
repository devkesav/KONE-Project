function k = ems_metrics(o)
% Energy metrics from a switching-model run, counted from t = 1 s
g=@(n) o.get(n);
e=@(n) trapz(g(n).Time(g(n).Time>=1),max(squeeze(g(n).Data(g(n).Time>=1)),0));
k.Egrid=e('Pgrid_log');
V=squeeze(g('Vdc_log').Data); t=g('Vdc_log').Time; on=false; st=false(size(V));
for i=1:numel(V), if V(i)>=650, on=true; elseif V(i)<=625, on=false; end, st(i)=on; end
q=t>=1; k.Ebrake=trapz(t(q),V(q).^2/47.*st(q));
I=g('Isc_log'); i=squeeze(I.Data); qi=I.Time>=1; k.Eloss=1.9*trapz(I.Time(qi),i(qi).^2); k.Ipk=max(abs(i(qi)));
S=g('Vsc_log'); v=squeeze(S.Data); v1=interp1(S.Time,v,1);
k.V1=v1; k.Vend=v(end); k.Vmax=max(v(S.Time>=1)); k.Vmin=min(v(S.Time>=1));
k.dEsc=0.6*(v(end)^2-v1^2);
k.VdcMax=max(V(q)); k.VdcMin=min(V(q));
k.NetCost=k.Egrid-0.9*k.dEsc;   % grid energy minus 90% credit for stored energy
end
