% @TUM/ITR .02.2026
writeline(G.deviceFES,"stim off");

IPv4_EMG = " "; % add IP of device for EMG recording
local_port_uEMG = 5935; % synchronize ports on all devices
local_port_uFES = 6989; % synchronize ports on all devices

udp_emg = udpport("IPV4","LocalPort",local_port_uFES);

str = sprintf('{"Type":%d,"SC_Instruction_Flag":%d}', 11, 4);  %  stop EMG recording
write(udp_emg,str,"char",IPv4_EMG,local_port_uEMG);

clear udp_emg


clear udp_webcam
        % Read Configurations from config file
        fileName = 'WebCameraAppConfig.json'; % filename in JSON extension
        fid = fopen(fileName); % Opening the file
        raw = fread(fid,inf); % Reading the contents
        strWC = char(raw'); % Transformation
        fclose(fid); % Closing the file
        ConfigWC = jsondecode(strWC);
    ip_read_WC = ConfigWC.Read.IP;
    port_read_WC = ConfigWC.Read.Port;
    udp_webcam = udpport('IPV4', "LocalPort", port_read_WC);
    
    dt = datetime('now', 'TimeZone', 'local');
    unixTime=posixtime(dt);

    udp_msg = sprintf('{"Type":11,"SC_Instruction_Flag":4}');
    write(udp_webcam,udp_msg,"char",ip_read_WC,port_read_WC);
clear udp_webcam