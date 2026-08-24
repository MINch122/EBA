function OCV = SOCtoOCV_intpl(SOC, array0)

if (SOC < 0) || (SOC > 1)
	if (SOC < 0)
		warning("Battery is EMPTY!!!!!!\n");
		OCV = -1;
		return
	end
	% error("Error in SOCtoOCV_intpl::Out of input range!\n");
end

SOC_arr = array0(:,1);
if SOC_arr(1) == SOC
	OCV = array0(1,2);
elseif SOC_arr(end) == SOC
	OCV = array0(end,2);
elseif SOC_arr(end) < SOC
	SOC_lo = SOC_arr(end);
	SOC_up = 1;
	OCV_lo = array0(end,2);
	OCV_up = 4.2;

	OCV = (OCV_up - OCV_lo)/(SOC_up - SOC_lo)	* (SOC - SOC_lo) + OCV_lo;

else

	for i = 2:length(SOC_arr)
		if SOC_arr(i) > SOC
			SOC_lo = SOC_arr(i-1);
			SOC_up = SOC_arr(i);
			OCV_lo = array0(i-1,2);
			OCV_up = array0(i,2);

			break;
		end
	end

	OCV = (OCV_up - OCV_lo)/(SOC_up - SOC_lo)	* (SOC - SOC_lo) + OCV_lo;

end

end