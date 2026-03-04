% @TUM/ITR .10.2025
function [FES,FES1,FES2]=FESControl(FES,FES1,FES2)
global G

% FES1.Selected=0;
% FES1=FEScommand(FES1);
if FES.Amp>=0
    if G.ActiveFES==2
        FES2.Selected=0;
        FES2=FEScommand(FES2);
    end
    % FESON(FES1.name);
    FES1.Amp=FES.Amp;
    FES1.Width=300;
    FES1.Selected=1;
    FES1=FEScommand(FES1);
    G.ActiveFES=1;
else
    if G.ActiveFES==1
        FES1.Selected=0;
        FES1=FEScommand(FES1);
    end
    % FESON(FES2.name);
    FES2.Amp=0;
    FES2.Width=300;
    FES2.Selected=1;
    FES2=FEScommand(FES2);

    FES2.Selected=0;
    FES2=FEScommand(FES2);
    G.ActiveFES=2;
end


end

