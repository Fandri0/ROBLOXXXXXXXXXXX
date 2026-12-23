-- Profiles are session-only. All mutations stay on the server.
local S = game:GetService("ServerStorage")
local Balance, Economy = require(S.Balance), require(S.Economy)
local P=require(game.ReplicatedStorage.Protocol)
local Profiles = {}
-- Cost of buying the next slot in whole coins, indexed from slot 13.
local prices={120,200,325,525,800,1200,1750,2500,3500,4800,6500,8800,12000,16000,22000,30000,40000,55000}
function Profiles.price(slots)
	return prices[slots-P.StartSlots+1]
end
local active, plots = {}, {}

function Profiles.open(userId)
	if active[userId] then return active[userId] end
	local n = 1
	while plots[n] do n += 1 end
	local p = {
		userId = userId, plotId = n, version = 1, revision = 1, coins10 = 0, xp = 0,
		pcId = 1, ownedGpuIds = {1}, equippedGpu = 1, baseSlots = P.StartSlots, carry=0, mining=0, lastTick=time(),
		rows = {}, byUid = {}, nextUid = 1, slots = {}, equippedUids = {}, pinnedUids = {}, index = {},
		flags = {}, orderTime = 0, orders = 0, autoSell = false, progress = {}, claimed = {}, savedAt = 0, savedRate10 = 0,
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

-- One shared dialogue job per plot. Auto slots are 10 studs apart; diagonals do not count.
local orderSeconds,orderBonus10=60,100
local function pair(p)
	local pulse,plex
	for uid,a in p.slots do
		if p.byUid[uid].id~=1 then continue end
		for other,b in p.slots do
			if p.byUid[other].id==39 and (a.x-b.x)^2+(a.z-b.z)^2<=12^2 then
				if not pulse or uid<pulse or (uid==pulse and other<plex) then pulse,plex=uid,other end
			end
		end
	end
	if p.pulse~=pulse or p.plex~=plex then p.orderTime=0 end
	p.pulse,p.plex=pulse,plex
end

function Profiles.snapshot(p)
	local distance, zone = Economy.Distance(p.xp, 1, P.MaxZone)
	local nextZone = zone<P.MaxZone and Balance.zones[zone + 1] or nil
	local rate, used = 0, 0
	for _, row in p.rows do
		if p.equippedUids[row.uid] then
			rate += Economy.Rate10(row.id, row.skin)
			used += 1
		end
	end
	return {
		userId = p.userId, plotId = p.plotId, revision = p.revision,
		autoSell=p.autoSell, orders=p.orders, orderBonus10=orderBonus10,
		orderLeft=p.pulse and math.ceil(orderSeconds-p.orderTime),
		coins10 = p.coins10, rate10 = rate, xp = p.xp, distance = distance,
		zone = Balance.zones[zone].name, nextZone = nextZone and nextZone.name,
		nextDistance = nextZone and nextZone.start, nextXP = nextZone and nextZone.xp,
		pc = Balance.computers[p.pcId].name, speed = Balance.computers[p.pcId].xpPerSecond,
		gpu = Balance.gpus[p.equippedGpu].series, gpuName = Balance.gpus[p.equippedGpu].name,
		luck = Economy.Luck(p.equippedGpu, p.ownedGpuIds), slots = p.baseSlots, used = used, price=Profiles.price(p.baseSlots), stored=#p.rows-used, count=#p.rows,
	}
end


function Profiles.settle(p, now, seated, bonusTime)
	local dt=math.max(0,now-p.lastTick)
	p.lastTick=math.max(now,p.lastTick)
	local amount=p.carry+p.savedRate10*dt
	p.carry=amount-math.floor(amount)
	if p.pulse then
		p.orderTime+=dt
		local finished=math.floor(p.orderTime/orderSeconds)
		p.orders+=finished
		p.orderTime%=orderSeconds
		amount+=finished*orderBonus10
	end
	p.coins10=Economy.Deposit10(p.coins10,math.floor(amount))
	if seated then
		p.mining+=(dt+math.clamp(bonusTime or 0,0,dt))*Balance.computers[p.pcId].xpPerSecond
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
	p.slots[row.uid]={x=x,z=z,rot=rot}
	if not p.equippedUids[row.uid] then
		p.equippedUids[row.uid]=true
		p.savedRate10+=row.rate10
	end
end
local function auto(p,row)
	for i=1,30 do
		local x,z=P.auto(i)
		if free(p,x,z,row.uid) then put(p,row,x,z,0) return true end
	end
	for z=26,-21,-2 do for x=-34,34,2 do
		if free(p,x,z,row.uid) then put(p,row,x,z,0) return true end
	end end
end
function Profiles.place(p,a)
	if typeof(a)~="table" or type(a.uid)~="number" or not p.byUid[a.uid] then return false,"Модель не найдена" end
	local row=p.byUid[a.uid]
	local used=0 for _ in p.slots do used+=1 end
	if a.mode=="Store" then
		if not p.slots[a.uid] then return false,"Уже в запасе" end
		p.slots[a.uid]=nil p.equippedUids[a.uid]=nil
		p.savedRate10-=row.rate10
	elseif not p.slots[row.uid] and used>=p.baseSlots then return false,"Сад полон. Купи место или убери модель"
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
	pair(p)
	p.revision+=1
	return true,a.mode=="Store" and "В запасе" or row.title.."  +"..P.compact(row.rate10/10).." $/с"
end
function Profiles.expand(p,revision)
	if p.revision~=revision then return false,"Цена изменилась" end
	local price=Profiles.price(p.baseSlots)
	if not price then return false,"Сад полностью расширен" end
	if p.coins10<price*10 then return false,"Не хватает "..math.ceil(price-p.coins10/10).." $" end
	p.coins10-=price*10
	p.baseSlots+=1
	p.revision+=1
	return true,"Теперь в саду "..p.baseSlots.." мест!"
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
	row.rate10=Economy.Rate10(row.id,row.skin)
	p.flags.first=true
	p.revision+=1
	if p.autoSell and not fresh then
		local sale=Economy.Sale10(row.id,row.skin)
		p.coins10=Economy.Deposit10(p.coins10,sale)
		return false,sale
	end
	row.uid=p.nextUid
	p.nextUid+=1
	row.protected=fresh
	if not fresh then row.sale10=Economy.Sale10(row.id,row.skin) end
	p.byUid[row.uid]=row
	table.insert(p.rows,row)
	return fresh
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
	local sale=Economy.Sale10(row.id,row.skin)
	table.remove(p.rows,table.find(p.rows,row))
	p.byUid[row.uid]=nil
	p.coins10=Economy.Deposit10(p.coins10,sale)
	p.revision+=1
	return true,"Sold for $"..P.compact(sale/10)
end
function Profiles.best(p)
	local ranked=table.clone(p.rows)
	table.sort(ranked,function(a,b)
		if a.rate10==b.rate10 then return a.uid<b.uid end
		return a.rate10>b.rate10
	end)
	p.savedRate10=0
	table.clear(p.slots)
	table.clear(p.equippedUids)
	for i=1,math.min(p.baseSlots,#ranked) do local x,z=P.auto(i) put(p,ranked[i],x,z,0) end
	pair(p)
	p.revision+=1
end
return table.freeze(Profiles)
