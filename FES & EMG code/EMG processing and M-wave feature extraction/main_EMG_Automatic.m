% @TUM/ITR .02.2026
%% code for automatic experiment
% singular FES electrodes are randomly activated
% each electrodes is activated with multiple amplitudes
% repeated for multiple runs
clearvars -except EMG_timing EMG
close all;

%% predefined gestures and gesture id (might need changing for each session)
all_gestures = {'index flex','index thumb flex','middle flex','middle ring flex', 'middle thumb flex',...
                'relaxed hand', 'ring flex','thumb extend','thumb extend + index extend','thumb flex',...
                'turn','undefined','wrist extend + finger curl','wrist extend + up', 'wrist flex + finger flex'};

gesture_to_id = containers.Map(all_gestures, 1:numel(all_gestures));



EMG_fs = 1000; %Hz


if ~exist('EMG','var')
    % load experiment data (EMG)
    %% add file_path and file_name: EMG = readdata('_file_path_', '_file_name_'); % path and name of raw EMG recording
    EMG = readdata('','');

    % remove second channel (is not used in this work)
    EMG.v_ch(:,2) = [];
end

v_ch = EMG.v_ch;
time = EMG.time/EMG_fs;

% plot the EMG Signal
% figure
% plot(time,v_ch)

if ~exist('EMG_timing','var')
    % load timestamps for EMG splitting (timestamps of FES stimulation pulse, saved in experiment control script)
    %% add file_name: data = load("_file_name_"); % EMG data from control script 
    data = load("");

    EMG_timing = data.EMG;
end

% include manually created labeling taple 
% (each stimulation has to be labeled)
%% add file_name: tmp = load("_file_name_"); % manual labeling of movements
tmp = load("");
fn = fieldnames(tmp);
labels = tmp.(fn{1});
gesture_order = cellstr(labels.movement);

%% split the EMG data into segments
blocks = struct();
stims = struct();
% split into blocks (each run of the experiment)
for i3=1:EMG_timing.NoOfTest

    sName = sprintf('stim_start_%d',i3);
    eName = sprintf('stim_end_%d',i3);
    start_block = EMG_timing.(sName)(1);
    end_block = EMG_timing.(eName)(end);

    timeName = sprintf('t_block_%i',i3);
    blockName = sprintf('block_%i',i3);

    blocks.(timeName) = time(time>time(1)+(start_block-0.5) & time<time(1)+(end_block+0.5));
    blocks.(blockName) = v_ch(time>time(1)+(start_block-0.5) & time<time(1)+(end_block+0.5), :);

    % split further into segments (each stimulation pattern seperatly)
    for i4=1:EMG_timing.Stim_per_block        
        stim_start = EMG_timing.(sName)(i4);
        stim_end = EMG_timing.(eName)(i4);

        timeName = sprintf('t_block_%i_stim_%i',i3,i4);
        blockName = sprintf('block_%i_stim_%i',i3,i4);

        stims.(timeName) = time(time>time(1)+stim_start-0.05 & time<time(1)+stim_end+0.4);
        stims.(blockName) = v_ch(time>time(1)+stim_start-0.05 & time<time(1)+stim_end+0.4, :); 
    end
end



%% Mwave detector
param = [];
param.emg.fs = EMG_fs; %Hz

param.fes.fs = 25; %Hz
param.pulse.frame = round(param.emg.fs/param.fes.fs/2);

k=1;
m_wave_features = struct();

hpFilt = designfilt('highpassiir','FilterOrder',4,'HalfPowerFrequency',20,'SampleRate',EMG_fs);
mwaveWindow = [0.009 0.03];



% m-wave features for each block
for i5=1:EMG_timing.NoOfTest
    % each segment
    for i6=1:EMG_timing.Stim_per_block
        % each channel
        for i7=1:EMG_timing.NoCh
            % m-wave feature extraction

            blockName = sprintf('block_%d_stim_%d',i5,i6);
            m_wave_of_stim = stims.(blockName)(:,i7);

            [a,b] = fes_pulse("find", m_wave_of_stim, param);

            data = [m_wave_of_stim,a,b];

            % Suppose your data is an n×3 matrix:
            % col1 = main data
            % col2 = elapsed pulse time (NaN where no segment)
            % col3 = segment ID (1,2,..., NaN where no segment)

            % Add flag column
            flg = double(~isnan(data(:,3)));
            data = [data flg];
       
            % Prepare segments
            seg_ids = unique(data(~isnan(data(:,3)),3));
            nSeg = length(seg_ids);

            A_pp_all = nan(nSeg,1);
            RMS_all = nan(nSeg,1);
            AUC_all = nan(nSeg,1);
            Latency_all = nan(nSeg,1);
            Duration_all = nan(nSeg,1);
            Energy_all = nan(nSeg,1);
            time_to_peak_all = nan(nSeg,1);
            time_between_peaks_all = nan(nSeg,1);

            amplitudes = nan(nSeg,1);

        
            for i8 = 1:nSeg
                seg_id = seg_ids(i8);
                idx = data(:,3) == seg_id;
                single_FES_pulse = data(idx,1);

                % -------------------------------------------------------------------------------------------------------
                if isempty(single_FES_pulse), continue; end
                
                % Filter
                s_FES_puls_filt = filtfilt(hpFilt, single_FES_pulse);

                % M-wave window
                mIdxStart = round(mwaveWindow(1)*EMG_fs);
                mIdxEnd = round(mwaveWindow(2)*EMG_fs);
                if mIdxEnd > length(s_FES_puls_filt), continue; end
                mSeg = s_FES_puls_filt(mIdxStart:mIdxEnd);

                % Latency
                baseline = std(s_FES_puls_filt(mIdxEnd:length(s_FES_puls_filt)));
                thr = 1.5*baseline;
                onset_idx = find(abs(mSeg)>thr,1,'first');
                latency = NaN;
                if ~isempty(onset_idx)
                    latency = (mwaveWindow(1)+onset_idx/EMG_fs)*1000;
                end

                % Features of M-wave
                A_pp_all(i8) = max(mSeg)-min(mSeg);
                RMS_all(i8)  = sqrt(mean(mSeg.^2));
                AUC_all(i8)  = trapz(abs(mSeg));
                thr10 = 0.1*max(abs(mSeg));
                active_idx_m = find(abs(mSeg)>thr10);
                if ~isempty(active_idx_m)
                    Duration_all(i8) = (active_idx_m(end)-active_idx_m(1))/EMG_fs*1000;
                end
                Latency_all(i8) = latency;

                Energy_all(i8) = sum(mSeg.^2) / EMG_fs;
                ix_max = []; ix_min = [];
                [~,ix_max] = max(mSeg);
                [~,ix_min] = min(mSeg);
                time_to_peak_all(i8) = ix_max;
                if ~isempty(ix_max) && ~isempty(ix_min)
                    time_between_peaks_all(i8) = ix_min-ix_max;
                end

                            
            end                                 
                                                                                                                
            % A_pp
            Mwave_A_pp_mean(i7)   = mean(A_pp_all,'omitnan');   
            Mwave_A_pp_median(i7) = median(A_pp_all,'omitnan'); 
            Mwave_A_pp_std(i7)    = std(A_pp_all,'omitnan'); 
            if all(isnan(A_pp_all))
                Mwave_A_pp_min(i7)    = nan;              
                Mwave_A_pp_max(i7)    = nan;
            else
                Mwave_A_pp_min(i7)    = min(A_pp_all);              
                Mwave_A_pp_max(i7)    = max(A_pp_all);
            end
   
            
            % RMS
            Mwave_RMS_mean(i7)    = mean(RMS_all,'omitnan');    
            Mwave_RMS_median(i7)  = median(RMS_all,'omitnan');  
            Mwave_RMS_std(i7)     = std(RMS_all,'omitnan');   
            if all(isnan(RMS_all))
                Mwave_RMS_min(i7)    = nan;              
                Mwave_RMS_max(i7)    = nan;
            else
                Mwave_RMS_min(i7)     = min(RMS_all);               
                Mwave_RMS_max(i7)     = max(RMS_all);  
            end
             
           
            % AUC
            Mwave_AUC_mean(i7)    = mean(AUC_all,'omitnan');    
            Mwave_AUC_median(i7)  = median(AUC_all,'omitnan');  
            Mwave_AUC_std(i7)     = std(AUC_all,'omitnan');    
            if all(isnan(AUC_all))
                Mwave_AUC_min(i7)    = nan;              
                Mwave_AUC_max(i7)    = nan;
            else
                Mwave_AUC_min(i7)     = min(AUC_all);               
                Mwave_AUC_max(i7)     = max(AUC_all);  
            end

            
            % Latency
            Mwave_Latency_mean(i7)   = mean(Latency_all,'omitnan');   
            Mwave_Latency_median(i7) = median(Latency_all,'omitnan'); 
            Mwave_Latency_std(i7)    = std(Latency_all,'omitnan');  
            if all(isnan(Latency_all))
                Mwave_Latency_min(i7)    = nan;              
                Mwave_Latency_max(i7)    = nan;
            else
                Mwave_Latency_min(i7)     = min(Latency_all);               
                Mwave_Latency_max(i7)     = max(Latency_all);  
            end

            
            % Duration
            Mwave_Duration_mean(i7)   = mean(Duration_all,'omitnan');   
            Mwave_Duration_median(i7) = median(Duration_all,'omitnan'); 
            Mwave_Duration_std(i7)    = std(Duration_all,'omitnan');  
            if all(isnan(Duration_all))
                Mwave_Duration_min(i7)    = nan;              
                Mwave_Duration_max(i7)    = nan;
            else
                Mwave_Duration_min(i7)     = min(Duration_all);               
                Mwave_Duration_max(i7)     = max(Duration_all);  
            end


            % Energy
            Mwave_Energy_mean(i7)   = mean(Energy_all,'omitnan');   
            Mwave_Energy_median(i7) = median(Energy_all,'omitnan'); 
            Mwave_Energy_std(i7)    = std(Energy_all,'omitnan');   
            if all(isnan(Energy_all))
                Mwave_Energy_min(i7)    = nan;              
                Mwave_Energy_max(i7)    = nan;
            else
                Mwave_Energy_min(i7)     = min(Energy_all);               
                Mwave_Energy_max(i7)     = max(Energy_all);  
            end


            % time_to_peak
            Mwave_time_to_peak_mean(i7)   = mean(time_to_peak_all,'omitnan');   
            Mwave_time_to_peak_median(i7) = median(time_to_peak_all,'omitnan'); 
            Mwave_time_to_peak_std(i7)    = std(time_to_peak_all,'omitnan');    
            if all(isnan(time_to_peak_all))
                Mwave_time_to_peak_min(i7)    = nan;              
                Mwave_time_to_peak_max(i7)    = nan;
            else
                Mwave_time_to_peak_min(i7)     = min(time_to_peak_all);               
                Mwave_time_to_peak_max(i7)     = max(time_to_peak_all);  
            end
 

            % time_between_peaks
            Mwave_time_between_peaks_mean(i7)   = mean(time_between_peaks_all,'omitnan');   
            Mwave_time_between_peaks_median(i7) = median(time_between_peaks_all,'omitnan'); 
            Mwave_time_between_peaks_std(i7)    = std(time_between_peaks_all,'omitnan');  
            if all(isnan(time_between_peaks_all))
                Mwave_time_between_peaks_min(i7)    = nan;              
                Mwave_time_between_peaks_max(i7)    = nan;
            else
                Mwave_time_between_peaks_min(i7)     = min(time_between_peaks_all);               
                Mwave_time_between_peaks_max(i7)     = max(time_between_peaks_all);  
            end
        end

        sName = sprintf('stim_start_%d',i5);
        start_block = EMG_timing.(sName);


        m_wave_features(k).stim_start_time_wrt_EMG = start_block(i6);

        
        % --- Store M-wave features (mean, median, std across subsegments, one row per segment) ---
        m_wave_features(k).Block_No = i5;
        m_wave_features(k).Stim_No = i6;
        m_wave_features(k).Stimulation_Idx_in_experiment = k;
        m_wave_features(k).gesture = gesture_order{(i5-1)*60+i6};
        m_wave_features(k).gesture_id = gesture_to_id(gesture_order{(i5-1)*60+i6});
        m_wave_features(k).FES_Amplitude = labels.Amplitude((i5-1)*60+i6);
        m_wave_features(k).FES_Anode = labels.Anode((i5-1)*60+i6);
        m_wave_features(k).FES_Cathode = labels.Cathode((i5-1)*60+i6);
       
        % A_pp
        m_wave_features(k).Mwave_A_pp_mean   = Mwave_A_pp_mean; 
        m_wave_features(k).Mwave_A_pp_median = Mwave_A_pp_median; 
        m_wave_features(k).Mwave_A_pp_std    = Mwave_A_pp_std;    
        m_wave_features(k).Mwave_A_pp_min    = Mwave_A_pp_min;          
        m_wave_features(k).Mwave_A_pp_max    = Mwave_A_pp_max;              
        
        % RMS
        m_wave_features(k).Mwave_RMS_mean    = Mwave_RMS_mean;    
        m_wave_features(k).Mwave_RMS_median  = Mwave_RMS_median;  
        m_wave_features(k).Mwave_RMS_std     = Mwave_RMS_std;     
        m_wave_features(k).Mwave_RMS_min     = Mwave_RMS_min;               
        m_wave_features(k).Mwave_RMS_max     = Mwave_RMS_max;               

        % AUC
        m_wave_features(k).Mwave_AUC_mean    = Mwave_AUC_mean;    
        m_wave_features(k).Mwave_AUC_median  = Mwave_AUC_median;  
        m_wave_features(k).Mwave_AUC_std     = Mwave_AUC_std;     
        m_wave_features(k).Mwave_AUC_min     = Mwave_AUC_min;               
        m_wave_features(k).Mwave_AUC_max     = Mwave_AUC_max;               
        
        % Latency
        m_wave_features(k).Mwave_Latency_mean   = Mwave_Latency_mean;   
        m_wave_features(k).Mwave_Latency_median = Mwave_Latency_median; 
        m_wave_features(k).Mwave_Latency_std    = Mwave_Latency_std;    
        m_wave_features(k).Mwave_Latency_min    = Mwave_Latency_min;              
        m_wave_features(k).Mwave_Latency_max    = Mwave_Latency_max;              
        
        % Duration
        m_wave_features(k).Mwave_Duration_mean   = Mwave_Duration_mean;   
        m_wave_features(k).Mwave_Duration_median = Mwave_Duration_median; 
        m_wave_features(k).Mwave_Duration_std    = Mwave_Duration_std;    
        m_wave_features(k).Mwave_Duration_min    = Mwave_Duration_min;              
        m_wave_features(k).Mwave_Duration_max    = Mwave_Duration_max;              

        % Energy
        m_wave_features(k).Mwave_Energy_mean   = Mwave_Energy_mean;   
        m_wave_features(k).Mwave_Energy_median = Mwave_Energy_median; 
        m_wave_features(k).Mwave_Energy_std    = Mwave_Energy_std;    
        m_wave_features(k).Mwave_Energy_min    = Mwave_Energy_min;              
        m_wave_features(k).Mwave_Energy_max    = Mwave_Energy_max;   

        % time_to_peak
        m_wave_features(k).Mwave_time_to_peak_mean   = Mwave_time_to_peak_mean;   
        m_wave_features(k).Mwave_time_to_peak_median = Mwave_time_to_peak_median; 
        m_wave_features(k).Mwave_time_to_peak_std    = Mwave_time_to_peak_std;    
        m_wave_features(k).Mwave_time_to_peak_min    = Mwave_time_to_peak_min;              
        m_wave_features(k).Mwave_time_to_peak_max    = Mwave_time_to_peak_max; 

        % time_between_peaks
        m_wave_features(k).Mwave_time_between_peaks_mean   = Mwave_time_between_peaks_mean;   
        m_wave_features(k).Mwave_time_between_peaks_median = Mwave_time_between_peaks_median; 
        m_wave_features(k).Mwave_time_between_peaks_std    = Mwave_time_between_peaks_std;    
        m_wave_features(k).Mwave_time_between_peaks_min    = Mwave_time_between_peaks_min;              
        m_wave_features(k).Mwave_time_between_peaks_max    = Mwave_time_between_peaks_max; 


        k = k+1;

        % make sure no data is left to
        % appear in the next segment
        % A_pp
        Mwave_A_pp_mean(i7)   = [];   
        Mwave_A_pp_median(i7) = []; 
        Mwave_A_pp_std(i7)    = []; 
        Mwave_A_pp_min(i7)    = [];         
        Mwave_A_pp_max(i7)    = [];      
        
        % RMS
        Mwave_RMS_mean(i7)    = []; 
        Mwave_RMS_median(i7)  = [];   
        Mwave_RMS_std(i7)     = []; 
        Mwave_RMS_min(i7)     = []; 
        Mwave_RMS_max(i7)     = []; 
        
        % AUC
        Mwave_AUC_mean(i7)    = []; 
        Mwave_AUC_median(i7)  = []; 
        Mwave_AUC_std(i7)     = []; 
        Mwave_AUC_min(i7)     = []; 
        Mwave_AUC_max(i7)     = []; 
        
        % Latency
        Mwave_Latency_mean(i7)   = []; 
        Mwave_Latency_median(i7) = []; 
        Mwave_Latency_std(i7)    = []; 
        Mwave_Latency_min(i7)    = []; 
        Mwave_Latency_max(i7)    = []; 
        
        % Duration
        Mwave_Duration_mean(i7)   = []; 
        Mwave_Duration_median(i7) = []; 
        Mwave_Duration_std(i7)    = []; 
        Mwave_Duration_min(i7)    = []; 
        Mwave_Duration_max(i7)    = []; 

        % Energy
        Mwave_Energy_mean(i7)   = []; 
        Mwave_Energy_median(i7) = []; 
        Mwave_Energy_std(i7)    = []; 
        Mwave_Energy_min(i7)    = []; 
        Mwave_Energy_max(i7)    = []; 

        % time_to_peak
        Mwave_time_to_peak_mean(i7)   = []; 
        Mwave_time_to_peak_median(i7) = []; 
        Mwave_time_to_peak_std(i7)    = []; 
        Mwave_time_to_peak_min(i7)    = []; 
        Mwave_time_to_peak_max(i7)    = []; 

        % time between peaks
        Mwave_time_between_peaks_mean(i7)   = []; 
        Mwave_time_between_peaks_median(i7) = []; 
        Mwave_time_between_peaks_std(i7)    = []; 
        Mwave_time_between_peaks_min(i7)    = []; 
        Mwave_time_between_peaks_max(i7)    = []; 
        % --------------------------------------------------------------------------------------------
    end
end

filename = sprintf('m_wave_features_%s',EMG_timing.savedataname)
save(filename,'m_wave_features');