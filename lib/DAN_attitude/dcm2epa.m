function [l, phi] = dcm2epa(R)
eigval_R = eig(R);
[eigvec_R, ~] = eig(R); 
l = eigvec_R(:,eigval_R > 1-1e-13);
cphi_R = 0.5*(R(1,1)+R(2,2)+R(3,3)-1); 
phi = acos(cphi_R);

if phi == 0
	l = [1;0;0];
end