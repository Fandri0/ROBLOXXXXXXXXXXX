local Money=require(game.ReplicatedStorage.Money)
-- Personal, session-only playtest controls. Never enabled on published servers.
local Run = game:GetService("RunService")
local B = require(game.ServerStorage.Balance)
local E = require(game.ServerStorage.Economy)
local P = require(game.ReplicatedStorage.Protocol)
local T = {}

function T.state(p)
	if not Run:IsStudio() then return nil end
	local d, z = E.Distance(p.xp, p.studioPower or 1, P.MaxZone)
	return {preview=p.previewComet==true, power = p.studioPower, distance = d, zone = z, maxed = p.studioMaxed == true}
end

function T.apply(p, a)
	if not Run:IsStudio() then return false, "Studio only" end
	if type(a) ~= "table" then return false, "Invalid test control" end
	if a.mode=="Preview" then
		p.previewComet=not p.previewComet
		return true,if p.previewComet then "Comet preview    after the tutorial" else "Normal Starfall schedule"
	elseif a.mode=="ClubKit" then
		local r=p.progress
		r.petMask=127
		if not r.tripPet then r.petEquipped=1 end
		for i,n in {20,24,44,70,102,142,240} do
			r["petXP"..i]=math.max(r["petXP"..i] or 0,n)
		end
		p.coins=Money.max(p.coins,Money.from(1e14))
		p.revision+=1
		return true,"Studio    Club kit ready"
	elseif a.mode=="FinishTrip" then
		if not p.progress.tripPet then return false,"Send a pet on a trip first" end
		p.progress.tripEnd=math.floor(workspace:GetServerTimeNow())-1
		p.revision+=1
		return true,"Studio    Collect your expedition"
	elseif a.mode=="Demo" then
		local profile=require(game.ServerScriptService.Profiles)
		local blank=next(p.slots)==nil
		for i,id in {1,39,160,161,162,163,108,109,11} do
			if not p.index[tostring(id)] then profile.award(p,{id=id,skin=1,giant=false}) end
			if not blank then continue end
			-- Preserve any existing arrangement. Only fill a completely empty garden.
			for _,row in p.rows do
				if row.id==id then
					local x,z=P.auto(i)
					profile.place(p,{uid=row.uid,x=x,z=z,rot=0})
					break
				end
			end
		end
		profile.restore(p)
		return true,"Studio only    Try the pairs in My AIs"
	elseif a.mode == "Max" then
		p.xp = B.zones[P.MaxZone].nextXP
		p.mining = 0
		p.pcId = #B.computers
		p.ownedGpuIds = {}
		for i in B.gpus do table.insert(p.ownedGpuIds, i) end
		p.equippedGpu = #B.gpus
		p.baseSlots = P.MaxSlots
		p.coins = Money.max(p.coins, B.computers[22].price)
		p.studioMaxed = true
	elseif a.mode == "Auto" then
		p.studioPower = nil
	elseif a.mode == "Power" then
		local n = a.value
		if type(n) ~= "number" or n ~= n or math.abs(n) == math.huge then
			return false, "Invalid power"
		end
		p.studioPower = math.round(math.clamp(n, 0, 1) * 100) / 100
	else
		return false, "Unknown test control"
	end
	p.revision += 1
	return true, a.mode == "Max" and "MAX: " .. (B.zones[P.MaxZone].stop - 1) .. "m reach, best PC/GPU, 30 slots" or a.mode == "Auto" and "Timing meter ON" or "Fixed power: " .. math.round(p.studioPower * 100) .. "%"
end

return table.freeze(T)
