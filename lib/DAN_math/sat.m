function y = sat(x,limit)
[a,b] = size(x);
[c,d] = size(limit);

y = zeros(a,b);
if c == a && d == b
	for i = 1:a
		for j = 1:b
			if abs(x(i,j)) > limit(i,j)
				y(i,j) = limit(i,j)*sign(x(i,j));
			else
				y(i,j) = x(i,j);
			end
		end
	end

elseif c == a && d == 1
	for i = 1:a
		for j = 1:b
			if abs(x(i,j)) > limit(i,1)
				y(i,j) = limit(i,1)*sign(x(i,j));
			else
				y(i,j) = x(i,j);
			end
		end
	end

elseif c == 1 && d == b
	for i = 1:a
		for j = 1:b
			if abs(x(i,j)) > limit(1,j)
				y(i,j) = limit(1,j)*sign(x(i,j));
			else
				y(i,j) = x(i,j);
			end
		end
	end

elseif c == 1 && d == 1
	for i = 1:a
		for j = 1:b
			if abs(x(i,j)) > limit
				y(i,j) = limit*sign(x(i,j));
			else
				y(i,j) = x(i,j);
			end
		end
	end

else
	errmsg = 'sat.m :: Dimension Error!';
	error(errmsg);
end
