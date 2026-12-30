local Money=require(game.ReplicatedStorage.Money)
-- The server owns the wallet, collection and single PC training bonus.
local catalog = require(game.ReplicatedStorage.PetCatalog)
local C = require(game.ReplicatedStorage.ClubCatalog)
local E = require(game.ServerStorage.Economy)
local compact = require(game.ReplicatedStorage.Protocol).compact
local Pets = {}

local function valid(n, limit)
	return type(n) == "number" and n >= 0 and n <= limit and n % 1 == 0
end

local function xp(p,id)
	local value=p.progress["petXP"..id]
	return if valid(value,C.levels[#C.levels]) then value else 0
end
local function trip(p,mask)
	local r=p.progress
	if not C.index(r.tripPet,#catalog) or not C.has(mask,r.tripPet) or not C.index(r.tripRoute,#C.routes)
		or not valid(r.tripEnd,9007199254740991) or not Money.valid(r.tripPay) then return nil end
	return r.tripPet
end
-- Old saves have neither field. Never give a bonus for an unowned selection.
local function selection(p)
	local mask, id = p.progress.petMask, p.progress.petEquipped
	if not valid(mask, 2^#catalog - 1) then mask = 0 end
	if not valid(id, #catalog) or id == 0 or not bit32.btest(mask, 2^(id-1)) or trip(p,mask)==id then
		return mask, 0, 0
	end
	local _,stage=C.growth(xp(p,id))
	return mask, id, catalog[id].bonus+stage-1,stage
end

function Pets.state(p)
	local mask, equipped, bonus = selection(p)
	return {mask=mask, equipped=equipped, bonus=bonus}
end

function Pets.multiplier(p)
	local _, _, bonus = selection(p)
	return 1 + bonus / 100
end

function Pets.perk(p,key)
	local _,id,_,stage=selection(p)
	local spec=C.abilities[id]
	return if spec and spec.key==key then spec.amount[stage] else 0
end

function Pets.stage(p)
	local _,_,_,stage=selection(p)
	return stage or 0
end

local function add(p,id,amount)
	local old=xp(p,id)
	local value=math.min(C.levels[#C.levels],old+amount)
	local before,form=C.growth(old)
	local level,stage=C.growth(value)
	p.progress["petXP"..id]=value
	return if level==before then nil else {id=id,level=level,stage=stage,evolved=stage~=form}
end

function Pets.earn(p,amount)
	local _,id=selection(p)
	if id>0 then return add(p,id,amount) end
end

-- A small instant harvest for the two early companions. A throw
-- must have been accepted by the server, so replaying a UI cannot pay twice.
function Pets.afterThrow(p,perfect)
	local seconds=Pets.perk(p,"harvest")+(perfect and Pets.perk(p,"honey") or 0)
	local old=p.coins
	p.coins=E.Deposit(old,Money.mul(p.savedRate,seconds))
	return Pets.earn(p,if perfect then 6 else 4),Money.sub(p.coins,old)
end

local function reward(p,route)
	return Money.max(Money.mul(p.savedRate,route.harvest),route.floor)
end
function Pets.journal(p)
	local mask=selection(p)
	local r=p.progress
	local result={levels={},prices={}}
	for i in catalog do result.levels[i]=if C.has(mask,i) then xp(p,i) else 0 end
	for i,route in C.routes do result.prices[i]=reward(p,route) end
	if trip(p,mask) then
		result.trip={id=r.tripPet,route=r.tripRoute,ends=r.tripEnd,pay=r.tripPay}
	end
	return result
end

-- One departure at a time. Persist the deadline and the payout at dispatch,
-- independent of offline earnings, joins, later garden changes or client time.
function Pets.expedition(p,action,a,stamp)
	if type(a)~="table" or a.revision~=p.revision or not C.index(a.id,#catalog) then return false,"Refresh pets" end
	local mask,equipped=selection(p)
	local r,id=p.progress,a.id
	if not C.has(mask,id) then return false,"Choose an owned pet" end
	if action=="SendPet" then
		if trip(p,mask) then return false,"Finish your current trip first" end
		if not C.index(a.route,#C.routes) then return false,"Choose a route" end
		local route=C.routes[a.route]
		r.tripPet,r.tripRoute,r.tripEnd,r.tripPay=id,a.route,math.ceil(stamp+route.seconds),reward(p,route)
		if equipped==id then r.petEquipped=0 end
		p.revision+=1
		return true,catalog[id].name.." left for "..route.name
	elseif action~="ClaimPet" or trip(p,mask)~=id or a.ends~=r.tripEnd then
		return false,"No matching expedition"
	end
	if stamp<r.tripEnd then return false,"Your pet is still exploring" end
	local earned=C.tripXP(xp(p,id),r.tripRoute)
	local paid=r.tripPay
	r.tripPet,r.tripRoute,r.tripEnd,r.tripPay=nil,nil,nil,nil
	r.trips=(r.trips or 0)+1
	p.coins=E.Deposit(p.coins,paid)
	if equipped==0 then r.petEquipped=id end
	local growth=add(p,id,earned)
	p.revision+=1
	local detail=if earned>0 then "+"..earned.." pet XP" else "Pet at max level"
	return true,"Returned  +$"..compact(paid).."    "..detail,growth
end

function Pets.apply(p, action, a)
	if type(a) ~= "table" or a.revision ~= p.revision or not valid(a.id, #catalog) then
		return false, "Refresh pet shop"
	end
	local id = a.id
	local mask, equipped = selection(p)
	local bit = id > 0 and 2^(id-1) or 0
	local owned = bit32.btest(mask, bit)
	if action == "BuyPet" and id > 0 then
		if owned then return false, "Already owned" end
		local cost = catalog[id].price
		if Money.compare(p.coins,cost)<0 then return false, "Not enough coins" end
		p.coins=Money.sub(p.coins,cost)
		mask = bit32.bor(mask, bit)
	elseif action == "EquipPet" then
		if id>0 and trip(p,mask)==id then return false,"Pet on expedition" end
		if id == equipped or (id > 0 and not owned) then return false, "Choose an owned pet" end
	else
		return false, "Unknown pet request"
	end
	p.progress.petMask, p.progress.petEquipped = mask, id
	p.revision += 1
	if id == 0 then return true, "Pet unequipped" end
	local pet = catalog[id]
	return true, pet.name .. " follows you   +" .. Pets.state(p).bonus .. "% PC XP"
end

return table.freeze(Pets)
