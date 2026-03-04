% @TUM/ITR .10.2025
function FESOFF()
global G
writeline(G.deviceFES,"stim off");
G.FESOnFlg=0;
G.ActiveFES=0;
end