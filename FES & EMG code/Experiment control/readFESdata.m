% @TUM/ITR .02.2026
%script that loads FES
close all

load('FESData\004Rand_1\FES_004Rand_1_4_2026_February_11_02_48_56.mat');

idx = [true, (diff(FESData.cathodNo)~=0)|(diff(FESData.amp)~=0)];

Stimulation_Number = FESData.K(idx);
Cathode_number = FESData.cathodNo(idx);
Anode_number = FESData.anodeNo(idx);
Amplitude = FESData.amp(idx);

FES_stim_config = [Stimulation_Number; Cathode_number; Anode_number; Amplitude]';


% this only works for single cathode - anode configurations
% figure
% subplot(3,1,1)
% plot(FESData.t,FESData.amp)
% xlabel('time')
% ylabel('Amplitude')
% subplot(3,1,2)
% plot(FESData.t,FESData.ActivegeneralFlg*.06,'r')
% xlabel('time')
% ylabel('Active Flag')
% subplot(3,1,3)
% plot(FESData.t,FESData.cathodNo)
% xlabel("time")
% ylabel("Cathode Number")