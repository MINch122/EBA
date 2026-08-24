function R = epa2dcm(l,phi)
l1 = l(1);
l2 = l(2);
l3 = l(3);
c = cos(phi);
s = sin(phi);
R = [l1*l1*(1-c)+c, l1*l2*(1-c)+l3*s, l1*l3*(1-c)-l2*s;
    l2*l1*(1-c)-l3*s, l2*l2*(1-c)+c, l2*l3*(1-c)+l1*s;
    l3*l1*(1-c)+l2*s, l3*l2*(1-c)-l1*s, l3*l3*(1-c)+c];