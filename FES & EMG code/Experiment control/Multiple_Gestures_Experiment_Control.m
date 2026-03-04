% @TUM/ITR .02.2026
%% manually searched FES configurations and corresponding "ideal" label are input
% script randomly activates each configuration once per block
% multiple blocks are executed

clear all, close all, clc
global G

G.Calib.figFlg=1;

InitializeCalibFig(); 

%% Start with initialization 

NoOfTestStart=1; % in the case of error and if we want to continue from specific test
NoOfTest=10;
% %
trest=3;
tactive=3;

%% manual electrode config
% ==========================================================================================
    % Input manually found gestures
    % Order: gesture name - anode - cathode - amplitude
    % e.g.  'open'      [16]        [2 3 7 9 21 22 23]          [15];
    %       'close'     [14 16]     [6 11 12 13 17 18 20]       [17];
    Manual_gestures = {
        % 'open'          []      []        [];
        % 'close'         []      []        [];
        'open'      [16]        [2 3 7 9 21 22 23]          [15];
          'close'     [14 16]     [6 11 12 13 17 18 20]       [17];
    };

    G.gesture = Manual_gestures(:,1);
    Anode     = cell2table(Manual_gestures(:,2)');
    Cathode  = cell2table(Manual_gestures(:,3)');
    Amplitude= cell2table(Manual_gestures(:,4)');



% ==========================================================================================

%% Ask for name of test and Session information
TestName='';
while isempty(TestName)
    TestName = input('Enter the test-name in this order: participant(id)_session (e.g.Dominik_7 or 14_2): ','s');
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
                TestName = input('This name is already used. Please enter antother name for file/test (like: Dominik_7): ','s');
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

%% start Qualisys and save the starting time  (later one trigger for all) /check if connection is OK
starting = input('Press Enter As soon as Qualisys Start: ','s');
G.timestart = tic;

%% iterate for the number of tests
for i=NoOfTestStart:NoOfTest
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
    RunMain(i,NoOfTest,TestName,trest,tactive,Amplitude,Cathode,Anode,FirstTime,LastLoopFlg);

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
        text={'Experiment Completed';'';'Thank You'};
        G.Calib.text.String=text;
    end
    fprintf('Complete successfully\n');

% additional rest between the individual tests
% pause(10);
end


%%
function RunMain(TestNumber,NoOfTest,TestName,trest,tactive,Amplitude,Cathode,Anode,FirstTime,LastLoopFlg)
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
EMGInLoop=1;
WebCamInLoop = 1;

NoEMGChannel=7;
FESComPort="COM5";
FES1.freq=25;
% FES1.name="Calib";
FES1.name="hand";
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
    cathod0 = [1:13, 17:32]; 
    anode0 = [14, 16];

    FES1.Cathod = cathod0;
    FES1.Anode= anode0;

    G.VelecID=num2str(FES1.ID);
    if RealFESInLoop
        if FirstTime==1 || G.IsResumed==1
            FES1=FESInitialize(FES1,1);
            FESOFF();
        end
    end

    G.SelectedVelecName=FES1.name;
end

%%
K=1;
j=1;
FirstRestflg=1;
FirstActiveflg=1;
tprev=0;

%% Add this part top of your code before loop
% %% Start QTM, Webcam and EMG recording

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

        WebCaminitialize = toc(G.timestart);
    end
end


if EMGInLoop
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

        G.EMG_initialize = toc(G.timestart);
    end
end

if FirstTime==1 || G.IsResumed==1
    G.QualisysStartxsecBefore=toc(G.timestart);
    G.EMG_StartxsecBefore=G.QualisysStartxsecBefore-G.EMG_initialize;
    G.WebCam.StartxsecBefore=G.QualisysStartxsecBefore-WebCaminitialize;
    tic;
end
FESData.QualisysStartxsecBefore=G.QualisysStartxsecBefore;
FESData.EMG_StartxsecBefore=G.EMG_StartxsecBefore;
FESData.WebCam_StartxsecBefore=G.WebCam.StartxsecBefore;
                                                    
%% initialize test
t0=toc;
FESData.t0=t0;
t=0;

% randomize the stimulation order
indx_rand = randperm(width(Amplitude));

Amplitude_rand = Amplitude(1,indx_rand); 
Cathode_rand = Cathode(1,indx_rand);
Anode_rand = Anode(1,indx_rand);

FESData.gesture = G.gesture(indx_rand);
FESData.gesture_id = indx_rand;


%% Stimulation test FES
while true
    if K>width(Amplitude) % number of gestures
        break;
    end

    t=toc-t0;
    if t>tprev && t<tprev+trest && FirstRestflg==1 % rest phase
        restgeneralFlg=1;
        ActivegeneralFlg=0;
        FirstRestflg=0;

        % randomizing the sequence of the electrodes stimulated

        amp=Amplitude_rand{1,K};
        cathodNo=Cathode_rand{1,K};
        anodeNo=Anode_rand{1,K};

        if G.NewFES == 5
            % create lines to put into the command for FES
            cathod_electrodes = sprintf("%d=C,",cathodNo);
            anode_electrodes = sprintf("%d=A,",anodeNo);
            amplitude_FES = join(compose("%d=%0.1f", cathodNo', amp'), ",") + "," ;
            width_FES = sprintf("%d=300,",cathodNo);
            
            % FES command
            cmd=sprintf("velec %s *name %s *pads %s%s *amp %s *width %s *selected 1",G.VelecID,G.SelectedVelecName,anode_electrodes,cathod_electrodes,amplitude_FES,width_FES);

            fprintf("%s\n",cmd);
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

        FESData.stim_start(K) = toc(G.timestart);
        EMG_stim_start(K) = FESData.stim_start(K)-G.EMG_initialize;
        % turn the FES stimulation on
        if RealFESInLoop
            writeline(G.deviceFES,"stim on");
        end

        cathodNo_str = sprintf('%d ', cathodNo);
        amp_str = sprintf('%0.1f ', amp);
        anodeNo_str = sprintf('%d ', anodeNo);
        fprintf('Stim No:%d, CathodeNo:%s * Amp=%s * AnodeNo:%s (Time=%f)\n',K,cathodNo_str,amp_str,anodeNo_str,t)

        text={'Stimulation'};
        G.Calib.text.String=text;


    elseif t>=tprev+trest+tactive
        tprev=t;
        FirstRestflg=1;
        FirstActiveflg=1;

        FESData.stim_end(K) = toc(G.timestart);
        EMG_stim_end(K) = FESData.stim_end(K)-G.EMG_initialize;

        FESData.amp(K)=amp;
        FESData.cathodNo{K}=cathodNo;
        FESData.anodeNo{K}=anodeNo;
        K=K+1;
        % turn off the FES
        if RealFESInLoop
            writeline(G.deviceFES,"stim off");
        end
    end
    FESData.t(j)=t;
    FESData.restgeneralFlg(j)=restgeneralFlg;
    FESData.ActivegeneralFlg(j)=ActivegeneralFlg;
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
    if EMGInLoop
        % initialize upd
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

text={'Saving Data';'Please Wait'};
G.Calib.text.String=text;
drawnow;

date = datetime("now");fmt = "yyyy_MMMM_dd_hh_mm_ss";strdate = string(date,fmt);
TestNamei=strcat(TestName,'_',num2str(TestNumber)) ;
save(sprintf('FESData\\FES_%s_%s',TestNamei,strdate),'FESData');

filename = sprintf('FESData\\EMG_%s.mat', TestName);
if FirstTime==1
    EMG.NoCh=NoEMGChannel;
    EMG.savedataname=TestName;
    EMG.NoOfTest = NoOfTest;
    EMG.Stim_per_block = width(Amplitude);
    
    blockName_start = sprintf('stim_start_%d',TestNumber);
    EMG.(blockName_start) = EMG_stim_start;
    blockName_end = sprintf('stim_end_%d',TestNumber);
    EMG.(blockName_end) = EMG_stim_end;

    gest_no = sprintf('gesture_order_%d',TestNumber);
    gest_id_no = sprintf('gesture_id_order_%d',TestNumber);
    EMG.(gest_no) = FESData.gesture;
    EMG.(gest_id_no) = FESData.gesture_id;
end
if exist(filename, 'file')
    S = load(filename, 'EMG');
    EMG = S.EMG;
    blockName_start = sprintf('stim_start_%d',TestNumber);
    EMG.(blockName_start) = EMG_stim_start;
    blockName_end = sprintf('stim_end_%d',TestNumber);
    EMG.(blockName_end) = EMG_stim_end;

    gest_no = sprintf('gesture_order_%d',TestNumber);
    gest_id_no = sprintf('gesture_id_order_%d',TestNumber);
    EMG.(gest_no) = FESData.gesture;
    EMG.(gest_id_no) = FESData.gesture_id;
end

save(filename, 'EMG')
save(sprintf('FESData\\EMG_%s',TestName),'EMG');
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