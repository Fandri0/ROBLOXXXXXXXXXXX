-- Net.Request(requestId, verb, parameter) -> Reply(id, personalState, event, data).
-- Price, slot count, earnings and loot are always derived from server state.
local P={Snapshot="Snapshot",StartSlots=12,MaxSlots=30,MaxZone=3}
function P.plotName(i)
	return if i==1 then "Garden" else "Garden_"..i
end
function P.origin(i)
	local x=({0,-88,88,-176,176})[(i-1)%5+1]
	return CFrame.new(x,4,88+math.floor((i-1)/5)*100)*CFrame.Angles(0,math.pi,0)
end
function P.valid(x,z)
	return math.abs(x)<=34 and z>=-21 and z<=26
end
function P.auto(i)
	return ((i-1)%6-2.5)*10,22-math.floor((i-1)/6)*10
end
function P.power(t)
	return math.clamp(1-math.max(0,math.abs(t%2-1)-.1)/.9,0,1)
end
function P.compact(x)
	if x<1000 then return tostring(math.floor(x*10+.00001)/10) end
	local k=math.min(4,math.floor(math.log10(x)/3))
	return string.format("%.2f",math.floor(x/1000^k*100)/100):gsub("0+$",""):gsub("%.$","")..({"K","M","B","T"})[k]
end
return table.freeze(P)

