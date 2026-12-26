-- Match common lines within a bounded window. A distant match can appear as
-- deletion + insertion. Every changed line retains its original line number.
return function(before, after, step)
	local function split(s)
		local list = {}
		local pos = 1
		while true do
			local e = s:find("\n", pos, true)
			table.insert(list, s:sub(pos, e and e-1 or -1))
			step(#list)
			if not e then return list end
			pos = e+1
		end
	end
	local a,b = split(before),split(after)
	local out,i,j = {},1,1
	local function emit(op,idx,line)
		table.insert(out,{op=op,number=idx,line=line})
		step(#out)
	end
	while i <= #a or j <= #b do
		if a[i] == b[j] then
			i += 1
			j += 1
			step(i)
			continue
		end
		local left,right = {},{}
		local di,dj = math.min(64,#a-i+1),math.min(64,#b-j+1)
		if di > 0 and dj > 0 then
			local cost = math.huge
			for k = 0,63 do
				local x,y = a[i+k],b[j+k]
				if x then left[x] = left[x] or k end
				if y then right[y] = right[y] or k end
				if x and right[x] and k+right[x] < cost then
					di,dj,cost = k,right[x],k+right[x]
				end
				if y and left[y] and k+left[y] < cost then
					di,dj,cost = left[y],k,k+left[y]
				end
				if k >= cost then break end
			end
		end
		for _ = 1,di do emit("-",i,a[i]) i += 1 end
		for _ = 1,dj do emit("+",j,b[j]) j += 1 end
	end
	return out
end
