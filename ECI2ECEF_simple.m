function R = ECI2ECEF_simple(jD)
degToRad = pi/180;

% T = JD2T(Date2JD);
T = (jD - 2451545) / 36525;

% g = EarthRot(T);
gMST = GMSTime(36525*T + 2451545);
gAST = 0.01745329251994*gMST; % Convert to radians
	
sGAST = sin( gAST );
cGAST = cos( gAST );

g     = [cGAST, sGAST, 0; -sGAST, cGAST, 0; 0, 0, 1];

% n = EarthNut(T);
[deltaPsi,deltaEps] = NutDelta( T );

eps0 = 23.439291 + ((5.03e-07*T - 1.6e-07)*T - 0.0130042)*T;
eps0 = 1.e-6*floor(eps0*1.e6);

epsT  = eps0 + deltaEps;

cdpsi = cos(deltaPsi*degToRad);
sdpsi = sin(deltaPsi*degToRad);
ceps0 = cos(    eps0*degToRad);
seps0 = sin(    eps0*degToRad);
cepsT = cos(    epsT*degToRad);
sepsT = sin(    epsT*degToRad);

n = [cdpsi,-sdpsi*ceps0,-sdpsi*seps0;...
     sdpsi*cepsT,cdpsi*cepsT*ceps0+sepsT*seps0,cdpsi*cepsT*seps0-sepsT*ceps0;...
     sdpsi*sepsT,cdpsi*sepsT*ceps0-cepsT*seps0,cdpsi*sepsT*seps0+cepsT*ceps0];

% p = EarthPre(T);	
zeta   = (0.6406161 + (8.390e-5 + 5.00e-6*T)*T)*T*degToRad;
z      = (0.6406161 + (3.041e-4 + 5.10e-6*T)*T)*T*degToRad;
theta  = (0.5567530 - (1.185e-4 + 1.16e-5*T)*T)*T*degToRad;
	
czeta  = cos( zeta  );
szeta  = sin( zeta  );
cz     = cos( z     );
sz     = sin( z     );
ctheta = cos( theta );
stheta = sin( theta );

p = [czeta*ctheta*cz-szeta*sz,-szeta*ctheta*cz-czeta*sz,-stheta*cz;...
     czeta*ctheta*sz+szeta*cz,-szeta*ctheta*sz+czeta*cz,-stheta*sz;...
     czeta*stheta,-szeta*stheta,ctheta];

R = g*n*p;