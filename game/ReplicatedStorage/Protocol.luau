local Money=if script then require(script.Parent.Money) else require("./Money")
-- Net.Request(requestId, verb, parameter) -> Reply(id, personalState, event, data).
-- Price, slot count, earnings and loot are always derived from server state.
local P={Snapshot="Snapshot",StartSlots=12,MaxSlots=30,MaxZone=20,LaserRailX=10,CacheRailX=10,CacheStep=12,TurbineRailX=10,TurbineStep=16}
-- The extended meadow spans 152 studs. Beyond it each metre is one stud.
function P.trackLength(meters)
	return if meters<60 then meters*152/60 else meters+92
end
-- Fixed global windows [00,05), [15,20), [30,35), [45,50) on the shared clock.
function P.starfall(stamp)
	local phase = stamp%900
	return phase<300, (if phase<300 then 300 else 900)-phase
end
function P.flightDuration(d,quick)
	local seconds=2.05+math.min(d,779)/113+math.max(0,d-779)/305
	return if quick then math.min(seconds,3) else seconds
end
function P.flightProgress(t)
 return t+.23*t*(1-t)
end
-- Reveal one multiplier geometrically from the minimum (.5) up to the
-- actual roll. The landing value is copied exactly, including active boosts.
function P.flightStages(zones,landing,finalLuck,mult)
	local stages={}
	for i=1,landing or P.MaxZone do
		local z=zones[i]
		local value=z.luck
		if finalLuck then
			if i==landing then
				value=finalLuck
			else
				local t=(i-1)/(landing-1)
				value=finalLuck*(z.luck/zones[landing].luck)*(.5/mult)^(1-t)
			end
		end
		stages[i]={P.trackLength(z.start),z.name,value}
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
-- NeuroGarden.Launch.Launch spans Z = -8..0. The white approach is on the +Z side.
local launchZ=-4
function P.onLaunchPad(position)
	return math.abs(position.X)<=46 and math.abs(position.Y-7)<=7 and math.abs(position.Z-launchZ)<=4
end
function P.launchCFrame(plotId)
	return CFrame.new((plotId%5-2)*2,7.4,launchZ)
end
function P.valid(x,z)
	return math.abs(x)<=34 and z>=-21 and z<=26
end
function P.auto(i)
	return ((i-1)%6-2.5)*10,22-math.floor((i-1)/6)*10
end
function P.power(t,extension)
	local half=.1+math.clamp(extension or 0,0,.2)
	return math.clamp(1-math.max(0,math.abs(t%2-1)-half)/(1-half),0,1)
end
-- The server supplies the reachable range and measures the timing itself.
-- A soft throw still reaches the valley at any training level.
function P.throwMeters(reach,strength)
	local distance=reach*(.6+.4*strength)
	if strength<.5 and reach>50 then distance=30+strength*2*(reach*.8-30) end
	return math.floor(distance)
end
-- Invert the two halves of the meter for the highlighted target band.
-- Pass the unrounded training range and the zone's inclusive bounds.
function P.targetPower(distance,zoneMin,zoneMax)
	local reach=math.min(distance,zoneMax)
	if zoneMin<=30 then return 0 end
	if reach<=zoneMin then return 1 end
	local power=if zoneMin<=reach*.8 then (zoneMin-30)/(2*(reach*.8-30))
		else (zoneMin/reach-.6)/.4
	-- Rounding near the boundary must not make a highlighted hit land a metre short.
	if P.throwMeters(reach,power)<zoneMin then power+=1e-12 end
	return math.clamp(power,0,1)
end
-- Travel and presentation are independent. Never suppress a special reveal.
function P.briefResult(data)
	return data.quick==true and not data.fresh and not data.first and data.row.skin==1
		and not data.row.giant and data.category<5 and #data.wins==0
end
function P.compact(x)
	if type(x)=="table" then return Money.format(x) end
	if x<0 then return "-"..Money.format(Money.from(-x)) end
	return Money.format(Money.from(x))
end
function P.xpRate(x)
	if x>=1000 then return P.compact(x) end
	return (string.format("%.2f",x):gsub("0+$",""):gsub("%.$",""))
end
return table.freeze(P)
