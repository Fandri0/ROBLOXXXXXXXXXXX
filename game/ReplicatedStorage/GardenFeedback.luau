-- Client-only cues. The scene may stream in and out many times. Only a
-- transition in the owner's confirmed snapshot can start a celebration.
local motion=require(script.Parent.MotionSettings)
local Feedback={}
local selected,focus,recent,owner,active

local foley=require(script.Parent.GardenSFX)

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
	if motion.limited() then return end
	if level==3 and (cue=="Discovery" or cue=="TargetDiscovery") then cue="Rare" end
	foley.play(cue)
end

local function find(pairs,uid)
	if not uid or not pairs then return end
	for _,pair in pairs do
		if uid==pair.a or uid==pair.b then return pair end
	end
end

-- Comparing both members matters when a different copy of the same AI
-- replaces a partner. Timer changes and reordering are not new matches.
function Feedback.transition(before,p,event)
	if not before or before.userId~=p.userId or before.plotId~=p.plotId
		or before.revision>=p.revision or (event~="Placed" and event~="Notice") then return end
	for _,pair in p.bonds.active do
		local old=find(before.bonds.active,pair.a)
		if not old or old.a~=pair.a or old.b~=pair.b then return "Pair",pair.a,pair.b end
	end
	if not before.hasPlaced and p.hasPlaced and before.used==0 and p.used==1 then
		for uid in p.positions do return "Income",tonumber(uid) end
	end
end

-- A rejected request can also produce a Notice. Check ownership before
-- equipment, since buying a GPU or a pet equips it in the same snapshot.
function Feedback.action(before,p,event)
	if not before or before.userId~=p.userId or before.plotId~=p.plotId
		or before.revision>=p.revision then return end
	if event=="Placed" then return if p.used<before.used then "Store" else "Place" end
	if event=="Bought" then return "Purchase" end
	if event~="Notice" then return end
	if p.pcId>before.pcId or #p.ownedGpuIds>#before.ownedGpuIds
		or p.pets.mask>before.pets.mask then return "Purchase" end
	if p.equippedGpu~=before.equippedGpu or p.pets.equipped~=before.pets.equipped then
		return "Equip"
	end
end

function Feedback.select(uid)
	selected=uid
	focus=find(active,uid)
end

function Feedback.sync(before,p,event)
	if not before or owner~=p.userId or before.plotId~=p.plotId then
		selected,recent=nil,nil
	end
	owner,active=p.userId,p.bonds.active
	focus=find(active,selected)
	local kind,a,b=Feedback.transition(before,p,event)
	if kind then
		recent={a=a,b=b,at=time()}
	end
	local cue=kind or Feedback.action(before,p,event)
	if cue and not motion.limited() then foley.play(cue) end
	if not kind and recent then
		local pair=find(active,recent.a)
		if not p.positions[tostring(recent.a)] or (recent.b and (not pair or pair.b~=recent.b)) then
			recent=nil
		end
	end
end

function Feedback.focus(t)
	if recent and t-recent.at>1.8 then recent=nil end
	return owner,focus or recent
end
return table.freeze(Feedback)
