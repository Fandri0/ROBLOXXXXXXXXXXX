-- Net.Request(requestId, verb, parameter) -> Reply(id, personalState, event, data).
-- Price, slot count, earnings and loot are always derived from server state.
local P={Snapshot="Snapshot",StartSlots=12,MaxSlots=30,MaxZone=7,LaserRailX=10,CacheRailX=10,CacheStep=12,TurbineRailX=10,TurbineStep=16}
-- The extended meadow spans 152 studs. Beyond it each metre is one stud.
function P.trackLength(meters)
	return if meters<60 then meters*152/60 else meters+92
end
function P.flightStages(zones)
	local stages={}
	for i=1,P.MaxZone do
		local z=zones[i]
		stages[i]={P.trackLength(z.start),z.name,z.luck}
	end
	return stages
end
function P.stageAt(stages,studs)
	for i=#stages,2,-1 do
		if studs>=stages[i][1] then return i end
	end
	return 1
end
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

