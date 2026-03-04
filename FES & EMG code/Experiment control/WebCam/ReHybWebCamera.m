% @TUM/ITR .02.2026
function ReHybWebCamera()
warning('off', 'all');
%% WebCameraTest
clc;
clear;
close all;

% app variables
app = struct();

% Message types
app.FileHeaderMsg = 1;
app.EMGCalibMsg = 3; % (RECEIVE)
app.GameTypeAMsg = 11; % (RECEIVE/SEND)
app.GameTypeBMsg = 12; % (RECEIVE/SEND)
app.GameTypeCMsg = 13; % (RECEIVE/SEND)
app.GameTypeDMsg = 14; % (RECEIVE/SEND)
app.StatusMsg = 0;   % (SEND)
app.GestureMsg = 4;  % (SEND)
app.RGSExitMsg = 20;

% GameMsgs
app.StartGameFlag = 1;
app.PauseGameFlag = 2;
app.ResumeGameFlag = 3;
app.EndGameFlag = 4;

app.maxT = inf;

% variable
app.videoRecToggle = false;
app.gameRunning = false;

% Read Configurations from config file
fileName = '.\WebCameraAppConfig.json'; % filename in JSON extension
fid = fopen(fileName); % Opening the file
raw = fread(fid,inf); % Reading the contents
str = char(raw'); % Transformation
fclose(fid); % Closing the file

Config = jsondecode(str);

try
    ip_read = Config.Read.IP;
    port_read = Config.Read.Port;
    ip_write = Config.Write.IP;
    port_write = Config.Write.Port;
    video_rate = Config.Framerate;
    deviceid = Config.DeviceID;
catch
     fprintf("Log.Err (%s): Format error or field missing in config file\n", datetime('now', 'TimeZone', 'local'));
end


fprintf("Log.Inf (%s): Configurations:\n",char(datetime('now', 'TimeZone', 'local')));
disp(Config);

%% Set Camera Properties

% Region of interest
ROI_ref = [40 285 1405 900]; % [x y width height]

%% Connect Video
try
    camList = webcamlist;
    if isempty(camList)
        error('No webcam detected.');
    end

    cam = webcam(deviceid);
    ref_resolution = [2560 1472];
    % cam.Resolution = '640x360';
    fprintf("Log.Inf (%s): Webcam '%s' connected.\n", datetime('now', 'TimeZone', 'local'), cam.Name);
catch ME
    fprintf("Log.Err (%s): %s\n", datetime('now', 'TimeZone', 'local'), ME.message);
    if exist('EMGr','var') && ~isempty(EMGr.udp)
        clear EMGr.udp;
    end
    return;
end

%% Connect UDP

EMGw = struct();
EMGw.port = port_write;  %app.sendportEditField.Value;
EMGw.ip = ip_write; %app.receiveIPEditField.Value;

EMGr = struct();
EMGr.port = port_read;  %app.sendportEditField.Value;
EMGr.ip = ip_read; %app.receiveIPEditField.Value;
try
    EMGw.udp = udp(EMGw.ip, EMGw.port);
    fopen(EMGw.udp);
    EMGr.udp = udpport('IPV4','LocalHost',EMGr.ip,'LocalPort',EMGr.port);
    UDPConnectionFlg=1;
    pause(0.01);
catch
    fprintf("Log.Err (%s): UDP could not be connected\n", datetime('now', 'TimeZone', 'local'));
    try
        fclose(EMGw.udp);
        clear EMGr.udp;
        return;
    catch
    end
end


%% Open Video File
if ~exist("ReHybvids", "dir")
    mkdir("ReHybvids")
end

videoFileName = fullfile("ReHybvids",sprintf('TestVideoTrigger.avi',video_rate));

tic;

t0 = toc;
Counter = 0;
TimeInterval = 1 / video_rate;
while true
    t = toc;
    if t - t0 >= app.maxT
        break;
    end
    try
        n = EMGr.udp.NumBytesAvailable;
        if  n >= 4 % upd + data available
            uchar0 = read(EMGr.udp,EMGr.udp.NumBytesAvailable);
            uchar = char(uchar0);
            uvec=extractBetween(uchar,'{','}');
            uend0 = uvec{end};
            uend = strcat('{',uend0,'}');
            Data = jsondecode(uend);
            if ~isempty(Data)
                switch Data.Type
                    case app.FileHeaderMsg
                        patientID = Data.Patient_ID;
                        sessionID = Data.Session_ID;
                        % scenarioID = Data.Scenario;
                        Resolution = Data.Resolution;
                        cam.Resolution = Resolution;
                        sideID = Data.Side;
                        unixTime = Data.Unix;
                        fwrite(EMGw.udp,uchar);
                        
                    case app.GameTypeAMsg
                        switch Data.SC_Instruction_Flag
                            case app.StartGameFlag
                                app.gameRunning = true;
                            case app.PauseGameFlag
                                app.gameRunning = false;
                            case app.ResumeGameFlag
                                app.gameRunning = true;
                            case app.EndGameFlag
                                app.gameRunning = false; % Also close everything
                        end
                        fwrite(EMGw.udp,uchar);
                        fprintf("Log.Inf (%s): GameType=%d, gamerunning=%d\n", datetime('now', 'TimeZone', 'local'), Data.Type, app.gameRunning);
                    case app.GameTypeBMsg
                        switch Data.SC_Instruction_Flag
                            case app.StartGameFlag
                                app.gameRunning = true;
                            case app.PauseGameFlag
                                app.gameRunning = false;
                            case app.ResumeGameFlag
                                app.gameRunning = true;
                            case app.EndGameFlag
                                app.gameRunning = false; % Also close everything
                        end
                        fwrite(EMGw.udp,uchar);
                        fprintf("Log.Inf (%s): GameType=%d, gamerunning=%d\n", datetime('now', 'TimeZone', 'local'), Data.Type, app.gameRunning);
                    case app.GameTypeCMsg
                        switch Data.SC_Instruction_Flag
                            case app.StartGameFlag
                                app.gameRunning = true;
                            case app.PauseGameFlag
                                app.gameRunning = false;
                            case app.ResumeGameFlag
                                app.gameRunning = true;
                            case app.EndGameFlag
                                app.gameRunning = false; % Also close everything
                        end
                        fwrite(EMGw.udp,uchar);
                        fprintf("Log.Inf (%s): GameType=%d, gamerunning=%d\n", datetime('now', 'TimeZone', 'local'), Data.Type, app.gameRunning);
                    case app.GameTypeDMsg
                        switch Data.SC_Instruction_Flag
                            case app.StartGameFlag
                                app.gameRunning = true;
                            case app.PauseGameFlag
                                app.gameRunning = false;
                            case app.ResumeGameFlag
                                app.gameRunning = true;
                            case app.EndGameFlag
                                app.gameRunning = false; % Also close everything
                        end
                        fwrite(EMGw.udp,uchar);
                        fprintf("Log.Inf (%s): GameType=%d, gamerunning=%d\n", datetime('now', 'TimeZone', 'local'), Data.Type, app.gameRunning);
                    case app.RGSExitMsg
                        fwrite(EMGw.udp,uchar);
                        break;
                end
            end
        end
    catch
    end
    if app.gameRunning && ~app.videoRecToggle

        %% Create videofile
        videoFileName = fullfile('ReHybvids',['rehyb_beta_',patientID,'_session', num2str(sessionID),'_step','3','_', char(datetime('now','Format','yyyyMMddHHmmss')), '_res_',cam.Resolution  ,'.avi']);
        videoObj = VideoWriter(videoFileName);
        videoObj.FrameRate = video_rate;
        open(videoObj);

        

        app.videoRecToggle = true;
        fprintf("Log.Inf (%s): Starting Video\n", datetime('now', 'TimeZone', 'local'));
        
    end
    if app.gameRunning
        Counter = Counter + 1;

        % for the full video
        % % % % % img = snapshot(cam);
        % % % % % writeVideo(videoObj, img);

        % for a cropped video recording (use Region of Interest to modify)

        res = sscanf(cam.Resolution, "%dx%d");
        currW = res(1);
        currH = res(2);
        dx = currW/ref_resolution(1);
        dy = currH/ref_resolution(2);

        ROI = round([ROI_ref(1)*dx, ROI_ref(2)*dy, ROI_ref(3)*dx, ROI_ref(4)*dy]);
        ROI(1) = max(1, ROI(1));
        ROI(2) = max(1, ROI(2));
        ROI(3) = min(ROI(3), currW - ROI(1));
        ROI(4) = min(ROI(4), currH - ROI(2));

        img = snapshot(cam);
        x=ROI(1); y=ROI(2); w=ROI(3); h=ROI(4);
        imgCrop = img(y:y+h-1, x:x+w-1, :);
        writeVideo(videoObj, imgCrop);

    end
    if (~app.gameRunning && app.videoRecToggle)
        Counter = 0;
        %% Close Video
        close(videoObj);
        app.videoRecToggle = false;
        fprintf("Log.Inf (%s): Stopping Video\n", datetime('now', 'TimeZone', 'local'));
    end
end

try
    clear cam;
catch
end
try
    %% Close Video
    close(videoObj);
catch
end

app.videoRecToggle = false;
fclose(EMGw.udp);
clear EMGr.udp;
end