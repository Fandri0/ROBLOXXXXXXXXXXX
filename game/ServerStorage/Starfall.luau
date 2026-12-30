-- One attempt per accepted throw. A client can request a start and a tap, never a score.
local P = require(game.ReplicatedStorage.Protocol)
local Starfall = {}
local chance, halfWindow = .48, .32

-- The quarter-hour schedule is common to all servers. Optional balance overrides
-- are sampled only for new throws. An ongoing catch always keeps its own timing.
function Starfall.start()
	if game:GetService("RunService"):IsStudio() then return end
	task.spawn(function()
		local ok, snapshot = pcall(function() return game:GetService("ConfigService"):GetConfigAsync() end)
		if not ok then return end
		local function apply()
			local rate=snapshot:GetValue("GrowAI_StarfallChance")
			local width=snapshot:GetValue("GrowAI_StarfallWindowMs")
			chance=if typeof(rate)=="number" and rate>=0 and rate<=1 then rate else .48
			halfWindow=if typeof(width)=="number" and width>=180 and width<=500 then width/1000 else .32
		end
		pcall(apply)
		snapshot.UpdateAvailable:Connect(function()
			pcall(function() snapshot:Refresh() apply() end)
		end)
	end)
end

function Starfall.offer(s,id,now,ordinary,roll,extension,preview)
	s.comet=nil
	if not ordinary then return nil end
	local active=P.starfall(now)
	if not preview and (not active or roll>=chance) then return nil end
	s.comet={id=id, validUntil=now+12, width=halfWindow+(extension or 0)}
	return id
end

function Starfall.open(s,id,now)
	local a=s.comet
	if not a or a.id~=id or now>=a.validUntil or a.center then return nil end
	a.center=now+1.65
	a.validUntil=a.center+a.width+.45
	return {id=id,center=a.center,width=a.width}
end

function Starfall.tap(s,id,now,latency)
	local a=s.comet
	if not a or a.id~=id or not a.center then return nil end
	s.comet=nil
	local tapTime=now-math.clamp(latency or 0,0,.18)
	return now<a.validUntil and math.abs(tapTime-a.center)<=a.width
end
return table.freeze(Starfall)
