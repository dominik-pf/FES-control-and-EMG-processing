% @TUM/ITR .10.2025
function NEMGInitCpp(name,NEMG)
%% set data files and paths
if ~exist('cfg\','dir') % create data folder
    mkdir('cfg\')
end
FNEMG=fopen('cfg\config.json' ,'w');
fprintf(FNEMG, '{\n"nb_channels": %d,\n"RecordSignals": 1,\n"saveFile": "NEMGdata\\\\%s",\n"streamSignals": 1,\n"serverIP": "localhost",\n"port": 10353\n}',NEMG.NoCh,NEMG.savedataname);

fclose(FNEMG);

filename=strcat(name,' &');
% filename=strcat(name);
system(filename);
end