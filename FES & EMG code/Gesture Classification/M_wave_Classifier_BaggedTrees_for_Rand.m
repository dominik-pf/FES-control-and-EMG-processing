% @TUM/ITR .02.2026
%% code for "automatic experiment" data (first manually searched FES stimulations)
clear all; close all;

%% ========================= LOAD FEATURES ===========================
% data_files = {'FILE_NAME','FILE_NAME'}; % add one or more m_wave_feature files (m_wave_features_FILE_NAME.mat, created by m-wave feature extraction code)
data_files = {''};

M = [];

for i = 1:length(data_files)
    data_name = data_files{i};
    filename_features = sprintf('m_wave_features_%s.mat',data_name);
    if exist(filename_features,'file')
        load(filename_features,'m_wave_features');
        fprintf('Loaded m_wave_features from %s\n', filename_features);
    else
        error('File %s not found.', filename_features);
    end
    % if multiple files are loded (classification training/testing on different sessions/subjects through subj_id):
    % [m_wave_features.subj_id] = deal(i);
    M = [M, m_wave_features];
end

m_wave_features = M;

%% =================================================================
%                       remove rare gestures 
% ==================================================================
gesture_id = [m_wave_features.gesture_id];
% for automatic experiment 

%% add here the included gestures for the experiment e.g.
all_gestures = {'index flex','index thumb flex','middle flex','middle ring flex', 'middle thumb flex',...
                'relaxed hand', 'ring flex','thumb extend','thumb extend + index extend','thumb flex'};



[vals, ~, idx] = unique(gesture_id);
counts = accumarray(idx, 1);
gests = all_gestures(vals);

% show how many samples for each gestur are included
result = table(vals(:), gests(:), counts(:), ...
    'VariableNames', {'gesture_id','gestures','count'});

%% ================================================================
%                       PREPROCESSING
% ================================================================
idx_gesture   = [m_wave_features.gesture_id]'; 
gestureNames  = {m_wave_features.gesture}';
nSeg          = length(m_wave_features);

% Remove rare gestures (< nMin)
nMin = 3;
validIdx      = ~isnan(idx_gesture);
uniqueGestures = unique(idx_gesture(validIdx));

counts = arrayfun(@(g) sum(idx_gesture == g), uniqueGestures);
rareGestures = uniqueGestures(counts < nMin);

for g = rareGestures'
    idx_gesture(idx_gesture == g) = NaN;
end

% Filter m_wave_features
validIdx     = ~isnan(idx_gesture);
m_wave_features        = m_wave_features(validIdx);
idx_gesture  = idx_gesture(validIdx);
gestureNames = gestureNames(validIdx);
uniqueGestures = unique(idx_gesture);

fprintf('Number of gestures after removing rare ones: %d\n', numel(uniqueGestures));


%% ================================================================
%                   DEFINE FEATURE LIST
% ================================================================
featureNames = { ...
    'Mwave_A_pp_mean','Mwave_A_pp_median','Mwave_A_pp_std','Mwave_A_pp_min','Mwave_A_pp_max', ...
    'Mwave_RMS_mean','Mwave_RMS_median','Mwave_RMS_std','Mwave_RMS_min','Mwave_RMS_max', ...
    'Mwave_AUC_mean','Mwave_AUC_median','Mwave_AUC_std','Mwave_AUC_min','Mwave_AUC_max', ...
    'Mwave_Duration_mean','Mwave_Duration_median','Mwave_Duration_std','Mwave_Duration_min','Mwave_Duration_max', ...
    'Mwave_Energy_mean','Mwave_Energy_median','Mwave_Energy_std','Mwave_Energy_min','Mwave_Energy_max', ...
    'Mwave_time_to_peak_mean','Mwave_time_to_peak_median','Mwave_time_to_peak_std','Mwave_time_to_peak_min','Mwave_time_to_peak_max', ...
    'Mwave_time_between_peaks_mean','Mwave_time_between_peaks_median','Mwave_time_between_peaks_std','Mwave_time_between_peaks_min','Mwave_time_between_peaks_max'};

results = struct();
nSeg = length(m_wave_features);

%% select used M-wave feature set
sortedNames = {'Mwave_A_pp_mean','Mwave_AUC_mean','Mwave_Duration_mean','Mwave_time_to_peak_mean'}';

%% ================================================================
%       TOP FEATURE COMBINATION — 10× CLASSIFICATION
% ================================================================
fprintf('\n=============== TOP FEATURE COMBINATION (10×) ===============\n');

nRuns = 40;
top_features = sortedNames(1:4);
disp('Top features:');
disp(top_features);

X = [];
Y = [];
L = {};
expectedLen = [];
      
for k = 1:nSeg
    vals = [];
    isValid = true;
                                                                                                               
    for f = 1:length(top_features)
        v = m_wave_features(k).(top_features{f});

        if isempty(v) || any(isnan(v))
            isValid = false; break;
        end
        v = v([1:7]);
        v = v(:)';  % enforce row
        if isempty(expectedLen)
            expectedLen = numel(v);
        elseif numel(v) ~= expectedLen
            isValid = false; break;
        end

        vals = [vals, v];
    end

    if ~isValid, continue; end

    X = [X; vals];
    Y = [Y; idx_gesture(k)];
    L = [L; gestureNames{k}];
end


%% =============================================================
%           Train and Test the classifier
%  =============================================================
trainAcc_runs = zeros(nRuns,1);
testAcc_runs  = zeros(nRuns,1);

for r = 1:nRuns
    
    %% for randomized data split
    % ______________________________________________
    % cv = cvpartition(Y,'HoldOut',0.75);
    % tr = training(cv); ts = test(cv);
    % 
    % Xtr = X(tr,:); Ytr = Y(tr); Ltr = L(tr);
    % Xts = X(ts,:); Yts = Y(ts); Lts = L(ts);
    % ______________________________________________

    % FES: for testing classifier on FES stimulation configuration (instead of M-wave features)
    % ______________________________________________
    % FES_C = [m_wave_features.FES_Cathode]';
    % FES_Amp = [m_wave_features.FES_Amplitude]';
    % FES = [FES_C, FES_Amp];
    % 
    % FES_tr = FES(tr,:);
    % FES_ts = FES(ts,:);
    % ______________________________________________

    %% for data split: training on 1 iterations - testing on rest
    % ____________________________________________________________________________________________
    Xtr = X(1:60,:); Ytr = Y(1:60); Ltr = L(1:60); 
    Xts = X(61:end,:); Yts = Y(61:end); Lts = L(61:end); 
    % ____________________________________________________________________________________________

    % FES: for testing classifier on FES stimulation configuration (instead of M-wave features)
    % ____________________________________________________________________________________________
    % FES_C_tr = [m_wave_features(1:60).FES_Cathode]'; FES_Amp_tr = [m_wave_features(1:60).FES_Amplitude]';
    % FES_C_ts = [m_wave_features(61:end).FES_Cathode]'; FES_Amp_ts = [m_wave_features(61:end).FES_Amplitude]';
    % FES_tr = [FES_C_tr, FES_Amp_tr]; FES_ts = [FES_C_ts, FES_Amp_ts];
    % FES = [FES_tr; FES_ts];
    % ____________________________________________________________________________________________
    

    % only keep a limeted amount of 'relaxed hand'
    relaxed = 2; undefined = 12;
    % add gesture ids to be discarded 
    remove = [1 3 5 7 8 11 12];

    keep = 0;
    % keep = sum(result.count(~ismember(result.gesture_id, [relaxed remove]))) / ((length(uniqueGestures)-length([relaxed remove])));

    idx_tr = find(Ytr == relaxed);
    if numel(idx_tr) > (keep/4)
        remove_idx = idx_tr(randperm(numel(idx_tr), numel(idx_tr) - floor(keep/4)));
        Ytr(remove_idx) = [];
        Xtr(remove_idx,:) = [];
        Ltr(remove_idx) = [];

        % FES_tr(remove_idx,:) = [];
    end   

    idx_ts = find(Yts == relaxed);
    if numel(idx_ts) > (keep*3/4)
        remove_idx = idx_ts(randperm(numel(idx_ts), numel(idx_ts) - floor(keep*3/4)));
        Yts(remove_idx) = [];
        Xts(remove_idx,:) = [];
        Lts(remove_idx) = [];

        % FES_ts(remove_idx,:) = [];
    end   



    % remove undefined gestures and disregarded gestures
    idx_tr = ismember(Ytr,remove);
    Xtr(idx_tr, :) = [];
    Ltr(idx_tr) = [];
    Ytr(idx_tr) = [];

    idx_ts = ismember(Yts,remove);
    Xts(idx_ts, :) = [];
    Lts(idx_ts) = [];
    Yts(idx_ts) = [];

    % FES_tr(idx_tr,:) = [];
    % FES_ts(idx_ts,:) = [];


%__________________________________________________________________________

    %% testing classification on M-wave features
    [Xtr, mu, sigma] = zscore(Xtr);
    Xts = (Xts - mu) ./ sigma;

    t = templateTree('MaxNumSplits',5);
    Mdl = fitcensemble(Xtr,Ytr,'Method','Bag','Learners',t);


    % Predictions
    Y_pred_train = predict(Mdl,Xtr);
    Y_pred_test  = predict(Mdl,Xts);

    % Accuracy
    trainAcc_runs(r) = mean(Y_pred_train == Ytr) * 100;
    testAcc_runs(r)  = mean(Y_pred_test == Yts) * 100;

    %% testing classification on FES configuration
    % t = templateTree('MaxNumSplits',5);
    % Mdl = fitcensemble(FES_tr,Ytr,'Method','Bag','Learners',t);
    % 
    % Y_pred_train = predict(Mdl,FES_tr);
    % Y_pred_test  = predict(Mdl,FES_ts);
    % trainAcc_runs(r) = mean(Y_pred_train == Ytr) * 100;
    % testAcc_runs(r)  = mean(Y_pred_test == Yts) * 100;


    if r == 1
        trainAcc_runs_1 = trainAcc_runs(r);
        testAcc_runs_1 = testAcc_runs(r);
        Ltr_1 = Ltr;
        Lts_1 = Lts;
        % Convert numeric → names for confusionchart
        L_pred_train = arrayfun(@(id) m_wave_features(find(idx_gesture==id,1)).gesture, ...
                        Y_pred_train,'UniformOutput',false);
        L_pred_test  = arrayfun(@(id) m_wave_features(find(idx_gesture==id,1)).gesture, ...
                        Y_pred_test,'UniformOutput',false);
    end
end

% output the training and testing accuracy
fprintf('Train Acc (Mean ± Std): %.2f ± %.2f %%\n', mean(trainAcc_runs), std(trainAcc_runs));
fprintf('Test  Acc (Mean ± Std): %.2f ± %.2f %%\n', mean(testAcc_runs), std(testAcc_runs));

%% ================================================================
%         CONFUSION MATRIX — TOP COMBINED CLASSIFIER
% ================================================================
% Plot confusion matrices
figure('Name','Bagged Trees Training','Color','w','Position',[100 100 1100 450]);
cmTrain = confusionchart(Ltr_1,L_pred_train);
cmTrain.Title = sprintf('Bagged Trees - %.2f%%', trainAcc_runs_1);
cmTrain.FontSize = 11; cmTrain.ColumnSummary='column-normalized'; cmTrain.RowSummary='row-normalized';

figure('Name','Bagged Trees Test','Color','w','Position',[100 100 1100 450]);
cmTest = confusionchart(Lts_1,L_pred_test);
cmTest.Title = sprintf('Bagged Trees - %.2f%%', testAcc_runs_1);
cmTest.FontSize = 11; cmTest.ColumnSummary='column-normalized'; cmTest.RowSummary='row-normalized';
