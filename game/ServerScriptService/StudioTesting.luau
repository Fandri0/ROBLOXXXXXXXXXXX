-- Personal, session-only playtest controls. Never enabled on published servers.
local Run = game:GetService("RunService")
local B = require(game.ServerStorage.Balance)
local E = require(game.ServerStorage.Economy)
local P = require(game.ReplicatedStorage.Protocol)
local T = {}

function T.state(p)
	if not Run:IsStudio() then return nil end
	local d, z = E.Distance(p.xp, p.studioPower or 1, P.MaxZone)
	return {power = p.studioPower, distance = d, zone = z, maxed = p.studioMaxed == true}
end

function T.apply(p, a)
	if not Run:IsStudio() then return false, "Studio only" end
	if type(a) ~= "table" then return false, "Invalid test control" end
	if a.mode == "Max" then
		p.xp = B.zones[P.MaxZone].nextXP
		p.mining = 0
		p.pcId = #B.computers
		p.ownedGpuIds = {}
		for i in B.gpus do table.insert(p.ownedGpuIds, i) end
		p.equippedGpu = #B.gpus
		p.baseSlots = P.MaxSlots
		p.coins10 = math.max(p.coins10, B.gpus[14].price * 10)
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
