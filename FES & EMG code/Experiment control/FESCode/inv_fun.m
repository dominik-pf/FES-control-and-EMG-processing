% @TUM/ITR .10.2025
function [out,resedue]=inv_fun(inp, last_input,s)
global G
[out,resedue]=lsqnonlin(@fun,last_input,0,1,G.lsqoptions);
% [out,resedue]=lsqnonlin(@fun,last_input,0,1);
    function y=fun(Amp_Data)
        y=ppval(s,Amp_Data)-inp;
        %         y=spline(Ampn2,MeanT2,Amp_Data)-inp;
    end
end