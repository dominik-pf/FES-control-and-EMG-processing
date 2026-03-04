% @TUM/ITR .10.2025
function FES=FEScommand(FES)
global G

if G.FESOnFlg==0
    FESON(FES.name);
end

Valueamp=FES.Ampdef*FES.Amp;
Valuewidth=FES.Widthdef*FES.Width;

%%%%%%%%%%change%%%%%%%%%%%%%%%%
if FES.Amp==0
    Valueamp=Valueamp+0.1;
end
%%%%%%%%%%change%%%%%%%%%%%%%%%%
% cmd=sprintf("velec  12  *name Elbow *pads 1=C,2=A,3=C,4=C, *amp 1=%0.1f,3=%0.1f,4=%0.1f, *width 1=300,3=300,4=300, *selected 1",Value);

cmd=sprintf(FES.controlstr,[Valueamp;Valuewidth;FES.Selected]);
%%%%%%%%%%change%%%%%%%%%%%%%%%%
writeline(G.deviceFES,cmd);
%         readline(G.deviceFES)

end

