-- Server only. A profile is playable only after load succeeds and while valid(p).
-- Autosave every minute. A final save(p, true) writes and releases in one update.
local B = require(game.ServerStorage.Balance)
local E = require(game.ServerStorage.Economy)
local Legacy = require(game.ServerStorage.LegacyBalance)
local P = require(game.ReplicatedStorage.Protocol)
local Money = require(game.ReplicatedStorage.Money)
local Profiles = require(game.ServerScriptService.Profiles)
local Shop = require(game.ServerScriptService.ShopBenefits)
local Http = game:GetService("HttpService")
local VERSION, LEASE = 3, 180
local backupPrefix = "backup_v3_player_"

local function integer(n, lo, hi)
	assert(type(n)=="number" and n%1==0 and n>=lo and n<=(hi or 9007199254740991), "invalid counter")
	return n
end

local function array(a)
	assert(type(a)=="table")
	local count=0
	for k in a do integer(k,1,#a) count+=1 end
	assert(count==#a, "sparse list")
	return a
end

local function legacy(data)
	return data.version==1 or data.version==2
end

local function whole(value)
	local amount=Money.deserialize(value)
	assert(Money.compare(amount,Money.floor(amount))==0,"fractional wallet")
	return amount
end

-- Expedition payouts were saved in tenths, receipts for daily rewards in dollars.
local amounts={"tripPay","dailyPaid1","dailyPaid2","dailyPaid3","dailyPaid4"}
local function copyProgress(progress,convert)
	local copy=table.clone(progress or {})
	for _,key in amounts do
		if copy[key]~=nil then copy[key]=convert(copy[key],key) end
	end
	return copy
end

-- Persist one copy of each model. The UID maps, current rates, titles and
-- plot number belong to the running server, never to the wire format.
local function encode(p)
	local data={
		version=VERSION, revision=p.revision, coins=Money.serialize(p.coins), xp=p.xp,
		pcId=p.pcId, ownedGpuIds=table.clone(p.ownedGpuIds), equippedGpu=p.equippedGpu,
		baseSlots=p.baseSlots, carry=p.carry, mining=p.mining, nextUid=p.nextUid,
		rows={}, slots={}, pinnedUids={}, index=table.clone(p.index),
		flags=table.clone(p.flags), progress=copyProgress(p.progress,Money.serialize), claimed=table.clone(p.claimed),
		orderTime=p.orderTime, orders=p.orders, autoSell=p.autoSell,
		savedAt=p.savedAt, savedRate=Money.serialize(p.savedRate),
		offlineRate=Money.serialize(Shop.permanentRate(p)),
		purchases=table.clone(p.purchases), shopBoosts=Shop.boosts(p.shopBoosts),
	}
	for i,row in ipairs(p.rows) do
		data.rows[i]={uid=row.uid,id=row.id,skin=row.skin,giant=row.giant==true,protected=row.protected==true}
	end
	local extra=Profiles.reserve(p)
	for uid,pos in p.slots do
		if not extra[uid] then data.slots[tostring(uid)]=table.clone(pos) end
	end
	if next(extra) then
		data.shopGarden={}
		for uid,pos in extra do data.shopGarden[tostring(uid)]=table.clone(pos) end
	end
	for uid,pinned in p.pinnedUids do if pinned then data.pinnedUids[tostring(uid)]=true end end
	return data
end

-- Reject malformed or future records inside UpdateAsync, before taking the lock.
-- v1 used locked on rows, and omitted some optional session counters.
local function decode(data)
	assert(type(data)=="table" and (legacy(data) or data.version==VERSION), "unknown profile version")
	local v1,old=data.version==1,legacy(data)
	if old then
		integer(data.coins10,0,Legacy.maxCoins10)
		if not v1 or data.savedRate10~=nil then integer(data.savedRate10,0,Legacy.maxCoins10) end
	else
		assert(Money.valid(data.savedRate),"invalid saved income")
		assert(data.offlineRate==nil or Money.valid(data.offlineRate),"invalid offline income")
	end
	local p={
		version=VERSION, revision=integer(data.revision,1),
		coins=if old then Money.zero else whole(data.coins),
		xp=integer(data.xp,0,if old then Legacy.xp[#Legacy.xp] else E.MaxXP),
		pcId=integer(data.pcId,1,#B.computers), equippedGpu=integer(data.equippedGpu,1,#B.gpus),
		ownedGpuIds={}, baseSlots=integer(data.baseSlots,v1 and 3 or P.StartSlots,P.MaxSlots),
		rows={}, slots={}, byUid={}, equippedUids={}, pinnedUids={}, index={},
		carry=data.carry or 0, mining=data.mining or 0, orderTime=data.orderTime or 0,
		orders=integer(data.orders or 0,0), autoSell=data.autoSell==true,
		flags=table.clone(data.flags), claimed=table.clone(data.claimed or {}),
		progress=if old then table.clone(data.progress or {}) else copyProgress(data.progress,Money.deserialize),
		savedAt=integer(data.savedAt,0), savedRate=Money.zero,
		purchases={}, shopBoosts=Shop.boosts(data.shopBoosts),
	}
	for purchaseId,productId in data.purchases or {} do
		assert(type(purchaseId)=="string" and #purchaseId>0,"invalid receipt ID")
		p.purchases[purchaseId]=integer(productId,1)
	end
	p.baseSlots=math.max(P.StartSlots,p.baseSlots)
	assert(p.carry>=0 and p.carry<1 and p.mining>=0 and p.mining<1 and p.orderTime>=0 and p.orderTime<60)
	for _,id in ipairs(array(data.ownedGpuIds)) do
		integer(id,1,#B.gpus)
		assert(not table.find(p.ownedGpuIds,id))
		table.insert(p.ownedGpuIds,id)
	end
	assert(table.find(p.ownedGpuIds,1) and table.find(p.ownedGpuIds,p.equippedGpu))
	for key,mask in data.index do
		local id=integer(tonumber(key),1,#B.models)
		p.index[tostring(id)]=integer(mask,1,63)
	end
	local highest=0
	for i,saved in ipairs(array(data.rows)) do
		local uid=integer(saved.uid,1)
		assert(not p.byUid[uid], "duplicate UID")
		local id=integer(saved.id,1,#B.models)
		local skin=integer(saved.skin,1,#B.skins)
		local protected=saved.protected
		if v1 and protected==nil then protected=saved.locked end
		assert(type(protected)=="boolean" and type(saved.giant)=="boolean")
		local model=B.models[id]
		local row={uid=uid,id=id,skin=skin,giant=saved.giant,protected=protected,
			title=model.name,hue=model.hue,rate=E.Rate(id,skin,saved.giant)}
		if not protected then row.sale=E.Sale(id,skin,saved.giant) end
		p.rows[i],p.byUid[uid]=row,row
		highest=math.max(highest,uid)
		local key=tostring(id)
		p.index[key]=bit32.bor(p.index[key] or 0,2^(skin-1),row.giant and 32 or 0)
	end
	if highest>0 then p.flags.first=true end
	p.nextUid=integer(data.nextUid or (v1 and highest+1),highest+1)
	for key,pinned in data.pinnedUids or {} do
		local uid=tonumber(key)
		assert(p.byUid[uid] and pinned==true)
		p.pinnedUids[uid]=true
	end
	local used=0
	for key,pos in data.slots do
		local uid=tonumber(key)
		assert(p.byUid[uid] and not p.slots[uid] and P.valid(pos.x,pos.z))
		used+=1
		assert(used<=p.baseSlots)
		for _,other in p.slots do assert((other.x-pos.x)^2+(other.z-pos.z)^2>=52) end
		p.slots[uid]={x=pos.x,z=pos.z,rot=integer(pos.rot,0,3)}
		p.equippedUids[uid]=true
		p.savedRate=Money.add(p.savedRate,p.byUid[uid].rate)
	end
	-- These positions remain in the inventory until the server verifies the
	-- garden pass. The base layout and validation above are unchanged.
	local count=0
	for key,pos in data.shopGarden or {} do
		local uid=tonumber(key)
		p.pendingGarden=p.pendingGarden or {}
		count+=1
		assert(count<=Profiles.gardenExtra and p.byUid[uid] and not p.slots[uid])
		assert(not p.pendingGarden[uid] and P.valid(pos.x,pos.z))
		for _,other in p.slots do assert((other.x-pos.x)^2+(other.z-pos.z)^2>=52) end
		for _,other in p.pendingGarden do assert((other.x-pos.x)^2+(other.z-pos.z)^2>=52) end
		p.pendingGarden[uid]={x=pos.x,z=pos.z,rot=integer(pos.rot,0,3)}
	end
	return p
end

local function migrateTraining(p)
	for id,zone in B.zones do
		local start,stop=Legacy.xp[id],Legacy.xp[id+1]
		if p.xp<stop then
			local fraction=(p.xp-start+p.mining)/(stop-start)
			local offset=fraction*(zone.nextXP-zone.xp)
			-- Never let rounding at a boundary unlock a new zone.
			p.xp=math.min(zone.nextXP-1,zone.xp+math.floor(offset))
			p.mining=offset%1
			return
		end
	end
	p.xp,p.mining=E.MaxXP,0
end

local function migrate(p,old,elapsed)
	migrateTraining(p)
	local rate10=old.savedRate10
	if rate10==nil then
		rate10=0
		for uid in p.slots do
			local row=p.byUid[uid]
			rate10+=Legacy.baseRates10[row.id]*Legacy.skinMultipliers[row.skin]
		end
	end
	local due10=math.floor(rate10*math.clamp(elapsed,0,28800)/10)
	local nextPC=math.min(p.pcId+1,#Legacy.pcPrices)
	local function convert(tenths)
		return Money.mul(B.computers[nextPC].price,tenths/(10*Legacy.pcPrices[nextPC]))
	end
	-- Apply the previous wallet limit before scaling. Keep sub-dollar fractions
	-- until after conversion so a partly funded purchase stays partly funded.
	local before=math.min(old.coins10+p.carry,Legacy.maxCoins10)
	local total=convert(math.min(before+due10,Legacy.maxCoins10))
	p.coins=Money.floor(total)
	p.carry=Money.toNumber(Money.sub(total,p.coins))
	p.progress=copyProgress(p.progress,function(value,key)
		assert(type(value)=="number" and value>=0 and value<=Legacy.maxCoins10)
		return Money.floor(convert(if key=="tripPay" then value else value*10))
	end)
	return Money.sub(p.coins,Money.floor(convert(before)))
end

local function loadRecord(old,initial,stamp,token)
	local p=if old then decode(old) else initial
	local elapsed=if p.savedAt>0 then stamp-p.savedAt else 0
	local credit=Money.zero
	if old and legacy(old) then
		credit=migrate(p,old,elapsed)
	elseif old then
		-- The saved multiplier applies only to this absence. Older v3 profiles
		-- have only savedRate. Live ownership must be checked again on join.
		local rate=Money.deserialize(old.offlineRate or old.savedRate)
		local total=E.Deposit(p.coins,E.Offline(rate,elapsed))
		credit=Money.sub(total,p.coins)
		p.coins=total
	end
	local record=encode(p)
	record.lock={token=token,expires=stamp+LEASE,credit=Money.serialize(credit)}
	record.savedAt=math.max(stamp,p.savedAt)
	return record
end

local function new(store,now,wait,budget)
	local active=setmetatable({}, {__mode="k"})
	local api={}

	local function update(userId,transform,prefix)
		local reason="unavailable"
		for attempt=1,4 do
			if attempt>1 then wait(2^(attempt-2)) end
			local ok,result=pcall(function()
				if budget and not budget() then reason="budget" return nil end
				return store:UpdateAsync((prefix or "player_")..userId,function(old,info)
					-- UpdateAsync may invoke this more than once on contention.
					local valid,nextRecord,why=pcall(transform,old,now())
					if not valid then reason="corrupt" return nil end
					if not nextRecord then reason=why return nil end
					return nextRecord,{userId},if info then info:GetMetadata() else {}
				end)
			end)
			if ok and result then return result end
			if not ok then reason="unavailable" end
			if reason=="corrupt" or reason=="lost" then break end
		end
		return nil,reason
	end

	-- A legacy session can only write v2 under its own lease. Reserve the old
	-- key first, save a standalone recovery copy, then replace it with v3 under
	-- the same lease. No DataStore call runs inside another UpdateAsync callback.
	local function upgrade(userId,locked)
		local token,expires=locked.lock.token,locked.lock.expires
		local original=table.clone(locked)
		original.lock=nil
		local backup,why=update(userId,function(previous,stamp)
			if stamp>=expires or (previous and previous.expires>expires) then return nil,"lost" end
			return {expires=expires,record=original}
		end,backupPrefix)
		if not backup then
			-- A transient backup outage should not keep the player locked out.
			update(userId,function(old)
				if not old or not legacy(old) or not old.lock or old.lock.token~=token then return nil,"lost" end
				return original
			end)
			return nil,"backup "..why
		end
		return update(userId,function(old,stamp)
			if not old or not old.lock or old.lock.token~=token or old.lock.expires<=stamp then return nil,"lost" end
			if old.version==VERSION then return old end -- committed, acknowledgement lost
			return loadRecord(old,nil,stamp,token)
		end)
	end

	function api.valid(p)
		local session=active[p]
		return session~=nil and not session.closing and now()<session.expires
	end

	function api.load(p)
		if active[p] then return false,"already loaded" end
		local token=Http:GenerateGUID(false)
		local session={token=token,expires=0}
		active[p]=session
		local result,reason=update(p.userId,function(old,stamp)
			if old~=nil and old.lock then
				local lock=old.lock
				assert(type(lock.token)=="string")
				if integer(lock.expires,0)>stamp then
					-- A committed load whose acknowledgement was lost. Return
					-- the same deposit without running offline accrual again.
					if lock.token==token then return old end
					return nil,"busy"
				end
			end
			if old and legacy(old) then
				decode(old) -- reject a malformed record before writing the lease
				local locked=table.clone(old)
				locked.lock={token=token,expires=stamp+LEASE}
				return locked
			end
			return loadRecord(old,p,stamp,token)
		end)
		if result and legacy(result) then result,reason=upgrade(p.userId,result) end
		if not result then active[p]=nil return false,reason end
		local ok,profile=pcall(decode,result)
		if not ok or result.lock.expires<=now() then active[p]=nil return false,"invalid load" end
		for key,value in profile do p[key]=value end
		p.lastTick=time()
		session.expires=result.lock.expires
		return true,Money.deserialize(result.lock.credit)
	end

	function api.save(p,release)
		if not api.valid(p) then return false,"lost" end
		local session=active[p]
		if release then
			session.closing=true
			while session.writing do wait(.1) end
		elseif session.writing then
			return false,"busy"
		end
		if active[p]~=session then return false,"lost" end
		local encoded,snapshot=pcall(encode,p)
		if not encoded or not pcall(decode,snapshot) then return false,"invalid snapshot" end
		snapshot.savedAt=math.max(now(),p.savedAt)
		session.writing=true
		local result,reason=update(p.userId,function(old,stamp)
			if not old or old.version~=VERSION then return nil,"lost" end
			if release and old.closedBy==session.token then return old end
			if not old.lock or old.lock.token~=session.token or old.lock.expires<=stamp
				or old.revision>snapshot.revision then return nil,"lost" end
			local nextRecord=table.clone(snapshot)
			if release then nextRecord.closedBy=session.token
			else nextRecord.lock={token=session.token,expires=stamp+LEASE} end
			return nextRecord
		end)
		session.writing=false
		if result then
			p.savedAt=result.savedAt
			if release then active[p]=nil else session.expires=result.lock.expires end
			return true
		end
		if release or reason=="lost" or reason=="corrupt" then active[p]=nil end
		return false,reason
	end
	return api
end

-- Never request access to the production DataStore in Studio, even if Studio
-- API access has been enabled. Unit tests supply a separate in-memory store.
local Store
if game:GetService("RunService"):IsStudio() or game.GameId==0 then
	Store={
		load=function() return true,Money.zero end,
		valid=function() return true end,
		save=function() return true end,
		newForTests=new,
	}
else
	local service=game:GetService("DataStoreService")
	local backend={}
	function backend:UpdateAsync(key,fn)
		return service:GetDataStore("GrowAI_Profiles"):UpdateAsync(key,fn)
	end
	Store=new(backend,os.time,task.wait,function()
		return service:GetRequestBudgetForRequestType(Enum.DataStoreRequestType.StandardRead)>0
			and service:GetRequestBudgetForRequestType(Enum.DataStoreRequestType.StandardWrite)>0
	end)
end
return table.freeze(Store)
