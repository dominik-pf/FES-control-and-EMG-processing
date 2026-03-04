% @TUM/ITR .10.2025
%% butterworth filter
function out = bibutter(varargin)
d = varargin{1};
fs=varargin{2};%sampling frequency

if nargin ==3
    fc=varargin{3};%cut-off frequency of filter
    ftype = 'low';
else
    fc=varargin{3};
    ftype = varargin{4};
end
[r,c]=size(d);

ind=1:r*c;
ix=~isnan(d); % <- compute the logical array once...
ixn=isnan(d); % <- compute the logical array once...
d_new=reshape(interp1(ind(ix),d(ix),ind,'linear',1),r,c);

if isnan(d(1,1))
    e = find(~isnan(d),1,'first');
    d_new(1:e,:) = repmat(d(e,:),e,1);
end

%%% filter the filled data
n = 2;%order of filter
fnorm = fc/(fs/n);
[b,a] = butter (n, fnorm,ftype);
out = filtfilt(b, a, d_new);
out(ixn) = nan;

end