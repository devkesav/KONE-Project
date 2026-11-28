function r = ems_reward(Egrid,Ebrake,Eloss,dEsc,vdev,da) %#codegen
% Energies in J over one 0.1 s agent step. Stored energy is credited at 90%.
r = -(Egrid + Ebrake + Eloss - 0.9*dEsc)/500 - 0.02*vdev - 0.02*da^2;
end
