% @TUM/ITR .02.2026
%% code for feature selection (test possible combinations of features)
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
    % if multiple files are loded:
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

%____________________________________________________________________________________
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
%____________________________________________________________________________________

% remove gestures with less than 10 samples
% low_ids = vals(counts < 10);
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
%% select feature set (mean, median, std)
featureNames = { ...
    'Mwave_A_pp_mean','Mwave_RMS_mean','Mwave_AUC_mean','Mwave_Duration_mean', ...
    'Mwave_Energy_mean','Mwave_time_to_peak_mean','Mwave_time_between_peaks_mean'};
% featureNames = { ...
%     'Mwave_A_pp_median','Mwave_RMS_median','Mwave_AUC_median','Mwave_Duration_median', ...
%     'Mwave_Energy_median','Mwave_time_to_peak_median','Mwave_time_between_peaks_median'};
% featureNames = { ...
%     'Mwave_A_pp_std','Mwave_RMS_std','Mwave_AUC_std','Mwave_Duration_std', ...
%     'Mwave_Energy_std','Mwave_time_to_peak_std','Mwave_time_between_peaks_std'};

results = struct();
nSeg = length(m_wave_features);
nFeatures = numel(featureNames);

%% ================================================================
%                   Test different feature sets
% =================================================================
nRuns = 100; % repetitions
holdoutRatio = 0.25; % testing holdout
results_combo = struct();

for k = 1:nFeatures
    combos = nchoosek(1:nFeatures, k);  % all combinations of size k
    
    for c = 1:size(combos,1)
        featIdx = combos(c,:);
        featNames = featureNames(featIdx);
        shortNames = regexprep(featNames, 'Mwave_(.*)_(mean|median|std)$', '$1');
        comboLabel = strjoin(shortNames, '+');
        comboName  = matlab.lang.makeValidName(comboLabel);
        fprintf('Testing combination (%d features): %s\n', k, comboName);

        X = [];
        Y = [];
        for seg = 1:length(m_wave_features)
            vals = [];
            valid = true;
            for f = featIdx
                v = m_wave_features(seg).(featureNames{f});
                if isempty(v) || any(isnan(v))
                    valid = false; break;
                end
                v = v(1:7);  % take first 7 elements
                vals = [vals, v(:)'];
            end
            if ~valid, continue; end
            X = [X; vals];
            Y = [Y; idx_gesture(seg)];
        end

        if isempty(X)
            continue;  % skip if no valid samples
        end

        % normalize features
        X = zscore(X);

        % -------------------------
        % Run repeated train/test
        testAcc_runs = zeros(nRuns,1);
        for r = 1:nRuns
            cv = cvpartition(Y,'HoldOut',holdoutRatio);
            tr = training(cv); ts = test(cv);

            Xtr = X(tr,:); Ytr = Y(tr);
            Xts = X(ts,:); Yts = Y(ts);
            
            tic;
            Mdl = fitcknn(Xtr,Ytr,'NumNeighbors',5);
            train_time = toc;
            tic;
            Ypred_ts = predict(Mdl, Xts);
            test_time = toc;
            testAcc_runs(r) = mean(Ypred_ts == Yts)*100;

            % store example confusion matrix for first run
            if r == 1
                results_combo.(comboName).Ytrue_example = Yts;
                results_combo.(comboName).Ypred_example = Ypred_ts;
            end
        end

        % -------------------------
        % Store summary stats
        results_combo.(comboName).testMean = mean(testAcc_runs);
        results_combo.(comboName).testStd  = std(testAcc_runs);
        results_combo.(comboName).testAccs = testAcc_runs;
        results_combo.(comboName).NumFeatures = k;
        results_combo.(comboName).trainTime = train_time;
        results_combo.(comboName).testTime = test_time;
    end
end

comboNames = fieldnames(results_combo);
nComb = numel(comboNames);

means  = zeros(nComb,1);
stds   = zeros(nComb,1);
labels = strings(nComb,1);
NumFeat = zeros(nComb,1);
trainTime = zeros(nComb,1);
testTime = zeros(nComb,1);

for i = 1:nComb
    name = comboNames{i};
    means(i) = results_combo.(name).testMean;
    stds(i)  = results_combo.(name).testStd;
    NumFeat(i) = results_combo.(name).NumFeatures;
    trainTime(i) = results_combo.(name).trainTime;
    testTime(i) = results_combo.(name).testTime;
    featParts = strsplit(name, '+'); 
    for k = 1:numel(featParts)
        featParts{k} = regexprep(featParts{k}, '^Mwave_(.*?)_(mean|median|std)$', '$1');
    end
    labels(i) = strjoin(featParts, '+');
end

% Sort by mean accuracy descending
[meansSorted, sortIdx] = sort(means,'descend');
stdsSorted   = stds(sortIdx);
labelsSorted = labels(sortIdx);
NumOfFeatures = NumFeat(sortIdx);
trainTimeSorted = trainTime(sortIdx);
testTimeSorted = testTime(sortIdx);


% Create table
features_sorted = table(labelsSorted, NumOfFeatures, meansSorted, stdsSorted, trainTimeSorted*1000, testTimeSorted*1000, ...
    'VariableNames',{'FeatureNames','NumFeatures','MeanAccuracy','StdAccuracy','training time', 'testing time'});

% Optional: round numbers for display
features_sorted.MeanAccuracy = round(features_sorted.MeanAccuracy,2);
features_sorted.StdAccuracy  = round(features_sorted.StdAccuracy,2);

disp(features_sorted)