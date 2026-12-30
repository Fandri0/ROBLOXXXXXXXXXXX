local Money=require(game.ReplicatedStorage.Money)
-- ProfileStore handles persistence. All mutations stay on the server.
local S = game:GetService("ServerStorage")
local Balance, Economy = require(S.Balance), require(S.Economy)
local P=require(game.ReplicatedStorage.Protocol)
local Research = require(S.Research)
local Pets = require(S.Pets)
local Bonds = require(S.Bonds)
local Catalog = require(game.ReplicatedStorage.BondCatalog)
local Shop = require(game.ServerScriptService.ShopBenefits)
local Profiles = {gardenExtra=10}
function Profiles.price(slots)
	return Balance.slots[slots+1]
end
function Profiles.capacity(p)
	return p.baseSlots+(if p.passes and p.passes.garden=="owned" then Profiles.gardenExtra else 0)
end
local active, plots = {}, {}

function Profiles.open(userId)
	if active[userId] then return active[userId] end
	local n = 1
	while plots[n] do n += 1 end
	local p = {
		userId = userId, plotId = n, version = 3, revision = 1, coins = Money.zero, xp = 0,
		pcId = 1, ownedGpuIds = {1}, equippedGpu = 1, baseSlots = P.StartSlots, carry=0, mining=0, lastTick=time(),
		rows = {}, byUid = {}, nextUid = 1, slots = {}, equippedUids = {}, pinnedUids = {}, index = {},
		flags = {}, orderTime = 0, orders = 0, autoSell = false, progress = {}, claimed = {}, savedAt = 0, savedRate = Money.zero,
		passes = {vip="checking", auto="checking", double="checking", luck="checking", xp="checking",
			garden="checking", rainbow="checking"},
		shopAllowed=false, shopBoosts=Shop.boosts(), purchases={},
	}
	plots[n], active[userId] = userId, p
	return p
end

function Profiles.close(userId)
	local p = active[userId]
	if p then
		plots[p.plotId] = nil
		active[userId] = nil
	end
end

function Profiles.get(userId)
	return active[userId]
end

-- Keep legacy Pulse + G-Plex fields for saved profiles and garden dialogue.
local orderSeconds=Catalog.list[1][7]
function Profiles.restore(p)
	Research.restore(p)
	Profiles.reconcileGarden(p)
	Bonds.rebuild(p,true)
end

local function pcFactor(p)
	local bonus=Bonds.passives(p)
	return Pets.multiplier(p)*bonus.xp*(bonus.gravity and 1.25 or 1)
		*Shop.trainingFactor(p)*(if p.shopBoosts.training>0 then 2 else 1)
end

local function rarityCount(p)
 local seen,n={},0
 for key in p.index do
  local tier=Balance.models[tonumber(key)].rarityId
  if not seen[tier] then seen[tier]=true n+=1 end
 end
 return n
end

function Profiles.equipment(p,action,a)
 if type(a)~="table" or a.revision~=p.revision or type(a.id)~="number" or a.id%1~=0 then
  return false,"Refresh equipment"
 end
 local id=a.id
 local pc=action=="BuyPc"
 local item=if pc then Balance.computers[id] else Balance.gpus[id]
 if not item then return false,"Unknown equipment" end
 local cost=Money.zero
 if pc then
  if id~=p.pcId+1 then return false,"Upgrade in order" end
  cost=item.price
 elseif action=="BuyGpu" then
  if table.find(p.ownedGpuIds,id) then return false,"Already owned" end
  if item.unlock=="all_12_rarities" then
   if rarityCount(p)<12 then return false,"Discover all 12 rarities" end
  elseif item.unlock=="shop" then cost=item.price
  else return false,"Unavailable" end
 elseif action~="EquipGpu" or not table.find(p.ownedGpuIds,id) or id==p.equippedGpu then
  return false,"Choose an owned GPU"
 end
 if Money.compare(p.coins,cost)<0 then return false,"Not enough coins" end
 p.coins=Money.sub(p.coins,cost)
 if pc then p.pcId=id
 else
  if action=="BuyGpu" then table.insert(p.ownedGpuIds,id) end
  p.equippedGpu=id
 end
 p.revision+=1
 if pc then return true,"PC upgraded    +"..P.xpRate(item.xpPerSecond*pcFactor(p)).." XP/s" end
 return true,"GPU equipped    ×"..Shop.luck(p).." luck"
end

-- Keep savedRate unmodified. Pets, jobs, the cup and daily rewards all use it.
function Profiles.incomeRate(p)
	return Shop.incomeRate(p)
end

local function autoEnabled(p)
	return p.passes.auto=="owned" and p.progress.autoArrangeOff~=1
end

function Profiles.snapshot(p)
	local distance, zone = Economy.Distance(p.xp, 1, P.MaxZone)
	local pcScale=pcFactor(p)
	local perks=Bonds.passives(p)
	perks.window+=Pets.perk(p,"window")
	perks.luck*=1+Pets.perk(p,"luck")/100
	perks.comet+=Pets.perk(p,"comet")
	local nextZone = zone<P.MaxZone and Balance.zones[zone + 1] or nil
	local used=0
	for _ in p.slots do used+=1 end
	return {
		userId = p.userId, plotId = p.plotId, revision = p.revision,
		bonds=Bonds.snapshot(p), perks=perks, pets=Pets.state(p), research=Research.state(p), autoSell=p.autoSell, orders=p.orders, orderBonus=Bonds.pay(p,1),
		orderLeft=p.pulse and math.ceil(orderSeconds-p.orderTime),
		passes = table.clone(p.passes), autoArrange = autoEnabled(p), shop = Shop.snapshot(p),
		coins = p.coins, rate = Profiles.incomeRate(p), xp = p.xp, distance = distance,
		zone = Balance.zones[zone].name, nextZone = nextZone and nextZone.name,
		nextDistance = nextZone and nextZone.start, nextXP = nextZone and nextZone.xp,
		pcId=p.pcId, nextPc=Balance.computers[p.pcId+1],
  equippedGpu=p.equippedGpu,ownedGpuIds=p.ownedGpuIds,rarityCount=rarityCount(p),
  pc = Balance.computers[p.pcId].name, speed = Balance.computers[p.pcId].xpPerSecond*pcScale, pcScale=pcScale,
		gpu = Balance.gpus[p.equippedGpu].series, gpuName = Balance.gpus[p.equippedGpu].name,
		luck = Shop.luck(p), slots = Profiles.capacity(p), used = used, price=Profiles.price(p.baseSlots), stored=#p.rows-used, count=#p.rows,
	}
end


function Profiles.settle(p, now, seated, bonusTime)
	local dt=math.max(0,now-p.lastTick)
	p.lastTick=math.max(now,p.lastTick)
	local moneyTime,trainingTime=Shop.elapse(p,dt)
	local amount=Money.add(Money.mul(Shop.permanentRate(p),dt+moneyTime),Money.from(p.carry))
	local whole=Money.floor(amount)
	p.carry=Money.toNumber(Money.sub(amount,whole))
	local payment,gravity=Bonds.settle(p,dt)
	p.coins=Economy.Deposit(p.coins,Money.add(whole,payment))
	if seated then
		local chip=math.clamp(bonusTime or 0,0,dt)
		-- Both doublers start this interval active or expired. Count the
		-- intersection a fourth time, including any periodic gravity bonus.
		local function weighted(seconds)
			return seconds+(if seconds==dt then gravity else Bonds.gravityOverlap(p,dt,seconds))
		end
		local seconds=weighted(dt)+weighted(chip)
		if trainingTime>0 then seconds+=weighted(trainingTime)+weighted(math.min(chip,trainingTime)) end
		p.mining+=seconds*Balance.computers[p.pcId].xpPerSecond*Pets.multiplier(p)*Bonds.passives(p).xp*Shop.trainingFactor(p)
		p.xp=math.min(Balance.zones[P.MaxZone].nextXP,p.xp+math.floor(p.mining))
		p.mining%=1
	end
end

local function free(p,x,z,skip)
	if not P.valid(x,z) then return false end
	for uid,at in p.slots do
		if uid~=skip and (at.x-x)^2+(at.z-z)^2<52 then return false end
	end
	return true
end
local function put(p,row,x,z,rot)
	-- A manual change during the ownership check wins over a saved position.
	if p.pendingGarden then
		for uid,at in p.pendingGarden do
			if uid==row.uid or (at.x-x)^2+(at.z-z)^2<52 then p.pendingGarden[uid]=nil end
		end
	end
	p.slots[row.uid]={x=x,z=z,rot=rot}
	if not p.equippedUids[row.uid] then
		p.equippedUids[row.uid]=true
		p.savedRate=Money.add(p.savedRate,row.rate)
	end
end
local function rebuildRate(p)
	-- Rebuild instead of subtracting a huge rate and losing smaller earners.
	p.savedRate=Money.zero
	for activeUid in p.slots do p.savedRate=Money.add(p.savedRate,p.byUid[activeUid].rate) end
end
local function storeRow(p,uid)
	p.slots[uid]=nil
	p.equippedUids[uid]=nil
	rebuildRate(p)
end
-- Leave the original 6×5 grid intact. Two extra columns fit inside the yard
-- with eight studs of clearance from columns one and six.
local function grid(i)
	if i<=P.MaxSlots then return P.auto(i) end
	local extra=i-P.MaxSlots-1
	return if extra<5 then -33 else 33,22-10*(extra%5)
end
local function auto(p,row)
	for i=1,math.max(P.MaxSlots,Profiles.capacity(p)) do
		local x,z=grid(i)
		if free(p,x,z,row.uid) then put(p,row,x,z,0) return true end
	end
	for z=26,-21,-2 do for x=-34,34,2 do
		if free(p,x,z,row.uid) then put(p,row,x,z,0) return true end
	end end
end
-- Choose a safe neighbouring tile. The server verifies both owned UIDs,
-- never moves the partner, and leaves both where they were on failure.
local function beside(p,row,a)
	local other=p.byUid[a.partner]
	local at=p.slots[a.partner]
	if a.revision~=p.revision or not other or not at or not Catalog.partner(row.id,other.id) then return false end
	local spot=Catalog.candidates(at,function(x,z) return free(p,x,z,row.uid) end,1)[1]
	if not spot then return false end
	put(p,row,spot.x,spot.z,0)
	return true
end

function Profiles.place(p,a)
	if typeof(a)~="table" or type(a.uid)~="number" or not p.byUid[a.uid] then return false,"Модель не найдена" end
	local row=p.byUid[a.uid]
	local used=0 for _ in p.slots do used+=1 end
	if a.mode=="Store" then
		if not p.slots[a.uid] then return false,"Уже в запасе" end
		storeRow(p,a.uid)
	elseif not p.slots[row.uid] and used>=Profiles.capacity(p) then return false,"Сад полон. Купи место или убери модель"
	elseif a.mode=="Match" then
		if not beside(p,row,a) then return false,"No free spot near this partner. Try a different spot." end
	elseif a.mode=="Auto" then
		if not auto(p,row) then return false,"Мало свободного места. Нажми «Лучшие»" end
	else
		for _,key in {"x","z","rot"} do
			local n=a[key]
			if type(n)~="number" or not (math.abs(n)<1000) then return false,"Неверная позиция" end
		end
		if not free(p,a.x,a.z,row.uid) then return false,"Выбери свободный участок травы" end
		put(p,row,a.x,a.z,math.round(a.rot)%4)
	end
	Bonds.rebuild(p)
	p.revision+=1
	return true,a.mode=="Store" and "В запасе" or row.title.."  +"..P.compact(row.rate).." $/с"
end
function Profiles.expand(p,revision)
	if p.revision~=revision then return false,"Цена изменилась" end
	local price=Profiles.price(p.baseSlots)
	if not price then return false,"Сад полностью расширен" end
	if Money.compare(p.coins,price)<0 then return false,"Не хватает "..P.compact(Money.sub(price,p.coins)).." $" end
	p.coins=Money.sub(p.coins,price)
	p.baseSlots+=1
	p.revision+=1
	return true,"Теперь в саду "..Profiles.capacity(p).." мест!"
end
-- Index keys are strings so sparse catalogue IDs survive RemoteEvent serialization.
-- Bits 0..4 record skins; bit 5 independently records the first giant of this ID.
function Profiles.award(p,row)
	local key=tostring(row.id)
	local known=p.index[key] or 0
	local found=bit32.bor(2^(row.skin-1),row.giant and 32 or 0)
	local combined=bit32.bor(known,found)
	local fresh=combined~=known
	p.index[key]=combined
	row.title=Balance.models[row.id].name
	row.hue=Balance.models[row.id].hue
	row.rate=Economy.Rate(row.id,row.skin,row.giant)
	p.flags.first=true
	p.revision+=1
	if p.autoSell and not fresh then
		local sale=Economy.Sale(row.id,row.skin,row.giant)
		p.coins=Economy.Deposit(p.coins,sale)
		return false,sale
	end
	row.uid=p.nextUid
	p.nextUid+=1
	row.protected=fresh
	if not fresh then row.sale=Economy.Sale(row.id,row.skin,row.giant) end
	p.byUid[row.uid]=row
	table.insert(p.rows,row)
	return fresh
end

-- Keep the ordinary find, research counters and all unlocks in one non-yielding update.
function Profiles.throw(p,row,zone,perfect,tutorial)
	return Research.record(p,row,zone,perfect,tutorial,Profiles.award)
end

function Profiles.toggleSale(p,revision)
	if revision~=p.revision then return false,"Inventory changed" end
	p.autoSell=not p.autoSell
	p.revision+=1
	return true,p.autoSell and "Auto-sell duplicates ON" or "Auto-sell OFF"
end

-- Keep rows dense for replication, but never recycle UIDs when selling.
function Profiles.sell(p,request)
	if type(request)~="table" or request.revision~=p.revision or type(request.uid)~="number" then
		return false,"Inventory changed"
	end
	local row=p.byUid[request.uid]
	if not row or row.protected or p.pinnedUids[row.uid] or p.slots[row.uid] then
		return false,"Only stored duplicates can be sold"
	end
	local sale=Economy.Sale(row.id,row.skin,row.giant)
	table.remove(p.rows,table.find(p.rows,row))
	p.byUid[row.uid]=nil
	if p.pendingGarden then p.pendingGarden[row.uid]=nil end
	p.coins=Economy.Deposit(p.coins,sale)
	p.revision+=1
	return true,"Sold for $"..P.compact(sale)
end
local function better(a,b)
	local order=Money.compare(a.rate,b.rate)
	return if order==0 then a.uid<b.uid else order>0
end

-- Keep the original slots field compatible with the base capacity. This
-- selects overflow positions without changing the running player's garden.
function Profiles.reserve(p)
	local extra=table.clone(p.pendingGarden or {})
	local placed={}
	for uid in p.slots do table.insert(placed,p.byUid[uid]) end
	if #placed<=p.baseSlots then return extra end
	-- Active links always fit in the base garden. Protect these before
	-- considering pinned models and higher earners.
	local priority={}
	for i=1,Catalog.limit do
		local a,b=p.progress["linkA"..i],p.progress["linkB"..i]
		if a and b then priority[a],priority[b]=2,2 end
	end
	table.sort(placed,function(a,b)
		local x=priority[a.uid] or (p.pinnedUids[a.uid] and 1 or 0)
		local y=priority[b.uid] or (p.pinnedUids[b.uid] and 1 or 0)
		return if x==y then better(a,b) else x>y
	end)
	for i=p.baseSlots+1,#placed do
		local uid=placed[i].uid
		extra[uid]=p.slots[uid]
	end
	return extra
end

-- A saved layout is not proof of ownership. Keep excess rows in the inventory
-- while checking the pass, preserving coordinates across outages and saves.
function Profiles.reconcileGarden(p)
	local changed=false
	if p.passes and p.passes.garden=="owned" then
		local pending=p.pendingGarden
		p.pendingGarden=nil
		if not pending then return false end
		for uid,at in pending do
			put(p,p.byUid[uid],at.x,at.z,at.rot)
			changed=true
		end
	else
		local extra=Profiles.reserve(p)
		for uid in extra do
			if p.slots[uid] then
				p.pendingGarden=extra
				p.slots[uid],p.equippedUids[uid]=nil,nil
				changed=true
			end
		end
		if not changed then return false end
		rebuildRate(p)
	end
	if changed and p.bonds then
		Bonds.rebuild(p)
		p.revision+=1
	end
	return changed
end

-- Only the last placed copy of a personal ability needs a comparison. Ask
-- Bonds for the actual effects so a stronger or equivalent bonus can replace it.
local function keepsBonuses(p,old,new)
	if not Catalog.personal[old.id] or old.id==new.id then return true end
	for uid in p.slots do
		if uid~=old.uid and p.byUid[uid].id==old.id then return true end
	end
	local state=table.clone(Bonds.state(p))
	state.passive=table.clone(state.passive)
	state.passive[old.id]=nil
	state.passive[new.id]=true
	local after=Bonds.passives({bonds=state})
	for key,value in Bonds.passives(p) do
		if type(value)=="number" and after[key]<value then return false end
		if value==true and not after[key] then return false end
	end
	return true
end

local function replaceWeakest(p,row)
	local paired=Bonds.state(p).used
	local weakest
	for uid in p.slots do
		if paired[uid] or p.pinnedUids[uid] then continue end
		local old=p.byUid[uid]
		if Money.compare(row.rate,old.rate)<=0 then continue end
		if (not weakest or better(weakest,old)) and keepsBonuses(p,old,row) then weakest=old end
	end
	if not weakest then return false end
	local pos=p.slots[weakest.uid]
	storeRow(p,weakest.uid)
	put(p,row,pos.x,pos.z,pos.rot)
	return true
end

function Profiles.autoArrange(p,rows)
	if not autoEnabled(p) then return false end
	local finds={}
	for _,row in rows do
		-- Sold duplicates have no UID. Never move an existing placement.
		if row.uid and p.byUid[row.uid]==row and not p.slots[row.uid] then
			table.insert(finds,row)
		end
	end
	if #finds==0 then return false end
	table.sort(finds,better)
	local used=0
	for _ in p.slots do used+=1 end
	local changed=false
	for _,row in finds do
		if p.slots[row.uid] then continue end
		if used<Profiles.capacity(p) then
			if not auto(p,row) then break end
			used+=1
		elseif not replaceWeakest(p,row) then
			continue
		end
		-- Preserve active timers and protect new pairs from the next find.
		Bonds.rebuild(p)
		changed=true
	end
	if changed then p.revision+=1 end
	return changed
end

local function rank(p)
	local ranked=table.clone(p.rows)
	table.sort(ranked,better)
	local top={}
	for i=1,math.min(Profiles.capacity(p),#ranked) do top[ranked[i].uid]=true end
	return ranked,top
end

function Profiles.wouldSplit(p)
	local _,top=rank(p)
	for _,pair in Bonds.state(p).links do
		if not top[pair.a] or not top[pair.b] then return true end
	end
	return false
end

function Profiles.best(p)
	local ranked,top=rank(p)
	local retained,arranged,order={},{},{}
	local capacity=Profiles.capacity(p)
	for i=1,math.min(#ranked,capacity) do order[ranked[i].uid]=i end
	-- Reserve two adjacent cells as close as possible to the original income
	-- ranks. Prioritise the higher earner, even if its partner is a row below.
	for _,pair in Bonds.state(p).links do
		if not top[pair.a] or not top[pair.b] then continue end
		local first,second=pair.a,pair.b
		if order[first]>order[second] then first,second=second,first end
		local a,b,cost
		for i=1,capacity do
			if arranged[i] then continue end
			for _,j in {i+1,i+6,i-1,i-6} do
				if j<1 or j>capacity or arranged[j] then continue end
				local x,z=grid(i)
				local u,v=grid(j)
				if (x-u)^2+(z-v)^2>Catalog.radius^2 then continue end
				local score=math.abs(i-order[first])*32+math.abs(j-order[second])
				if not cost or score<cost then a,b,cost=i,j,score end
			end
		end
		arranged[a],arranged[b]=p.byUid[first],p.byUid[second]
		retained[first],retained[second]=true,true
	end
	local index=1
	for _,row in ranked do
		if not top[row.uid] or retained[row.uid] then continue end
		while arranged[index] do index+=1 end
		arranged[index]=row
	end
	p.savedRate=Money.zero
	p.pendingGarden=nil
	table.clear(p.slots)
	table.clear(p.equippedUids)
	for i,row in arranged do local x,z=grid(i) put(p,row,x,z,0) end
	Bonds.rebuild(p)
	p.revision+=1
end
return table.freeze(Profiles)
