-- No marketplace or persistence calls here. The receipt owner commits personal
-- changes and the receipt in one save, then starts any server-wide benefit.
local Money=require(game.ReplicatedStorage.Money)
local Economy=require(game.ServerStorage.Economy)
local Shop={}

local duration={potion=900,mega=900,money=1800,training=1800}
local throws={throw1=1,throw5=5,throw20=20}
local cashSeconds={small=1800,medium=10800,large=43200,huge=172800}
local serverUntil

function Shop.boosts(saved)
	local result={potion=0,mega=0,money=0,training=0,throws=0,serverPending=0}
	for key,value in saved or {} do
		assert(result[key]~=nil and type(value)=="number" and value>=0 and value<math.huge,"invalid boost")
		result[key]=value
	end
	assert(result.throws%1==0,"invalid throw count")
	assert(result.serverPending%1800==0,"invalid server time")
	return result
end

-- A pass changes only garden income. Keep the unmodified model sum for
-- companion rewards, sales, quests and bonds. Never save a temporary multiplier.
local function incomeFactor(p)
	local passes=p.passes
	if not passes then return 1 end -- decoding a save before entitlement checks
	return (if passes.double=="owned" then 2 else 1)*(if passes.vip=="owned" then 1.25 else 1)
end

function Shop.permanentRate(p)
	local factor=incomeFactor(p)
	return if factor==1 then p.savedRate else Money.mul(p.savedRate,factor)
end

function Shop.incomeRate(p)
	local rate=Shop.permanentRate(p)
	return if p.shopBoosts.money>0 then Money.mul(rate,2) else rate
end

function Shop.trainingFactor(p)
	return if p.passes.xp=="owned" then 2 else 1
end

function Shop.activateServer(seconds)
	local now=time()
	serverUntil=math.max(now,serverUntil or now)+(seconds or 1800)
end

local function serverLeft()
	return if serverUntil then math.max(0,serverUntil-time()) else 0
end

-- extraKey previews a purchase without consuming a throw or duplicating a
-- multiplier already in effect. Restricted players keep their ordinary GPU.
function Shop.luck(p,extraKey)
	local luck=Economy.Luck(p.equippedGpu,p.ownedGpuIds)
	if p.shopAllowed~=true then return luck end
	local boosts=p.shopBoosts
	if p.passes.rainbow=="owned" or extraKey=="rainbow" then
		luck=15
		for _,id in p.ownedGpuIds do
			luck=math.max(luck,1.5*Economy.Luck(id,p.ownedGpuIds))
		end
	end
	if p.passes.luck=="owned" or extraKey=="luck" then luck*=2 end
	if boosts.potion>0 or extraKey=="potion" then luck*=2 end
	if boosts.mega>0 or extraKey=="mega" then luck*=5 end
	if serverLeft()>0 or extraKey=="server" then luck*=2 end
	if boosts.throws>0 or throws[extraKey] then luck*=50 end
	return luck
end

function Shop.afterThrow(p,guaranteed)
	if not guaranteed and p.shopAllowed==true and p.shopBoosts.throws>0 then
		p.shopBoosts.throws-=1
	end
end

function Shop.ticking(p)
	local b=p.shopBoosts
	if not b then return false end
	-- Include a final progress update when the server timer hits zero.
	return b.money>0 or b.training>0 or (p.shopAllowed==true and
		(b.potion>0 or b.mega>0 or (serverUntil~=nil and time()<serverUntil+2)))
end

-- Return just the portion of the elapsed online interval covered by each
-- doubling effect. Luck products pause until the server confirms eligibility.
function Shop.elapse(p,dt)
	local b=p.shopBoosts
	local money,training=math.min(dt,b.money),math.min(dt,b.training)
	b.money-=money
	b.training-=training
	if p.shopAllowed==true then
		b.potion=math.max(0,b.potion-dt)
		b.mega=math.max(0,b.mega-dt)
	end
	return money,training
end

function Shop.grant(p,key)
	local b=p.shopBoosts
	if duration[key] then
		b[key]+=duration[key]
	elseif throws[key] then
		b.throws+=throws[key]
	elseif cashSeconds[key] then
		-- An already paid receipt can arrive after the player emptied the yard.
		local rate=if p.savedRate.m>0 then Shop.permanentRate(p) else Money.mul(Economy.Rate(1,1),incomeFactor(p))
		p.coins=Economy.Deposit(p.coins,Money.mul(rate,cashSeconds[key]))
	elseif key=="server" then
		b.serverPending+=1800
	else
		return false
	end
	return true
end

function Shop.snapshot(p)
	local b=p.shopBoosts
	local cash={}
	local rate=Shop.permanentRate(p)
	for key,seconds in cashSeconds do cash[key]=Money.floor(Money.mul(rate,seconds)) end
	return {
		allowed=p.shopAllowed==true,cashReady=rate.m>0,cash=cash,
		boosts={
			potion=math.ceil(b.potion),mega=math.ceil(b.mega),money=math.ceil(b.money),
			training=math.ceil(b.training),throws=b.throws,
			server=if p.shopAllowed==true then math.ceil(serverLeft()) else 0,
		},
	}
end

return table.freeze(Shop)
