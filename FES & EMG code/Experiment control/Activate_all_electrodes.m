% @TUM/ITR .02.2026
%% activates each cathode seperatly at a given amplitude and anode-set
clear all, close all, clc
global G

G.Calib.figFlg=1;

InitializeCalibFig(); 

%% Start with initialization 

MinAmp=10;
MaxAmp=14;
NoAmp=4;
NoOfTestStart=1; % in the case of error and if we want to continue from specific test
NoOfTest=2;%5;
% %
trest=1;%3;
tactive=2.5;%3;
cathod0 = [1:13, 17:32]; 
anode0 = [14, 16];
amp0=floor(linspace(MinAmp,MaxAmp,NoAmp)*10)/10;

%% Ask for name of test and Session information
TestName='';
while isempty(TestName)
    TestName = input('Enter the test-name in this order: participant_session (e.g.Dominik_7 or 14_2): ','s');
    G.TestName = TestName;
end

% check if test already started and was not finished
err = 1;
G.IsResumed = 0;
while err
    filePath = fullfile('FESData',sprintf('LastSuccessTest_%s.mat',TestName));
    if exist(filePath, 'file') 
        last_success = load(filePath);
        if last_success.finish
            TestName = [];
            while isempty(TestName)
                TestName = input('This name is already used. Please enter antother name for file/test (like: HosseinTest3): ','s');
            end
        else
            return_last_test = input('Test already started. Continue? Enter yes or no and press Enter: ','s');
            if strcmpi(return_last_test, 'no')
                last_success.NoTest = 0;
                last_success.finish = 0;
                % delete previous files
                TestName_files = fullfile('FESData',['*' TestName '*.mat']);
                delete(TestName_files);
                err = 0;
            elseif strcmpi(return_last_test, 'yes')
                NoOfTestStart = last_success.NoTest+1;
                G.IsResumed = 1;
                err = 0;
            end

        end
    else
        last_success.NoTest = 0;
        last_success.finish = 0;
        err = 0;
    end
end

%% connect to FES /check if connection is OK


%% start Qualisys and save the starting time  (later one trigger for all) /check if connection is OK
starting = input('Press Enter As soon as Qualisys Start: ','s');
G.timestart = tic;

%% connect to EMG /check if connection is OK

%% iterate for the number of tests
for i=NoOfTestStart:NoOfTest
    TestNamei=strcat(TestName,'_',num2str(i)) ;
    if i==1
        FirstTime=1;
    else
        FirstTime=0;
    end

    if NoOfTest==i
        LastLoopFlg=1;
    else
        LastLoopFlg=0;
    end

    tic;

    % give the participant 10 seconds to get to the Neutral Position
    temptime=toc;
    while temptime<=10
    text={'Please Come Back to Initial/Neutral Posture',sprintf('%d',ceil(10-temptime))};
    G.Calib.text.String=text;
    pause(0.9)
    temptime=toc;
    end

    % Start the stimulation test
    text={sprintf('Test No.%d',i)};
    G.Calib.text.String=text;
    fprintf('Test:%d\n',i);
    RunMain(i,TestNamei,trest,tactive,amp0,cathod0,anode0,FirstTime,LastLoopFlg);

    % update IsResumed
    if G.IsResumed == 1
        G.IsResumed = 0;
    end
    % update last success
    last_success.NoTest = last_success.NoTest + 1;
    last_success.TimeOfLastTest = toc(G.timestart);
    save(sprintf('FESData\\LastSuccessTest_%s',TestName),'-struct','last_success');
    if LastLoopFlg
        last_success.finish = 1;
        save(sprintf('FESData\\LastSuccessTest_%s',TestName),'-struct','last_success');
    end
    fprintf('Complete successfully\n');

% additional rest between the individual tests
% pause(10);
end


%%
function RunMain(TestNumber,TestName,trest,tactive,amp0,cathod0,anode0,FirstTime,LastLoopFlg)
% initialize
global G
G.NewFES = 5;

% get the data for file creation (EMG and WebCam)
parts = split(G.TestName, '_');                                                                   
sub_id = parts{1};
session  = parts{2};
side = "right";

% initialize FES & EMG
FESInLoopFlg=1;                 % FES In Loop
RealFESInLoop=1;
NEMGInLoop=1;
WebCamInLoop = 1;

NoEMGChannel=8;
FESComPort="COM5";
FES1.freq=25;
FES1.name="hand";%"Calib";
FES1.ID=13;

%%
addpath('FESCode\')
if FESInLoopFlg
    %%%%%%%%%%change if needed%%%%%%%%%%%%%%%%
    G.deviceFES_com=FESComPort; % please check bluetooth setting for com
    FESActiveFlg=0;
    ampActive=10;
    ampDeActive=1;
    FESActiveFlgOld=-1;

    FESAmpMax=20;
    FES1.Cathod = cathod0;
    FES1.Anode= anode0;

    G.VelecID=num2str(FES1.ID);
    if RealFESInLoop
        if FirstTime==1 || G.IsResumed==1
            FES1=FESInitialize(FES1,1);
            FESOFF();
        end
    end
    %%
    vec=[1:length(cathod0)*length(amp0)];
    rand00=randperm(length(vec));
    for ri=1:length(rand00)
        vec1(ri)=vec(rand00(ri));
        AmpVec(ri)=amp0(mod(vec1(ri),length(amp0))+1);
        CathodNoVec(ri)=cathod0(mod(vec1(ri),length(cathod0))+1);
    end
    G.SelectedVelecName=FES1.name;
end

%%
K=1;
j=1;
FirstRestflg=1;
FirstActiveflg=1;
tend=length(vec)*(trest+tactive);
tprev=0;

%% Add this part top of your code before loop
% %% Start QTM and EMG recording

% if FirstTime==1 || G.IsResumed==1
    % if QTMINLoop
                                                                    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%
                                                                    % start QTM
                                                                    % recording
                                                                    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%
                                                                    % start timer -> QTM_start_time = 0;
                                                                    % G.timestart = tic;
    % end
% end

% start WebCam recording if experiment first starts/gets continued
if WebCamInLoop
    if FirstTime==1 || G.IsResumed==1
        clear udp_webcam
        % webcam program only accepts a number for session input in heading id_session !

        % for webcam recognition of gestures
        % https://mediapipe-studio.webapps.google.com/demo/gesture_recognizer

                % Read Configurations from config file
                fileName = 'WebCameraAppConfig.json'; % filename in JSON extension
                fid = fopen(fileName); % Opening the file
                raw = fread(fid,inf); % Reading the contents
                strWC = char(raw'); % Transformation
                fclose(fid); % Closing the file
                ConfigWC = jsondecode(strWC);
            ip_read_WC = ConfigWC.Read.IP;
            port_read_WC = ConfigWC.Read.Port;
            udp_webcam = udpport("IPV4", "LocalPort", port_read_WC);
            
            % Available Resolutions: (for C920 PRO HD Webcam / logitech)
              % {'2560x1472'}    {'1920x1080'}    {'1600x896'}    {'1280x720'}    {'960x720'}   
              % {'1024x576'}    {'800x600'}    {'864x480'}    {'800x448'}    {'640x480'}  
              % {'640x360'}    {'432x240'}    {'352x288'}   {'320x240'}    {'320x180'}   
              % {'176x144'}    {'160x120'}    {'160x90'}
            % use 1024x576 or 640x360 or 800x448
            
            Resolution = '640x360';
            dt = datetime('now', 'TimeZone', 'local');
            unixTime=posixtime(dt);

            udp_msg = sprintf('{"Type":1,"Patient_ID":"%s","Session_ID":%s,"Side":"%s","Unix":%d,"Resolution":"%s"}', sub_id, session, side, unixTime, Resolution);
            write(udp_webcam,udp_msg,"char",ip_read_WC,port_read_WC);
            pause(0.01);

            udp_msg = sprintf('{"Type":11,"SC_Instruction_Flag":1}');
            write(udp_webcam,udp_msg,"char",ip_read_WC,port_read_WC);


        clear udp_webcam

        G.WebCam.StartxsecBefore = toc(G.timestart);
    end
end


if NEMGInLoop
    NEMG.NoCh=NoEMGChannel;
    NEMG.savedataname=TestName;
    %Initialize
    addpath('.\NEMG')
    tic;
    if FirstTime==1 || G.IsResumed==1
        % start EMG recording
        clear udp_emg
            Unixudp0 = char(datetime('now','Format','yyyyMMddHHmmss'));
            Unixudp = str2num(Unixudp0);
            pa.date = Unixudp0;
    
            %% IP and port need to be synchronized
            %_____________________________________
            % initialize upd
            IPv4_EMG = "";
            local_port_uEMG = 5935;
            local_port_uFES = 6989;
            %_____________________________________
            
            udp_emg = udpport("IPV4","LocalPort",local_port_uFES);
    
            str = jsonencode(struct('Type', 1,'Patient_ID', sub_id, 'Session_ID', session, 'Scenario', 'LP_ARAT_EMG', 'Side', side, 'Unix', Unixudp));
            write(udp_emg,str,'char',IPv4_EMG,local_port_uEMG);
            pause(1);
            str = sprintf('{"Type":%d,"SC_Instruction_Flag":%d}', 11, 1);  %  start EMG recording
            write(udp_emg,str,'char',IPv4_EMG,local_port_uEMG);
        clear udp_emg

        NEMG.EMGinitialize = toc(G.timestart);
    end
end

if FirstTime==1 || G.IsResumed==1
    G.QualisysStartxsecBefore=toc(G.timestart);
    G.NEMG.EMG_StartxsecBefore=G.QualisysStartxsecBefore-NEMG.EMGinitialize;
    tic;
end
FESData.QualisysStartxsecBefore=G.QualisysStartxsecBefore;
FESData.EMG_StartxsecBefore=G.NEMG.EMG_StartxsecBefore;
FESData.WebCam_StartxsecBefore=G.WebCam.StartxsecBefore;
                                                    
%% initialize test
t0=toc;
FESData.t0=t0;
NEMG.start=t0;
t=0;

%% Stimulation test FES
while (t<=tend)
    t=toc-t0;
    if t>tprev && t<tprev+trest && FirstRestflg==1 % rest phase
        restgeneralFlg=1;
        ActivegeneralFlg=0;
        FirstRestflg=0;

        amp=min(AmpVec(K),FESAmpMax);
        cathodNo=CathodNoVec(K);
        anodeNo=16;

        if G.NewFES == 5
        % create FES stimulation command
            cathod_electrodes = sprintf("%d=C,",cathodNo);
            anode_electrodes = sprintf("%d=A,",anodeNo);
            amplitude_FES = join(compose("%d=%0.1f", cathodNo', amp'), ",") + "," ;
            width_FES = sprintf("%d=300,",cathodNo);
            % anode either 14 or 16 or both
            cmd=sprintf("velec %s *name %s *pads %s%s *amp %s *width %s *selected 1",G.VelecID,G.SelectedVelecName,anode_electrodes,cathod_electrodes,amplitude_FES,width_FES);

        end

        % turn off the FES
        if RealFESInLoop
            writeline(G.deviceFES,"stim off");
            writeline(G.deviceFES,cmd)
        end

        text={'Rest: Neutral Posture'};
        G.Calib.text.String=text;

    elseif  t>=tprev+trest  && t<tprev+trest+tactive && FirstActiveflg==1 % active phase
        restgeneralFlg=0;
        ActivegeneralFlg=1;
        FirstActiveflg=0;
        % turn the FES stimulation on
        if RealFESInLoop
            writeline(G.deviceFES,"stim on");
        end
        fprintf('Stim No:%d, CathodeNo:%d * Amp=%0.1f (Time=%f)\n',K,cathodNo,amp,t)

        text={'Stimulation'};
        G.Calib.text.String=text;

    elseif t>=tprev+trest+tactive
        tprev=t;
        FirstRestflg=1;
        FirstActiveflg=1;
        K=K+1;

        % turn off the FES
        if RealFESInLoop
            writeline(G.deviceFES,"stim off");
        end
    end
    FESData.t(j)=t;
    FESData.restgeneralFlg(j)=restgeneralFlg;
    FESData.ActivegeneralFlg(j)=ActivegeneralFlg;
    FESData.amp(j)=amp;
    FESData.cathodNo(j)=cathodNo;
    FESData.K(j)=K;
    j=j+1;
    %     pause(0.01);
    drawnow;
end


%% after stimulation test
% turn off the FES
if RealFESInLoop
    writeline(G.deviceFES,"stim off");
end

% stop EMG
if LastLoopFlg

    % close EMG recording
    if NEMGInLoop
            %% IP and port need to be synchronized
            %_____________________________________
            % initialize upd
            IPv4_EMG = "";
            local_port_uEMG = 5935;
            local_port_uFES = 6989;
            %_____________________________________
            
            udp_emg = udpport("IPV4","LocalPort",local_port_uFES);
    
            str = sprintf('{"Type":%d,"SC_Instruction_Flag":%d}', 11, 4);  %  stop EMG recording
            write(udp_emg,str,"char",IPv4_EMG,local_port_uEMG);
    
        clear udp_emg
    end
    
    % close WebCam recording
    if WebCamInLoop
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
    end
        
    
    
        %%%%%%%%%%%%%%%%%%%%%%%%%%%%%
        % close QTM
        %%%%%%%%%%%%%%%%%%%%%%%%%%%%%
end


if ~exist('FESData\','dir') % create data folder
    mkdir('FESData\')
end
date = datetime("now");fmt = "yyyy_MMMM_dd_hh_mm_ss";strdate = string(date,fmt);
save(sprintf('FESData\\FES_%s_%s',TestName,strdate),'FESData');
save(sprintf('FESData\\EMG_%s_%s',TestName,strdate),'NEMG');

% % % % % % % % % % fprintf('Complete successfully\n');

end


function InitializeCalibFig()
global G
G.CalibEstimation=0;
G.Calib.baseCnt=[0 0 0];
G.Calib.base=[0 0 0];
G.Calib.textFlg1=0;
G.Calib.textFlg2=0;
G.Calib.textFlg3=0;
G.Calib.textFlg4=0;
G.Calib.textFlg5=0;
G.Calib.figFlg=1;

if G.Calib.figFlg
    G.Calib.fig=figure; G.Calib.fig.Color='k';
    G.Calib.fig.MenuBar='none';

    G.Calib.fig.Units='normalized';
    G.Calib.fig.InnerPosition=[ 1.2453   -0.2120    1.2594    1.2204];

    G.Calib.text=text(0,0,'Calibration','Color','white','BackgroundColor', 'black');
    G.Calib.text.Units='normalized';
    G.Calib.text.Position=[0.5 0.5 0];
    G.Calib.fig.Children.Color='K';
    axis off
    G.Calib.text.HorizontalAlignment='center';
    G.Calib.text.FontSize=70;
    %     G.EMGCalib.fig.Visible='off';
end

end