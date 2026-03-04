% @TUM/ITR .02.2026
%% Test different M-wave features for classification 
clearvars
close all; clc;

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

[vals, ~, idx] = unique(gesture_id);
counts = accumarray(idx, 1);
gests = all_gestures(vals);

% show how many samples for each gestur are included
result = table(vals(:), gests(:), counts(:), ...
    'VariableNames', {'gesture_id','gestures','count'});

% remove gestures with less than 10 samples
low_ids = vals(counts < 10);
m_wave_features(ismember([m_wave_features.gesture_id], low_ids)) = [];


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
    'Mwave_Latency_mean','Mwave_Latency_median','Mwave_Latency_std','Mwave_Latency_min','Mwave_Latency_max', ...
    'Mwave_Energy_mean','Mwave_Energy_median','Mwave_Energy_std','Mwave_Energy_min','Mwave_Energy_max', ...
    'Mwave_time_to_peak_mean','Mwave_time_to_peak_median','Mwave_time_to_peak_std','Mwave_time_to_peak_min','Mwave_time_to_peak_max', ...
    'Mwave_time_between_peaks_mean','Mwave_time_between_peaks_median','Mwave_time_between_peaks_std','Mwave_time_between_peaks_min','Mwave_time_between_peaks_max'};

results = struct();
nSeg = length(m_wave_features);
%% ================================================================
%         SINGLE-FEATURE CLASSIFICATION (10× repeated holdout)
% ================================================================
fprintf('\n=============== SINGLE FEATURE CLASSIFICATION ===============\n');

nRuns = 10;               % number of repetitions
holdoutRatio = 0.30;      % 30% test split
results_single = struct();

for fIdx = 1:length(featureNames)
    feat = featureNames{fIdx};
    fprintf('\n--- Feature: %s ---\n', feat);

    trainAcc_runs = zeros(nRuns,1);
    testAcc_runs  = zeros(nRuns,1);

    % ------------------------------------------------------------
    % Collect valid samples for this feature
    % ------------------------------------------------------------
    X = [];
    Y = [];
    L = {};

    for k = 1:nSeg
        v = m_wave_features(k).(feat);
        
        if isempty(v) || any(isnan(v))
            continue;
        end
        v = v([1:7]);
        X = [X; v];
        Y = [Y; idx_gesture(k)];
        L = [L; gestureNames{k}];
    end

    if isempty(X)
        fprintf('Feature %s has no valid samples → SKIPPED\n', feat);
        continue;
    end

    % ------------------------------------------------------------
    % Perform repeated train/test runs
    % ------------------------------------------------------------
    for r = 1:nRuns
        cv = cvpartition(Y,'HoldOut',holdoutRatio);
        tr = training(cv); ts = test(cv);

        Xtr = X(tr,:); Ytr = Y(tr);
        Xts = X(ts,:); Yts = Y(ts);

        % Train k-NN model
        Mdl = fitcknn(Xtr, Ytr, 'NumNeighbors', 5);

        % Predictions
        Ypred_tr = predict(Mdl, Xtr);
        Ypred_ts = predict(Mdl, Xts);

        % Store accuracies
        trainAcc_runs(r) = mean(Ypred_tr == Ytr) * 100;
        testAcc_runs(r)  = mean(Ypred_ts == Yts) * 100;

        % Save example confusion matrix (first run)
        if r == 1
            results_single.(feat).Ytrue_example = Yts;
            results_single.(feat).Ypred_example = Ypred_ts;
        end
    end

    % ------------------------------------------------------------
    % Store summary statistics
    % ------------------------------------------------------------
    results_single.(feat).trainMean = mean(trainAcc_runs);
    results_single.(feat).trainStd  = std(trainAcc_runs);
    results_single.(feat).testMean  = mean(testAcc_runs);
    results_single.(feat).testStd   = std(testAcc_runs);
    results_single.(feat).trainAccs = trainAcc_runs;
    results_single.(feat).testAccs  = testAcc_runs;

    fprintf('Train Acc (Mean ± Std): %.2f ± %.2f %%\n', results_single.(feat).trainMean, results_single.(feat).trainStd);
    fprintf('Test  Acc (Mean ± Std): %.2f ± %.2f %%\n', results_single.(feat).testMean, results_single.(feat).testStd);
end

%% ================================================================
%              SORT FEATURES BY TEST ACCURACY
% ================================================================
fprintf('\n================ SORTED FEATURE PERFORMANCE ================\n');

allFeats = fieldnames(results_single);
testMeans = arrayfun(@(f) results_single.(f{1}).testMean, allFeats);

[sortedVals, sortedIdx] = sort(testMeans, 'descend');
sortedNames = allFeats(sortedIdx);

fprintf('\n--- Ranked Feature Accuracy ---\n');
for r = 1:length(sortedNames)
    fprintf('%2d) %-24s : %.2f %%\n', r, sortedNames{r}, sortedVals(r));
end

%% ================================================================
%                  BAR PLOT – ALL FEATURES
% ================================================================
figure;
bar(sortedVals);
set(gca, 'XTick', 1:length(sortedNames), 'XTickLabel', sortedNames);
xtickangle(45);
ylabel('Mean Test Accuracy (%)');
title('Single-Feature Classification Performance');
grid on;

%% ================================================================
%          CONFUSION MATRICES FOR ALL FEATURES
% ================================================================
outputFolder = 'confusion_features';
if ~exist(outputFolder,'dir')
    mkdir(outputFolder);
end

for i = 1:length(allFeats)
    feat = allFeats{i};
    Ytrue = results_single.(feat).Ytrue_example;
    Ypred = results_single.(feat).Ypred_example;

    figure('Visible','off');
    cm = confusionchart(Ytrue, Ypred);
    cm.Title = sprintf('Confusion Matrix – %s', feat);
    cm.FontSize = 12;

    saveas(gcf, fullfile(outputFolder, sprintf('confusion_%s.png', feat)));
    close(gcf);
end

fprintf('\nAll confusion matrices saved in folder: %s\n', outputFolder);

%% ================================================================
%       TOP-4 FEATURE COMBINATION — 10× CLASSIFICATION
% ================================================================
fprintf('\n=============== TOP 4 FEATURE COMBINATION (10×) ===============\n');

top4 = sortedNames(1:4);
disp('Top 4 features:');
disp(top4);

X = [];
Y = [];
expectedLen = [];
      
for k = 1:nSeg
    vals = [];
    isValid = true;
                                                                                                               
    for f = 1:length(top4)
        v = m_wave_features(k).(top4{f});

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
end

X = zscore(X);  % normalize features
trainAcc_runs = zeros(nRuns,1);
testAcc_runs  = zeros(nRuns,1);

for r = 1:nRuns
    cv = cvpartition(Y,'HoldOut',holdoutRatio);
    tr = training(cv); ts = test(cv);

    Xtr = X(tr,:); Ytr = Y(tr);
    Xts = X(ts,:); Yts = Y(ts);

    Mdl = fitcknn(Xtr,Ytr,'NumNeighbors',5);

    Ypred_tr = predict(Mdl, Xtr);
    Ypred_ts = predict(Mdl, Xts);

    trainAcc_runs(r) = mean(Ypred_tr == Ytr) * 100;
    testAcc_runs(r)  = mean(Ypred_ts == Yts) * 100;

    if r == 1
        Ytrue_comb = Yts;
        Ypred_comb = Ypred_ts;
    end
end

fprintf('Train Acc (Mean ± Std): %.2f ± %.2f %%\n', mean(trainAcc_runs), std(trainAcc_runs));
fprintf('Test  Acc (Mean ± Std): %.2f ± %.2f %%\n', mean(testAcc_runs), std(testAcc_runs));

%% ================================================================
%         CONFUSION MATRIX — TOP-4 COMBINED CLASSIFIER
% ================================================================
figure;
cm = confusionchart(Ytrue_comb, Ypred_comb);
cm.Title = 'Confusion Matrix – Combined Top-4 Features';
cm.FontSize = 12;


%% ================================================================
%               GENERAL BAR PLOT – SINGLE + COMBINED
% ================================================================
allFeatureNames = [sortedNames; {'Top-4 Combined'}];
allTestMeans = [sortedVals; mean(testAcc_runs)];  % append combined top-4

figure;
bar(allTestMeans);
set(gca, 'XTick', 1:length(allFeatureNames), 'XTickLabel', allFeatureNames);
set(gca,'TickLabelInterpreter','none')
xtickangle(45);
ylabel('Mean Test Accuracy (%)');
title('Single and Combined Feature Classification Performance');
grid on;

%% ================================================================
%          CONFUSION MATRICES – SINGLE + COMBINED
% ================================================================
outputFolder = 'confusion_all';
if ~exist(outputFolder,'dir')
    mkdir(outputFolder);
end

% --- Single features ---
for i = 1:length(allFeats)
    feat = allFeats{i};
    Ytrue = results_single.(feat).Ytrue_example;
    Ypred = results_single.(feat).Ypred_example;

    figure;
    cm = confusionchart(Ytrue, Ypred);
    cm.Title = sprintf('Confusion Matrix – %s', feat);
    cm.FontSize = 12;

    saveas(gcf, fullfile(outputFolder, sprintf('confusion_%s.png', feat)));
end

% --- Combined top-4 features ---
figure;
cm = confusionchart(Ytrue_comb, Ypred_comb);
cm.Title = 'Confusion Matrix – Combined Top-4 Features';
cm.FontSize = 12;

saveas(gcf, fullfile(outputFolder, 'confusion_combined_top4.png'));

fprintf('\nAll confusion matrices saved in folder: %s\n', outputFolder);
fprintf('General bar plot created for single and combined features.\n');

