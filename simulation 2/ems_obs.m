function o = ems_obs(Vdc,Vsc,Isc,Pelec,wm,wref,Te,aprev) %#codegen
o = [(Vdc-600)/50; (Vsc-220)/70; Isc/15; Pelec/5000; wm/10; wref/10; Te/400; aprev];
end
