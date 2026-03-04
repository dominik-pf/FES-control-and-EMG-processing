% @TUM/ITR .10.2025
function D = EMG_unpack(data,param)
idx.n = size(data,2);
d8 = uint8(data);

idx.newline = find(d8==10); %% ACQPackage / EndPackage
idx.newdata = find(d8==13); % new data line
idx.time_temp = find(d8(5:end-(3+4*param.noch))==46)+4; % always use the timestamp to navigate

if ~isempty(idx.time_temp)
    %     c = d8(idx.time_temp-4)==10|d8(idx.time_temp-4)==13;
    %     c2 = d8(idx.time_temp+3+4*param.noch)==13;
    %     idx.time = idx.time_temp(c+c2==2);
    %     c = d8(idx.time_temp-4)==10|d8(idx.time_temp-4)==13;
    %     c2 = d8(idx.time_temp+35)==13;
    %     c3 = d8(idx.time_temp+3)==32;
    %     idx.time = idx.time_temp(c+c2+c3==3);

    %     c(1,:) = d8(idx.time_temp-4)==10|d8(idx.time_temp-4)==13;
    %     c(2,:) = d8(idx.time_temp+35)==13;
    %     c(3,:) = d8(idx.time_temp+3)==32;
    %     c(4,:) = d8(idx.time_temp+7)==32;
    %     c(5,:) = d8(idx.time_temp+11)==32;
    %     c(6,:) = d8(idx.time_temp+15)==32;
    %     c(7,:) = d8(idx.time_temp+19)==32;
    %     c(8,:) = d8(idx.time_temp+23)==32;
    %     c(9,:) = d8(idx.time_temp+27)==32;
    %     c(10,:) = d8(idx.time_temp+31)==32;
    %     idx.time = idx.time_temp(sum(c)==10);

    c(1,:) = d8(idx.time_temp-4)==10|d8(idx.time_temp-4)==13;
    c(2,:) = d8(idx.time_temp+35)==13;
    for ii=1:param.noch
        c(2+ii,:)= d8(idx.time_temp+4*param.noch-1)==32;
    end
    idx.time = idx.time_temp(sum(c)==2+param.noch);



    if idx.time(end) +2+4*param.noch <= idx.n % check if the last entry has the ful data
        n_data = length(idx.time);
    else
        n_data = length(idx.time)-1;
    end

    D.time = nan(n_data,1);
    D.v_ch = nan(n_data,param.noch);

    for j = 1:n_data

        idx.dot = idx.time(j);

        ms = d8(idx.dot-3:idx.dot-1);  % 3 bypes
        mcs = d8(idx.dot+1:idx.dot+2); % 2 bypes
        %         ch1 = d8(idx.dot+4:idx.dot+6); % space+3 bypes
        for ii=1:param.noch
            ch{ii}= d8(idx.dot+ii*4:idx.dot+ii*4+2);
        end
        %         ch2 = d8(idx.dot+8:idx.dot+10);
        %         ch3 = d8(idx.dot+12:idx.dot+14);
        %         ch4 = d8(idx.dot+16:idx.dot+18);
        %         ch5 = d8(idx.dot+20:idx.dot+22);
        %         ch6 = d8(idx.dot+24:idx.dot+26);
        %         ch7 = d8(idx.dot+28:idx.dot+30);
        %         ch8 = d8(idx.dot+32:idx.dot+34);

        %% time
        dm = dec2hex(ms,2);
        millisec = hex2dec([dm(1,:),dm(2,:),dm(3,:)]); % 3 bypes

        dm = dec2hex(mcs); % 2 bypes
        microsec =  hex2dec([dm(1,:),dm(2,:)]);

        D.time(j,1) =  millisec + microsec/1000;

        %         if j>1
        %             if   D.time(j,1)-D.time(j-1,1)>10
        %                 j
        %             end
        %         end

        %% channels
        for ii=1:param.noch
            D.v_ch(j,ii) = get_voltage(ch{ii},param);
        end
        %         D.v_ch(j,1) = get_voltage(ch1,param);
        %         D.v_ch(j,2) = get_voltage(ch2,param);
        %         D.v_ch(j,3) = get_voltage(ch3,param);
        %         D.v_ch(j,4) = get_voltage(ch4,param);
        %         D.v_ch(j,5) = get_voltage(ch5,param);
        %         D.v_ch(j,6) = get_voltage(ch6,param);
        %         D.v_ch(j,7) = get_voltage(ch7,param);
        %         D.v_ch(j,8) = get_voltage(ch8,param);
    end
else
    D.time = [];
    D.v_ch = [];
end
