function gmst = GMSTime( jd )

%-------------------------------------------------------------------------------
%   Greenwich mean sidereal time - the angle between the Greenwich Meridian
%   and the Vernal Equinox.
%-------------------------------------------------------------------------------
%   Form:
%   gmst = GMSTime( jd )
%-------------------------------------------------------------------------------
%
%   ------
%   Inputs
%   ------
%   jd              (1,1)   Julian date UT (day)
%
%   -------
%   Outputs
%   -------
%   gmst            (1,1)   Greemwich mean sidereal time (deg)
%
%-------------------------------------------------------------------------------



if( nargin == 0 )
  jd = Date2JD;
end
	
% Julian days at 0h UT
%---------------------
jd0h = R2P5( jd );
	
tu   = (jd0h - 2451545) / 36525;
	
% This organization maximizes the precision
%------------------------------------------
gmst = (((0.093104 - 6.2e-6*tu).*tu + 8640184.812866).*tu + 24110.54841);

% Account for earth rotation
%---------------------------
gmst = gmst/86400  + (jd-jd0h)./MSidDay(jd);
     
% Limit to the range 0 to 360 deg
%--------------------------------
gmst = rem( gmst*360, 360 );

if( gmst < 0 )
  gmst = gmst + 360;
end
