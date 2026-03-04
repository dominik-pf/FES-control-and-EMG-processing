# Toward Automated EMG-Based FES Calibration: Detection of FES-Induced Functional Movements

This work was focused on the investigation of M-wave (recorded via EMG) based gesture classification of FES-induced movements.


!! Original code: @TUM/ITR !!

General pipeline:
1. Turn on all devices
2. Start program for EMG recording, webcam recording, QTM
3. run experiment control
4. (if experiment is interrupted: use "Stop_all_recording" to stop all devices)
5. label gestures induced during experiment
6. use script in "EMG processing and M-wave feature extraction" to process data
7. use code in "Gesture Classification" to analyze classification possibilities

"Experiment control" contains the code to control the experiment

Main control code: ("Activate_all_electrodes" / "Multiple_Gestures_Experiment_Control" / "Automatic_Experiment_Control")
- before code can be run config. files have to be updated to your settings
- starts and stops recording of EMG and Webcam (Webcam script and EMG recording need to run before starting the control script)
- creates timestamps for processing of EMG and for gesture labeling
- activates FES stimulation 
- saves FES data (including: time, number of blocks, number of stimulation patterns per block, active/resting flag, active electrodes, stimulation amplitude)
- saves EMG data (including: number of channels, number of blocks, number of stimulation patterns per block, timestamps)
=> data is saved in "FESData" folder

"Activate_all_electrodes":
- activates each cathode seperatly at a given amplitude and anode-set
- can be used for manual search of hand movements
- IP and port for EMG device have to be syncronized
- camera recording resolution can be changed in the script

"Multiple_Gestures_Experiment_Control":
- manually searched FES configurations and corresponding "ideal" label are input
- script randomly activates each configuration once per block
- multiple blocks are executed
- IP and port for EMG device have to be syncronized
- camera recording resolution can be changed in the script

"Automatic_Experiment_Control":
- maximum and minimum amplitude for stimulation are input
- considered electrodes and anode are manually selected
- script activates each electrode once for every amplitude
=> #FES stimulations per block = #electrodes * #amplitudes
- multiple blocks are executed
- IP and port for EMG device have to be syncronized
- camera recording resolution can be changed in the script

"Stop_all_recording":
- run if experiment is interrupted
- sends a stop command to all devices
- IP and port address must be synchronized

"ReHybWebCamera" (in WebCam):
- can be used as Webcam control script
- needs to run before Main control code is started
- ip and port address might need changing
- IP and ports can be changed in the WebCameraAppConfig.json file

(additional code is needed for a correct function)


"EMG processing and M-wave feature extraction" contains the code for EMG and M-wave processing as well as M-wave feature extraction

Main code: ("main_EMG" / "main_EMG_Automatic")
- process EMG data recorded
- split the signal into segments corresponding to each FES stimulation pattern
- needs EMG data saved in the experiment control to segment the data
- additionally needs manually labeled gesture table

"main_EMG": (can be used without manual labels)
- segments the EMG data
- extract M-wave features
- output: M-wave features with corresponding "ideal" gesture label
- manual labeling has to be added seperatly

"main_EMG_Automatic":
- needs manually labeled gesture list
- segments the EMG data
- extract M-wave features
- output: M-wave features with corresponding gesture label

(additional code is needed for a correct function)

"Gesture Classification" contains the code for classifier and feature selection as well as code to test the m-wave based classification possibilities

To use the classification codes first the M-wave features must be calculated using the EMG processing script 
Input to the classifier script: m_wave_features_FILE_NAME.mat


"clustering_mwave_fingerangle_temp3_1":
- compares single features on basis of an KNN classifier 
- takes best 4 as a feature set and tests KNN model again
- used for an initial comparison 

"ClassificationLearnerData": 
- creates data in workspace, that can be used in the classification learner app 
- useful to test multiple classification models

"Classifier_selection":
- compares 5 different classification models on gesture classification performance

"feature_selection":
- trains and tests a KNN classifier on different feature combinations
- gives a list of sorted feature sets with average accuracy

"M_wave_Classifier_BaggedTrees":
- uses Bagged Tree model as classifier 
- used for "manual experiment"

"M_wave_Classifier_BaggedTrees_for_Rand":
- uses Bagged Tree model as classifier 
- used for "automatic experiment"
- (as for automatic experiment a different gesture set was found for each participant, the gestures have to be updated each time)

