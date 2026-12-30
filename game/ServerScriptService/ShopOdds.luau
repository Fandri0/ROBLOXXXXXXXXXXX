-- The same roll table as the actual throw, averaged over its random pre-roll.
-- A mid-session change of zone, GPU, companion or boost must change the preview.
local B=require(game.ServerStorage.Balance)
local E=require(game.ServerStorage.Economy)
local Pets=require(game.ServerStorage.Pets)
local Bonds=require(game.ServerStorage.Bonds)
local Benefits=require(script.Parent.ShopBenefits)
local Odds={}
local skinNames={"Basic","Gold","Diamond","Emerald","Rainbow"}
local skins={}
for i,w in B.skinWeights do skins[i]={name=skinNames[i] or B.skins[i],chance=w/10000} end

-- Adaptive Simpson integration for all the outcomes together. Integrate each
-- uniform multiplier interval separately, weighting it by its category mass.
function Odds.distribution(zone,card)
	local z=assert(B.zones[zone])
	local result=table.create(#z.pool,0)
	local function sample(t)
		return E.Odds(zone,z.luck*card*t)
	end
	local function integrate(a,b,left,mid,right,weight,depth)
		local m=(a+b)*.5
		local x,y=sample((a+m)*.5),sample((m+b)*.5)
		local err=0
		for i,r in mid do
			local diff=4*(x[i].p+y[i].p)-left[i].p-6*r.p-right[i].p
			err=math.max(err,math.abs(diff))
		end
		if depth<13 and err*weight>1e-8 then
			integrate(a,m,left,x,mid,weight*.5,depth+1)
			integrate(m,b,mid,y,right,weight*.5,depth+1)
			return
		end
		for i,r in mid do
			result[i]+=weight*(left[i].p+4*x[i].p+2*r.p+4*y[i].p+right[i].p)/12
		end
	end
	local previous=0
	for _,range in B.categories do
		local cutoff,a,b=table.unpack(range)
		integrate(a,b,sample(a),sample((a+b)*.5),sample(b),cutoff-previous,0)
		previous=cutoff
	end
	return result
end

function Odds.describe(p,offer,zone)
	if not p.shopAllowed or not offer or not offer.random then return nil end
	local _,last=E.Distance(p.xp,1)
	if zone==nil then zone=last end
	if type(zone)~="number" or zone%1~=0 or zone<1 or zone>last then return nil end
	local perks=Bonds.passives(p).luck*(1+Pets.perk(p,"luck")/100)
	local before=Benefits.luck(p)*perks
	local after=Benefits.luck(p,offer.key)*perks
	local current=Odds.distribution(zone,before)
	local changed=if after==before then current else Odds.distribution(zone,after)
	local rows={}
	for i,id in B.zones[zone].pool do
		rows[i]={name=B.models[id].name,before=current[i],after=changed[i]}
	end
	-- Local development and Studio can have different tutorial settings.
	local fixed=false
	if not p.flags.first and zone==1 then
		local _,guaranteed=E.RollThrow(1,1,true,function() return .5 end)
		fixed=guaranteed
	end
	return {zone=zone,zoneName=B.zones[zone].name,maxZone=last,before=before,after=after,
		rows=rows,skins=skins,giant=B.giantChance,firstFixed=fixed}
end
return table.freeze(Odds)
