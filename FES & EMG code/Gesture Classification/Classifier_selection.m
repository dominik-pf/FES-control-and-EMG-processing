% @TUM/ITR .02.2026
%% test different classifier models for best performance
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
% m_wave_features([m_wave_features.gesture_id] == 24) = [];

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
nSeg = length(m_wave_features);

%% select used M-wave feature set
sortedNames = {'Mwave_A_pp_mean','Mwave_AUC_mean','Mwave_Duration_mean','Mwave_time_to_peak_mean'}';

%% ================================================================
%       TOP FEATURE COMBINATION — 10× CLASSIFICATION
% ================================================================
fprintf('\n=============== TOP FEATURE COMBINATION (10×) ===============\n');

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
X = zscore(X);  % normalize features





modelNames = {'BaggedTree','RUSBoostedTree','WeightedKNN','CubicSVM','QuadraticSVM'};
numRuns = 40;

meanAccuracies = zeros(length(modelNames),1);
stdAccuracies = zeros(length(modelNames),1);
meanTrainTimes = zeros(length(modelNames),1);

%% Loop over models
for i = 1:length(modelNames)
    runAcc = zeros(numRuns,1);   
    runTime = zeros(numRuns,1);  
    
    for run = 1:numRuns
        % Split data
        cv = cvpartition(Y,'HoldOut',0.25);
        tr = training(cv); ts = test(cv);
        Xtr = X(tr,:); Ytr = Y(tr);
        Xts = X(ts,:); Yts = Y(ts);

        
        switch modelNames{i}
            case 'BaggedTree'
                tic;
                mdl = fitcensemble(Xtr,Ytr,'Method','Bag');
                runTime(run) = toc;

                if run == 1
                    % Training predictions
                    predTrain = predict(mdl, Xtr);
                    trainAcc = mean(predTrain == Ytr) * 100;
                    
                    % Test predictions
                    predTest = predict(mdl, Xts);
                    testAcc = mean(predTest == Yts) * 100;
    
                    fprintf('Run %d — Train Acc: %.2f%%, Test Acc: %.2f%%\n', run, trainAcc, testAcc);
                end

                
            case 'RUSBoostedTree'
                tic;
                mdl = fitcensemble(Xtr,Ytr,'Method','RUSBoost');
                runTime(run) = toc;

                if run == 1
                    % Training predictions
                    predTrain = predict(mdl, Xtr);
                    trainAcc = mean(predTrain == Ytr) * 100;
                    
                    % Test predictions
                    predTest = predict(mdl, Xts);
                    testAcc = mean(predTest == Yts) * 100;
    
                    fprintf('Run %d — Train Acc: %.2f%%, Test Acc: %.2f%%\n', run, trainAcc, testAcc);
                end
                
            case 'WeightedKNN'
                tic;
                mdl = fitcknn(Xtr,Ytr,'DistanceWeight','squaredinverse');
                runTime(run) = toc;

                if run == 1
                    % Training predictions
                    predTrain = predict(mdl, Xtr);
                    trainAcc = mean(predTrain == Ytr) * 100;
                    
                    % Test predictions
                    predTest = predict(mdl, Xts);
                    testAcc = mean(predTest == Yts) * 100;
    
                    fprintf('Run %d — Train Acc: %.2f%%, Test Acc: %.2f%%\n', run, trainAcc, testAcc);
                end
                
            case 'CubicSVM'
                tic;
                tSVM = templateSVM('KernelFunction','polynomial','PolynomialOrder',3,'Standardize',true);
                mdl = fitcecoc(Xtr,Ytr,'Learners',tSVM);
                runTime(run) = toc;

                if run == 1
                    % Training predictions
                    predTrain = predict(mdl, Xtr);
                    trainAcc = mean(predTrain == Ytr) * 100;
                    
                    % Test predictions
                    predTest = predict(mdl, Xts);
                    testAcc = mean(predTest == Yts) * 100;
    
                    fprintf('Run %d — Train Acc: %.2f%%, Test Acc: %.2f%%\n', run, trainAcc, testAcc);
                end
                
            case 'QuadraticSVM'
                tic;
                tSVM = templateSVM('KernelFunction','polynomial','PolynomialOrder',2,'Standardize',true);
                mdl = fitcecoc(Xtr,Ytr,'Learners',tSVM);
                runTime(run) = toc;

                if run == 1
                    % Training predictions
                    predTrain = predict(mdl, Xtr);
                    trainAcc = mean(predTrain == Ytr) * 100;
                    
                    % Test predictions
                    predTest = predict(mdl, Xts);
                    testAcc = mean(predTest == Yts) * 100;
    
                    fprintf('Run %d — Train Acc: %.2f%%, Test Acc: %.2f%%\n', run, trainAcc, testAcc);
                end
        end
        pred = predict(mdl, Xts);
        acc = mean(pred == Yts);
        runAcc(run) = acc;
    end
    
    meanAccuracies(i) = mean(runAcc);
    stdAccuracies(i) = std(runAcc);
    meanTrainTimes(i) = mean(runTime);
    
    fprintf('%s: Mean Accuracy = %.2f%%, Std = %.2f%%, Mean Train Time = %.2f s\n', ...
        modelNames{i}, meanAccuracies(i)*100, stdAccuracies(i)*100, meanTrainTimes(i));
end


%% Summary Table
resultsTable = table(modelNames', meanAccuracies, stdAccuracies, meanTrainTimes, ...
    'VariableNames',{'Model','MeanCVAccuracy','StdCVAccuracy','MeanTrainTime_s'});
disp(resultsTable);

%% Best Model by Mean Accuracy
[bestAcc, idx] = max(meanAccuracies);
fprintf('\nBest Model: %s with Mean Accuracy = %.2f%%\n', modelNames{idx}, bestAcc*100);