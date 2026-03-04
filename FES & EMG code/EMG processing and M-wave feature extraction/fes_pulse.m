% @TUM/ITR .10.2025
function varargout = fes_pulse(what, varargin)
switch what
    case "find" %[tm, idx] = fes_pulse("find", x, param);
        x = varargin{1};
        param = varargin{2};
        x_filt = bibutter(x, param.emg.fs, [200,500]*2/3,'bandpass');
        xd = diff(x_filt)/param.emg.fs;
        xd_n = xd/std(xd);
        c1 = xd_n<2;
        c2 = xd_n<-2;

        c3  = find(c1(1:end-1)+c2(2:end)==2);
        c3d = diff(c3);
        frame_pulse = c3(c3d>param.pulse.frame)-3;
        tm = nan(length(x_filt),1);
        idx = tm;
        for j = 1:length(frame_pulse)
            frame_clock = frame_pulse(j):frame_pulse(j)+param.pulse.frame*2;
            frame_clock = frame_clock(frame_clock>0);
            tm(frame_clock,1) = (frame_clock-frame_clock(1))/param.emg.fs;
            idx(frame_clock,1) = j;
        end
        varargout{1} = tm;
        varargout{2} = idx;
    case "extract" %[P, C] = fes_pulse("extract", x, param, idx)
        x = varargin{1};
        param = varargin{2};
        idx = varargin{3}; % pulse number

        frame = 1:length(x);
        t_idx = unique(idx(~isnan(idx))); % get unique pulse number
        t_idx_n = size(t_idx,1);

        P = nan(param.pulse.frame*2,t_idx_n);
        C = P;

        for j = 1:t_idx_n
            frame_pulse = idx(:,1) == t_idx(j);
            frame_n = sum(frame_pulse);
            P(1:frame_n,j) = x(frame_pulse,1);
            C(1:frame_n,j) = frame(frame_pulse);
        end

        varargout{1} = P(1:param.pulse.frame*2,1:t_idx_n);
        varargout{2} = C(1:param.pulse.frame*2,1:t_idx_n);
    case "build"
        x = varargin{1};
        P = varargin{2};
        C = varargin{3};

        x2 = nan(size(x));

        C2  = C(~isnan(C));
        P2  = P(~isnan(C));
        x2(C2(:)) = P2(:);
        varargout{1} = x2;
    case "envelop"
        x = varargin{1};
        param = varargin{2};
        idx = varargin{3};
        
        x2 = x.^2;
        idx = idx < 0.01; %blanking of 10 ms
        x2(idx,1) = nan;
        dl = size(x2, 1);

        f_start = 1:param.af.envelop_n:dl-param.af.envelop_n;
        f_end = param.af.envelop_n-1:param.af.envelop_n:dl;

        f_size = size(f_start,2);
        for i = 1:f_size
            frame = f_start(i):f_end(i);
            temp = x2(frame);
            x3(i,1) = median(temp(~isnan(temp)));
        end

        f = round(mean([f_start;f_end]));
        FF = griddedInterpolant(f,x3);
        FF.Method = "makima";
        x_env = FF(1:dl)';
        varargout{1} = x_env;
    case "plot" %h = fes_pulse("plot", P, param)
        P = varargin{1};
        param = varargin{2};
        pt = ((1:size(P,1))-3)/param.emg.fs;
        h = plot(pt, P);
        h(1).Parent.ColorOrder = jet(size(P,2));
        varargout{1} = h;
end