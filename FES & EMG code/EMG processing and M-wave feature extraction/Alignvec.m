% @TUM/ITR .10.2025
function [M_a,V] = Alignvec(M,V)

% [M_a,V] = alignvec(M,V)
% This function aligns matrix M to Vtor V
%
% Input
% M   : Matrix M (L*N) which should be aligned with vector V
% V   : Vector V (1*N) which is reference and M will be aligned to.
%
% Output
% M_a : Aligned matrix M (L*N)
% V   : Vector V (1*N) which is reference and M will be aligned to.

M_a=M;

for i=1:size(M,1)
    %     [~,~,D] = alignsignals(M(i,:),V);
    D = finddelay(M(i,:),V); % it is faster than alignsignals
    if        D>0
        M_a(i,:)=[M(i,end-D+1:end),M(i,1:end-D)];

    elseif D<0
        M_a(i,:)=[M(i,-D+1:end),M(i,1:-D)];
    end
end

end