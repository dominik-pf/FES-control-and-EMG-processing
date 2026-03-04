% @TUM/ITR .10.2025
function FESON(name)
global G
writeline(G.deviceFES,sprintf("stim %s",name));%start continous stimulation
readline(G.deviceFES)
G.FESOnFlg=1;
end