% @TUM/ITR .10.2025
%seperate data
% Calib=splineFun(Data)
% save("Calib","Calib");
function  Calib=splineFun(Data)

time=[0:5:105];
disp('1')

Data.t=Data.time;

[~,indexend]=min(abs(Data.t-110));
Data.t=Data.t(1:indexend+1);
Data.FESAmp=Data.FESAmp(1:indexend+1);
Data.torque=Data.torque(1:indexend+1);
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
for i=1:length(time)
    [mint(i),indx(i)]=min(abs(Data.t-time(i)));
end
indx(length(time)+1)=length(Data.t)-1;

for i=1:length(time)
    Amp(i)=Data.FESAmp(indx(i)+1);
    Analyze{i}.Amp= Amp(i);
    MeanT(i)=mean(Data.torque(indx(i):indx(i+1)));
    Analyze{i}.MeanT= MeanT(i);
    a=Data.FESAmp(indx(i)+1);
end

AmpMin=min(Amp);
AmpMax=max(Amp);

Calib.AmpMin=AmpMin;
Calib.AmpMax=AmpMax;
Calib.AmpRange=AmpMax-AmpMin;

k=0;
for i=1:length(time)
Ampn(i)=(Amp(i)-AmpMin)/(AmpMax-AmpMin);
Analyze{i}.Ampn= Ampn(i);

if Ampn(i)>0 || i==1
    k=k+1;
    Ampn2(k)= Ampn(i);
    MeanT2(k)=MeanT(i);
end

end
% % splinetool(Ampn2,MeanT2);
figure;
plot(Ampn2,MeanT2,'*');
% 
Calib.s=spline([Ampn2],[MeanT2]);
% % p=ppval(s,0.9)
% 
% desirable=-0.8;
% controlsignallaststep=0.5;
% [guess, resedue] = inv_fun(desirable,controlsignallaststep,s)
% 
% function [out,resedue]=inv_fun(inp, last_input,s)
% [out,resedue]=lsqnonlin(@fun,last_input,0,1);
%     function y=fun(Amp_Data)
%         global GPModel
%         y=ppval(s,Amp_Data)-inp;
% %         y=spline(Ampn2,MeanT2,Amp_Data)-inp;
%     end
% end

%% Model

% figure,
% subplot(2,1,1);plot(Data.t,-Data.torque);
% subplot(2,1,2);plot(Data.t(1:end-1),Data.FESAmp);
Data.FESAmpn2=ppval(Calib.s,(Data.FESAmp-AmpMin)/(AmpMax-AmpMin));
% figure,
% subplot(2,1,1);plot(Data.t,-Data.torque);
% subplot(2,1,2);plot(Data.t(1:end-1),-Data.FESAmpn2);
%%
Ts=0.02;
Data.time_50Hz=[Ts:Ts:Data.t(end-1)];
Data.torque_50Hz=interp1(Data.t(1:end-1),Data.torque(1:end-1),Data.time_50Hz);
Data.FESAmpn2_50Hz=interp1(Data.t(1:end-1),Data.FESAmpn2(1:end-1),Data.time_50Hz);

z = iddata(Data.torque_50Hz',Data.FESAmpn2_50Hz',0.02);

tf2=tfest(z,2)
[y t x]=lsim(tf2,Data.FESAmpn2_50Hz,Data.time_50Hz)

sysd = c2d(tf2,Ts);

figure,
subplot(2,1,1);plot(Data.time_50Hz, Data.torque_50Hz);hold on
plot(Data.time_50Hz, y,'--r');
subplot(2,1,2);plot(Data.time_50Hz, Data.FESAmpn2_50Hz);hold on

sysd = setmpcsignals(sysd,'MO',1);
Calib.MPCobj = mpc(sysd);
% Calib.MPCobj.Optimizer.UseSuboptimalSolution = true;
% Calib.MPCobj.Optimizer.ActiveSetOptions.MaxIterations = 3;

Calib.MPCobj.MV = struct('Min',min(Data.FESAmpn2_50Hz),'Max',0);

Calib.xc=mpcstate(Calib.MPCobj);


% for i=1:length(Data.torque_50Hz)-2
%             rr= Data.torque_50Hz(i);
% % yy(i)=ympc(i);
%     [mv,info]=mpcmove(MPCobj,xc,yy(i),rr');
%                 ympc(i+1)=info.Yopt(1,1);
%                 u(i+1)=mv;
%                 Y(i+2)=1/b(1)*(-b(2)*Y(i+1)-b(3)*Y(i)+ a(2)*u(i+1) + a(3)*u(i))+0.2;
%             yy(i+1)=Y(k+2);
% end
end