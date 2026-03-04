% @TUM/ITR .10.2025
function D = readdata(main, file)
    % close all, clear all, clc
    fpath.main = main;

    
    % sllow down the computer:
    fpath.file = file;

    
    fpath.full_file = fullfile(fpath.main,fpath.file);
    
    param.gain = 1;
    
    param.bits = 24;
    
    param.noch = 8;
    
    T2 = readtable(fpath.full_file);

    data = T2.int8(:,1)';
    
    D = EMG_unpack(data,param);
    
    % plot time
    figure,
    plot([D.time],'-o');
    
    % % plot each channel individually
    % % figure,
    % % for i=1:param.noch
    % %     subplot(4,2,i)
    % %     plot([D.v_ch(:,i)]);
    % % end
    % 
    % % plot all channels in one
    % % figure, plot(D.v_ch)
    % % legend('Ch1','Ch2','Ch3','Ch4','Ch5','Ch6','Ch7','Ch8')
    % 
    % d8 =uint8(data);
    % % 
    % txt = char(d8);
    % 
    % % disp(txt)
    % %%
    % a = find(d8==46);
    % 
    % for i = 1:length(a)
    % 
    %     S(:,i) = d8(a(i)-3:a(i)+2);
    % 
    % %     dm = dec2hex(S(1:3,i),2);
    % %     millisecnew = hex2dec([dm(1,:),dm(2,:),dm(3,:)]); % 3 bypes
    % % 
    % %     if i>1
    % %         if (millisecnew-milisecold)>10
    % %             millisecnew-milisecold
    % %             i
    % %         end
    % %     end
    % % 
    % %     milisecold=millisecnew;
    % % 
    % %     if i>1
    % % 
    % %         if S(3,i)-S(3,i-1) >1
    % %             hex2dec([uint8('87'),uint8('72'),uint8('46')])- hex2dec([uint8('87'),uint8('73'),uint8('46')]);
    % %         end
    % %     end
    % 
    % 
    % end
    % 
    % 
    % % disp(S)
    % %%
    % dt=diff(D.time);
    % 
    % dt2=dt(dt<10000);
    % dt3=dt2(dt2>-10000);
    % % figure,
    % % plot(dt)
    % % figure,
    % % plot(dt3)
end