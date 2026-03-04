% @TUM/ITR .02.2026
%% code for "manual experiment" data (first manually searched FES stimulations)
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
%% adjust gestures to your data
gesture_id = [m_wave_features.gesture_id];
all_gestures = {'open', 'close', 'wrist flex', 'wrist extend', 'thumbs up',...
                'ILoveYou', 'three', 'peace', 'OK', 'fist',...
                'pointing', 'finger pistol', 'little extend', 'little flex', 'ring extend',...
                'ring flex', 'middle extend', 'middle flex', 'index extend', 'index flex',...
                'thumb extend', 'thumb flex', 'pinch_mt', '??'};


[vals, ~, idx] = unique(gesture_id);
counts = accumarray(idx, 1);
gests = all_gestures(vals);

% show how many samples for each gestur are included
result = table(vals(:), gests(:), counts(:), ...
    'VariableNames', {'gesture_id','gestures','count'})


% ____________________________________________________________________________________
% only keep maximum of 50 examples per movement (to avoid any bias of classifier)
num_keep = 50;
gesture_ids = [unique([m_wave_features.gesture_id])];
for g = gesture_ids
    idx = find([m_wave_features.gesture_id] == g);
    if numel(idx) > num_keep
        remove_idx = idx(randperm(numel(idx), numel(idx) - num_keep));
        m_wave_features(remove_idx) = [];
    end   
end
% ____________________________________________________________________________________

% remove gestures with less than 15 samples
% low_ids = vals(counts < 15);
% m_wave_features(ismember([m_wave_features.gesture_id], low_ids)) = [];

% remove undefined gestures
m_wave_features([m_wave_features.gesture_id] == 24) = [];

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
    cv = cvpartition(Y,'HoldOut',0.25);
    tr = training(cv); ts = test(cv);

    Xtr = X(tr,:); Ytr = Y(tr); Ltr = L(tr);
    Xts = X(ts,:); Yts = Y(ts); Lts = L(ts);

    % % test and train on different participants
    % subj_id = 1;
    % idx_train = find([m_wave_features.subj_id] ~= subj_id); % training data subject 1 not included
    % idx_test = find([m_wave_features.subj_id] == subj_id); % testing data only subject 1 included
    % Xtr = X(idx_train,:); Ytr = Y(idx_train); Ltr = L(idx_train);
    % Xts = X(idx_test,:); Yts = Y(idx_test); Lts = L(idx_test);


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
