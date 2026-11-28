function varargout = run_elevator()
%RUN_ELEVATOR  Car operating panel for the regenerative elevator model.
%  Type run_elevator (or press Run). Pick floors, e.g. 1,3,4, then press START.
%  A trip always starts and ends at floor 1; missing ends are added automatically.

nFloors = 5;      % number of landings
floorH  = 3;      % floor height in metres (at least 2.1)
mdl  = 'ThreephaseOf_elevator_RL';
here = fileparts(mfilename('fullpath'));  addpath(here);
busy = false;  stopRequested = false;

% ---------------- panel ----------------
fig = uifigure('Name','Elevator Car Operating Panel','Position',[100 80 900 600], ...
    'CloseRequestFcn',@onClose);
g = uigridlayout(fig,[1 2]);  g.ColumnWidth = {430,'1x'};
c = uigridlayout(g,[7 1]);    c.RowHeight = {70,55,32,64,45,50,'1x'};  c.Padding = [0 0 0 0];
disp1 = uilabel(c,'Text','FLOOR 1','FontSize',38,'FontWeight','bold', ...
    'HorizontalAlignment','center','BackgroundColor',[0.08 0.08 0.08],'FontColor',[1 0.65 0]);
fb = uigridlayout(c,[1 nFloors]);  fb.Padding = [0 0 0 0];
floorBtn = gobjects(1,nFloors);
for f = 1:nFloors
    floorBtn(f) = uibutton(fb,'Text',num2str(f),'FontSize',20,'FontWeight','bold', ...
        'Tag',sprintf('floor%d',f),'ButtonPushedFcn',@(~,~) pressFloor(f));
end
seqBox = uieditfield(c,'text','Placeholder','Floor sequence, e.g. 1,3,4','FontSize',16,'Tag','seq');
opt = uigridlayout(c,[2 3]);  opt.Padding = [0 0 0 0];  opt.RowHeight = {20,'1x'};
uilabel(opt,'Text','Passengers (0-9)');
uilabel(opt,'Text','Controller');
uilabel(opt,'Text','Supercap start (V)');
pax  = uispinner(opt,'Limits',[0 9],'Value',8,'Step',1,'RoundFractionalValues','on','Tag','pax');
ctrl = uidropdown(opt,'Items',{'Rule','RL agent','No storage'},'ItemsData',[1 2 0],'Value',1,'Tag','mode');
vsc  = uispinner(opt,'Limits',[150 285],'Value',220,'Step',5,'Tag','vsc');
bg = uigridlayout(c,[1 3]);  bg.Padding = [0 0 0 0];
clearBtn = uibutton(bg,'Text','CLEAR','Tag','clear','ButtonPushedFcn',@(~,~) clearSeq());
startBtn = uibutton(bg,'Text','START','FontWeight','bold','BackgroundColor',[0.2 0.65 0.3], ...
    'FontColor','w','Tag','start','ButtonPushedFcn',@(~,~) startTrip());
stopBtn  = uibutton(bg,'Text','STOP (after leg)','Enable','off','Tag','stop', ...
    'ButtonPushedFcn',@(~,~) requestStop());
msg = uilabel(c,'Text','Select floors and press START.','WordWrap','on','Tag','msg');
logBox = uitextarea(c,'Editable','off','Value',{''},'Tag','log','FontName','Monospaced');

ax = uiaxes(g);  hold(ax,'on');  title(ax,'Lift shaft');  ylabel(ax,'Height (m)');
ax.XLim = [0 1];  ax.XTick = [];  ax.YLim = [-0.3 nFloors*floorH];
ax.YTick = (0:nFloors-1)*floorH;
for f = 1:nFloors
    yline(ax,(f-1)*floorH,':');  text(ax,0.05,(f-1)*floorH+0.5,sprintf('Floor %d',f));
end
car = rectangle(ax,'Position',[0.35 0 0.3 0.8*floorH],'FaceColor',[0.25 0.5 0.85]);
if nargout, varargout{1} = fig; end

% ---------------- callbacks ----------------
    function pressFloor(f)
        s = strtrim(seqBox.Value);
        if isempty(s), seqBox.Value = num2str(f); else, seqBox.Value = sprintf('%s,%d',s,f); end
    end
    function clearSeq()
        seqBox.Value = '';  msg.Text = 'Select floors and press START.';  logBox.Value = {''};
    end
    function requestStop()
        stopRequested = true;  msg.Text = 'Stop requested: the car stops after this leg.';
    end
    function onClose(~,~)
        stopRequested = true;  delete(fig);
    end
    function say(line)
        old = logBox.Value;  if isscalar(old) && isempty(old{1}), old = {}; end
        logBox.Value = [old(:); {line}];  scroll(logBox,'bottom');
    end
    function setBusy(on)
        busy = on;
        state = matlab.lang.OnOffSwitchState(~on);
        set([floorBtn startBtn clearBtn],'Enable',state);
        set([seqBox pax ctrl vsc],'Enable',state);
        stopBtn.Enable = matlab.lang.OnOffSwitchState(on);
    end

    function startTrip()
        if busy, return, end
        [seq,note,err] = fixSequence(seqBox.Value,nFloors);
        if ~isempty(err), msg.Text = err;  uialert(fig,err,'Check the floors'); return, end
        route = char(strjoin(string(seq),' -> '));
        seqBox.Value = char(strjoin(string(seq),','));
        msg.Text = strtrim([note ' Route: ' route]);
        setBusy(true);  stopRequested = false;  logBox.Value = {''};
        say(['Route: ' route]);  car.Position(2) = 0;  disp1.Text = 'FLOOR 1';
        try
            msg.Text = [msg.Text '  | Preparing the model...'];  drawnow
            prepareModel();
            N = round(pax.Value);  mode = ctrl.Value;  V = vsc.Value;
            TL = (68*N - 283)/1.0194;   % load torque from the model's own mass formula
            results = table();
            for i = 1:numel(seq)-1
                if ~isvalid(fig) || stopRequested, break, end
                from = seq(i);  to = seq(i+1);
                msg.Text = sprintf('Leg %d of %d: floor %d to %d - simulating, please wait...', ...
                    i,numel(seq)-1,from,to);  drawnow
                [k,tx,x,Vnext] = runLeg(from,to,TL,mode,V);
                if ~isvalid(fig), return, end
                animate(from,to,tx,x);
                if ~isvalid(fig), return, end
                errCm = 100*(x(end) - (to-from)*floorH);
                say(sprintf('%d->%d  grid %6.1f kJ  brake %5.1f kJ  SC %3.0f->%3.0f V  stop error %+.0f cm', ...
                    from,to,k.Egrid/1000,k.Ebrake/1000,V,Vnext,errCm));
                results = [results; table(from,to,N,mode,k.Egrid,k.Ebrake,V,Vnext,errCm, ...
                    'VariableNames',{'From','To','Passengers','Mode','Grid_J','Brake_J', ...
                    'Vsc_start','Vsc_end','StopError_cm'})]; %#ok<AGROW>
                V = Vnext;
            end
            if isvalid(fig) && ~isempty(results)
                say(sprintf('TOTAL grid %.1f kJ, brake %.1f kJ, supercap %.0f -> %.0f V', ...
                    sum(results.Grid_J)/1000,sum(results.Brake_J)/1000,results.Vsc_start(1),V));
                assignin('base','elevatorTrip',results);
                if stopRequested, msg.Text = 'Trip stopped.'; else, msg.Text = 'Trip complete: car is back at floor 1.'; end
            end
        catch e
            if isvalid(fig), msg.Text = ['Error: ' e.message];  say(getReport(e,'basic','hyperlinks','off')); end
        end
        if isvalid(fig), setBusy(false); end
    end

% ---------------- simulation ----------------
    function prepareModel()
        if ~bdIsLoaded(mdl), load_system(fullfile(here,[mdl '.slx'])); end
        ems_load_agent;
        % the supercapacitor block needs one diagram update after loading
        w = warning('off','all');  restore = onCleanup(@() warning(w));
        set_param(mdl,'SimulationCommand','update');
    end
    function [k,t,x,Vnext] = runLeg(from,to,TL,mode,V0)
        d  = abs(to-from)*floorH;            % distance at 1 m/s rated speed
        te = 2.25 + d - 2.05;                % end of cruise
        bp = [0 0.2 2.25 te te+2.05 te+2.8];
        in = Simulink.SimulationInput(mdl);
        in = in.setModelParameter('StopTime',num2str(bp(end)+1,8),'ReturnWorkspaceOutputs','on');
        in = in.setVariable('ems_mode',mode,'Workspace',mdl);
        in = in.setVariable('scn_TL',TL,'Workspace',mdl);
        in = in.setVariable('scn_dir',sign(to-from),'Workspace',mdl);
        in = in.setVariable('scn_Vsc0',V0,'Workspace',mdl);
        in = in.setBlockParameter([mdl '/1-D Lookup Table'],'BreakpointsForDimension1',mat2str(bp,8));
        in = in.setBlockParameter([mdl '/Saturation'],'UpperLimit',num2str(bp(end),8));
        in = in.setBlockParameter([mdl '/Saturation1'],'LowerLimit','min(0,scn_TL)');
        in = in.setBlockParameter([mdl '/Saturation1'],'UpperLimit','max(0,scn_TL)');
        o = sim(in);
        k = ems_metrics(o);
        X = o.get('xcar_log');  t = X.Time;  x = squeeze(X.Data);
        S = o.get('Vsc_log');   I = o.get('Isc_log');
        Vnext = S.Data(end) - 0.9*I.Data(end);   % remove the internal-resistance drop
    end
    function animate(from,to,t,x)
        if to > from, arrow = char(9650); else, arrow = char(9660); end
        for tf = linspace(t(1),t(end),80)
            if ~isvalid(fig), return, end
            h = (from-1)*floorH + interp1(t,x,tf);
            car.Position(2) = h;
            disp1.Text = sprintf('%s  FLOOR %d',arrow,min(max(round(h/floorH)+1,1),nFloors));
            drawnow;  pause(0.04)
        end
        car.Position(2) = (to-1)*floorH;  disp1.Text = sprintf('FLOOR %d',to);
    end
end

function [seq,note,err] = fixSequence(txt,nFloors)
% Parse the operator's floors and force the trip to start and end at floor 1
seq = [];  note = '';  err = '';
parts = regexp(strrep(char(txt),'->',','),'[,;\s]+','split');
parts = parts(~cellfun(@isempty,parts));
if isempty(parts), err = 'Enter at least one floor, for example 1,3,4.'; return, end
v = str2double(parts);
bad = isnan(v) | v~=round(v) | v<1 | v>nFloors;
if any(bad), err = sprintf('Invalid floor: %s. Use whole numbers 1 to %d.',strjoin(parts(bad),', '),nFloors); return, end
fixes = {};
keep = [true diff(v)~=0];
if ~all(keep), v = v(keep);  fixes{end+1} = 'removed repeated floor'; end
if v(1)~=1,   v = [1 v];  fixes{end+1} = 'added floor 1 at the start'; end
if v(end)~=1, v = [v 1];  fixes{end+1} = 'added floor 1 at the end'; end
if numel(v)<2, err = 'The car is already at floor 1. Choose another floor.'; return, end
seq = v;
if ~isempty(fixes), note = ['Auto-fixed: ' strjoin(fixes,', ') '.']; end
end
