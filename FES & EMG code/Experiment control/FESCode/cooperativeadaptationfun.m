% @TUM/ITR .10.2025
function  alphaIndex=cooperativeadaptationfun(CooperativeError,j,alphaIndex, numtrials)

cooperativeErrorcahnge = ( CooperativeError(j-1)-CooperativeError(j-2) ) / CooperativeError(j-2);

if cooperativeErrorcahnge > 0.05
    alphaIndex=min(alphaIndex+1, numtrials);
elseif cooperativeErrorcahnge < -0.05
    alphaIndex=max(alphaIndex-1, 1);
end

end