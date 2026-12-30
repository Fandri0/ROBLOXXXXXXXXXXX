-- Server-side, use with Balance. No networking or persistence in this module.
local B = if script then require(script.Parent.Balance) else require("./Balance")
local Money=if script then require(game.ReplicatedStorage.Money) else require("../ReplicatedStorage/Money")
local Protocol=if script then require(game.ReplicatedStorage.Protocol) else require("../ReplicatedStorage/Protocol")
local lastZone = B.zones[#B.zones]
local E = { MaxXP=lastZone.nextXP, MaxDistance=lastZone.stop-1 }
local function numberOk(n)
 return type(n)=="number" and n==n and math.abs(n)<math.huge
end
-- Keep fractional metres until the timing multiplier has been applied.
function E.Reach(xp)
 assert(numberOk(xp),"Invalid training XP")
 xp=math.clamp(xp,0,E.MaxXP)
 for _,z in ipairs(B.zones) do
  if xp<z.nextXP then
   local a=if z.id==1 then 50 else z.start
   return math.min(E.MaxDistance,a+(z.stop-a)*(xp-z.xp)/(z.nextXP-z.xp))
  end
 end
 return E.MaxDistance
end
-- Old clients sent only the reduced motion boolean. Never take power,
-- distance, landing zone or flight speed from the request.
function E.ThrowOptions(request,xp,hasThrown)
	if request==nil or type(request)=="boolean" then return nil,request==true end
	if type(request)~="table" or (request.still~=nil and type(request.still)~="boolean") then
		return nil,false,"Invalid throw. Try again."
	end
	local target=request.target
	if target~=nil then
		if not hasThrown then return nil,false,"Throw once before choosing a zone" end
		if not numberOk(target) or target%1~=0 or not B.zones[target] then
			return nil,false,"Choose a zone on the flight map"
		end
		if E.Reach(xp)<B.zones[target].start then
			return nil,false,"Train at your PC to reach this zone"
		end
	end
	return target,request.still==true
end
-- Read before awarding the throw. A flyover or a special grant is not a landing.
function E.HasLanded(index,zoneId)
	for _,id in B.zones[zoneId].pool do
		if index[tostring(id)] then return true end
	end
	return false
end
-- Meter is a SERVER result in [0,1]. target can only lower the reachable maximum.
function E.Distance(xp,meter,target)
 assert(numberOk(meter),"Invalid throw strength")
 local reach=E.Reach(xp)
 if target~=nil then
  local zone=assert(B.zones[target],"Unknown zone")
  reach=math.min(reach,zone.stop-1)
 end
 local d=Protocol.throwMeters(reach,math.clamp(meter,0,1))
 for i=#B.zones,1,-1 do if d>=B.zones[i].start then return d,i end end
 return 0,1
end
-- owned is server-owned, an array of numeric GPU ids. #15 is never included in its own base.
function E.Luck(gpu,owned)
 local card=assert(B.gpus[gpu])
 assert(table.find(owned,gpu),"GPU not owned")
 if card.luck then return card.luck end
 local best=1
 for _,id in ipairs(owned) do best=math.max(best,B.gpus[id].luck or 0) end
 return best*card.bestStandardMultiplier
end

local function uniform(x)
	assert(numberOk(x) and x>=0 and x<=1,"Invalid random draw")
	return x
end

function E.RandomLuck(u,v)
	uniform(u)
	uniform(v)
	for i,range in B.categories do
		if u<range[1] or i==#B.categories then
			return i,range[2]+(range[3]-range[2])*v
		end
	end
end

-- Interpolate cumulative mass at the boundaries of the inner bins. The
-- first and last entries keep exactly the probabilities in the design.
local knots={1,20,200,5000}
local weights={
	{.70,.23,.06,.0095,.0005},
	{.35,.35,.23,.065,.005},
	{.10,.20,.35,.30,.05},
	{.01,.04,.15,.50,.30},
}
local curves={}
local function curve(count)
	if curves[count] then return curves[count] end
	assert(count>=5 and count%1==0)
	local columns={}
	for k,w in weights do
		local cdf={w[1]}
		for i=1,count-2 do
			local x=i*3/(count-2)
			local value=w[1]
			for j=1,3 do value+=w[j+1]*math.clamp(x-j+1,0,1) end
			cdf[i+1]=value
		end
		cdf[count-1],cdf[count]=1-w[5],1
		columns[k]=cdf
	end
	curves[count]=columns
	return columns
end

local function interval(count,L)
	local columns=curve(count)
	if L<=1 then return columns[1],columns[1],0 end
	if L>=5000 then return columns[4],columns[4],0 end
	local i=if L<20 then 1 elseif L<200 then 2 else 3
	local t=math.log(L/knots[i])/math.log(knots[i+1]/knots[i])
	return columns[i],columns[i+1],t
end

function E.Probabilities(count,L)
	local a,b,t=interval(count,L)
	local probabilities,previous={},0
	for i=1,count do
		local c=a[i]+(b[i]-a[i])*t
		probabilities[i],previous=c-previous,c
	end
	return probabilities
end

local divisors={}
for i,z in B.zones do divisors[i]=z.luck^.85 end

-- All reward APIs receive FINAL luck, including zone, card, random roll and perks.
function E.Odds(zoneId,luck)
	assert(numberOk(luck) and luck>0)
	local pool=B.zones[zoneId].pool
	local rows={}
	for i,p in E.Probabilities(#pool,luck/divisors[zoneId]) do
		rows[i]={id=pool[i],p=p}
	end
	return rows
end

function E.Pick(zoneId,luck,u)
	assert(numberOk(luck) and luck>0)
	uniform(u)
	local pool=B.zones[zoneId].pool
	local a,b,t=interval(#pool,luck/divisors[zoneId])
	local previous=0
	for i,id in pool do
		local c=a[i]+(b[i]-a[i])*t
		if u<c or i==#pool then return id,c-previous end
		previous=c
	end
	error("Empty zone")
end

-- A common shop benchmark averaged over the random multiplier, without
-- tutorial or perks. Midpoint integration runs only when the module loads.
local function valleyRareChance(card)
	local total,start=0,0
	for _,range in B.categories do
		local weight=(range[1]-start)/64
		for i=1,64 do
			local mult=range[2]+(range[3]-range[2])*(i-.5)/64
			for _,row in E.Odds(1,B.zones[1].luck*card*mult) do
				if B.models[row.id].rarityId>=3 then total+=row.p*weight end
			end
		end
		start=range[1]
	end
	return total
end
local gpuCatalog={}
for id,card in B.gpus do
	local info=table.clone(card)
	if card.luck then
		info.rareChance=valleyRareChance(card.luck)
		info.rewardRareChance=valleyRareChance(card.luck*B.gpus[15].bestStandardMultiplier)
	end
	gpuCatalog[id]=table.freeze(info)
end
E.GpuCatalog=table.freeze(gpuCatalog)

function E.Rate(id,skin,giant)
	return Money.mul(B.models[id].income,B.skinMultipliers[skin]*(if giant then B.giantMultiplier else 1))
end

function E.Roll(zoneId,luck,random01)
	local id,p=E.Pick(zoneId,luck,random01())
	local v=uniform(random01())
	local skin,sum=#B.skinWeights,0
	for i,w in B.skinWeights do
		sum+=w
		if v<sum/10000 then skin=i break end
	end
	local giant=uniform(random01())<B.giantChance
	local exact=p*(B.skinWeights[skin]/10000)*(if giant then B.giantChance else 1-B.giantChance)
	return {id=id,skin=skin,giant=giant,pExact=exact,rate=E.Rate(id,skin,giant)}
end

function E.RollThrow(zoneId,luck,first,random01)
	if first and zoneId==1 then
		local id=B.zones[1].pool[1]
		return {id=id,skin=1,giant=false,pExact=1,rate=E.Rate(id,1)},true
	end
	return E.Roll(zoneId,luck,random01),false
end

function E.Throw(zoneId,card,boost,first,random01)
	local category,mult=E.RandomLuck(random01(),random01())
	local luck=B.zones[zoneId].luck*card*mult*(boost or 1)
	local row,tutorial=E.RollThrow(zoneId,luck,first,random01)
	return row,tutorial,luck,category,mult
end

function E.Offline(rate,seconds)
	assert(numberOk(seconds))
	return Money.floor(Money.div(Money.mul(rate,math.clamp(math.floor(seconds),0,28800)),10))
end
function E.Sale(id,skin,giant)
	return Money.mul(E.Rate(id,skin,giant),5)
end
function E.Deposit(old,amount)
	return Money.add(old,Money.floor(amount))
end
return table.freeze(E)
