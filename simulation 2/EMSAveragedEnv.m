classdef EMSAveragedEnv < rl.env.MATLABEnvironment
% Fast averaged model of the DC link, supercapacitor and grid for agent training
    properties
        dt=0.01; Ts=0.1; Mode=2; Fixed=[];   % Fixed = [TL dirn Vsc0] or [] for random
        p; k; Vc; sup; aprev; I; Log
    end
    methods
        function this = EMSAveragedEnv()
            oi=rlNumericSpec([8 1]); oi.Name='obs';
            ai=rlNumericSpec([1 1],'LowerLimit',-1,'UpperLimit',1); ai.Name='act';
            this@rl.env.MATLABEnvironment(oi,ai);
        end
        function o = reset(this)
            if isempty(this.Fixed)
                TL=100+240*rand; dirn=sign(rand-0.5); V0=170+100*rand;
            else
                TL=this.Fixed(1); dirn=this.Fixed(2); V0=this.Fixed(3);
            end
            this.p=ems_profile(TL,dirn,this.dt); this.Vc=V0; this.aprev=0; this.I=0;
            this.sup=struct('full',false,'empty',false,'disOK',true);
            this.Log=struct('Egrid',0,'Ebrake',0,'Eloss',0,'V0',V0,'Vend',V0,'Vmax',V0,'Vmin',V0);
            this.k=round(1.0/this.dt)+1;
            o=this.observe();
        end
        function [o,r,done,info] = step(this,a)
            info=[]; a=min(max(double(a(1)),-1),1);
            n=round(this.Ts/this.dt); Eg=0; Eb=0; El=0; dE=0; vd=0;
            for j=1:n
                [Pg,Pb,Vdc,I]=this.plant(a);
                Vt=this.Vc+0.9*I;
                Eg=Eg+Pg*this.dt; Eb=Eb+Pb*this.dt; El=El+1.9*I^2*this.dt; dE=dE+Vt*I*this.dt;
                vd=vd+(max(0,Vdc-640)+max(0,520-Vdc))/n;
                g=1; if I>0, g=0.9; end   % charging efficiency fitted to the switching model
                this.Vc=this.Vc+g*I*this.dt/1.2; this.I=I; this.k=this.k+1;
                this.Log.Vmax=max(this.Log.Vmax,this.Vc); this.Log.Vmin=min(this.Log.Vmin,this.Vc);
            end
            r=ems_reward(Eg,Eb,El,dE,vd/10,a-this.aprev); this.aprev=a;
            this.Log.Egrid=this.Log.Egrid+Eg; this.Log.Ebrake=this.Log.Ebrake+Eb;
            this.Log.Eloss=this.Log.Eloss+El; this.Log.Vend=this.Vc+0.9*this.I;
            done=this.k+n-1>numel(this.p.t); o=this.observe();
        end
    end
    methods (Access=private)
        function [Pg,Pb,Vdc,I] = plant(this,a)
            i=min(this.k,numel(this.p.t)); Pe=this.p.Pelec(i); V=this.Vc; R=1.9;
            S=max(-Pe,0); surplus=S>0;
            Ipi=min(15,(-V+sqrt(V^2+4*R*S))/(2*R));
            if surplus, Vdc=600; else, Vdc=587-0.0083*max(Pe,0); end
            [Icmd,enC,enD,this.sup]=ems_supervisor(this.sup,this.p.t(i),this.Mode,Vdc,V,Pe,surplus,Ipi,a);
            I=0; if enC, I=min(Ipi,5*max(0,290-V)); elseif enD, I=0.95*Icmd; end
            Pb=0; Pg=0;
            if surplus
                Pb=max(0,S-(V*I+R*I^2)); if Pb>50, Vdc=640; end
            else
                Pg=max(0,Pe-(V*(-I)-R*I^2));  Vdc=587-0.0083*Pg;
            end
        end
        function o = observe(this)
            i=min(this.k,numel(this.p.t)); Pe=this.p.Pelec(i);
            if Pe<0, Vdc=600; else, Vdc=587-0.0083*max(0,Pe+this.Vc*this.I); end
            o=ems_obs(Vdc,this.Vc+0.9*this.I,this.I,Pe,this.p.wm(i),this.p.wref(i),this.p.Te(i),this.aprev);
        end
    end
end
