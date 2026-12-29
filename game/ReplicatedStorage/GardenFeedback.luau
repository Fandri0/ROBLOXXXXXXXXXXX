-- Short local cues only for a newly confirmed state or a real discovery.
local gui=game:GetService("GuiService")
local foley=require(script.Parent.GardenSFX)
local Feedback={}

function Feedback.menu()
	foley.play("Menu")
end

function Feedback.signal(data)
	if data.preview then return nil end
	local hit=if data.target then data.target==data.zoneId else data.perfect and not data.first
	if data.fresh or (data.wins and #data.wins>0) then
		return if hit then "TargetDiscovery" else "Discovery"
	end
	return if hit then "OnTarget" else "Duplicate"
end

local last
function Feedback.result(data,level)
	if data==last then return end
	local cue=Feedback.signal(data)
	if not cue then return end
	last=data
	if gui.ReducedMotionEnabled then return end
	if level==3 and (cue=="Discovery" or cue=="TargetDiscovery") then cue="Rare" end
	foley.play(cue)
end

-- Legacy garden snapshots report the active Pulse / G-Plex link via
-- orderLeft, and only successful slot purchases and placements have events.
local incomeStarted=false
function Feedback.sync(before,p,event)
	if not before or before.userId~=p.userId or before.plotId~=p.plotId then
		incomeStarted=p.used>0
		return
	end
	if before.revision>=p.revision then return end
	local first=not incomeStarted and p.used>0
	incomeStarted=incomeStarted or p.used>0
	if gui.ReducedMotionEnabled then return end
	if event=="Bought" then
		foley.play("Purchase")
	elseif event=="Placed" or event=="Notice" then
		if p.orderLeft and not before.orderLeft then
			foley.play("Pair")
		elseif first then
			foley.play("Income")
		elseif event=="Placed" then
			foley.play(if p.used<before.used then "Store" else "Place")
		elseif p.gpu~=before.gpu then
			foley.play("Equip")
		end
	end
end

return table.freeze(Feedback)
