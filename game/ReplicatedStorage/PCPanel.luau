-- The live garden supplies the desk, including the player's current hardware.
local W=require(script.Parent.ClubWidgets)
local display=require(script.Parent.DisplayNames)
local motion=require(script.Parent.MotionSettings)
local protocol=require(script.Parent.Protocol)
local Money=require(script.Parent.Money)
local V=Vector3.new

return function(sheet,send,close,notice)
	local panel=W.box(sheet,"Computer",11,54,404,268)
	panel.Visible=false
	local balance=W.wallet(panel,"Balance",201,-48,153,41,20)
	local stage=W.card(panel,"Stage",0,0,208,268,"E1F7EE")
	local level=W.label(stage,"Level",11,6,186,25,"",W.ink,18,"left")
	local view,cam=W.viewport(stage,"Preview",4,32,200,138,33)
	local fallback=W.icon(stage,8,56,52,96,96)
	local goal=W.label(stage,"NextZone",9,170,190,20,"",W.soft,13,nil,true)
	local progress=W.bar(stage,"Progress",12,195,184,6,"38C699")
	W.button(stage,"Use",9,214,190,45,"Use PC","blue",function()
		send("PC")
		close()
	end,18)

	local details=W.card(panel,"Details",217,0,187,268)
	local function stat(y,icon,label)
		W.icon(details,icon,11,y+2,23,23)
		W.label(details,"Label",40,y,60,27,label,W.soft,14,"left")
		return W.label(details,label,99,y,77,27,"",W.ink,16,"right")
	end
	local xp=stat(9,18,"XP")
	local rate=stat(40,19,"XP/sec")
	local range=stat(71,14,"Range")
	local nextPC=W.box(details,"Next",9,108,169,96,"EFF4FA",12)
	W.label(nextPC,"Heading",6,6,157,24,"Next PC",W.soft,15)
	local name=W.label(nextPC,"Name",6,30,157,30,"",W.ink,19)
	local speed=W.label(nextPC,"Speed",6,62,157,24,"",W.mint,16)
	local upgrade=W.button(details,"UpgradePC",9,214,169,45,"","green",nil,17)
	local state,model,focus,radius,hardware
	local nextTap=0
	local api={}
	upgrade.Activated:Connect(function()
		if not panel.Visible or not state.nextPc or time()<nextTap then return end
		local pc=state.nextPc
		if Money.compare(state.coins,pc.price)<0 then
			notice("Need $"..protocol.compact(Money.sub(pc.price,state.coins)).." more")
			return
		end
		nextTap=time()+.75
		send("BuyPc",{id=pc.id,revision=state.revision})
	end)
	function api.step(t)
		if not model then return end
		local yaw=motion.limited() and .24 or math.sin(t*.82)*.45
		cam.CFrame=CFrame.lookAt(focus+V(math.sin(yaw),.29,math.cos(yaw))*radius,focus)
	end
	function api.refresh(p,garden)
		state=p
		panel.Visible=true
		local desk=garden and garden:FindFirstChild("PC")
		if desk and (not model or hardware~=desk:GetAttribute("HardwareLevel")) then
			if model then model:Destroy() end
			hardware=desk:GetAttribute("HardwareLevel")
			model=desk:Clone()
			model:PivotTo(CFrame.identity)
			model.Parent=view
			local cf,size=model:GetBoundingBox()
			focus=cf.Position-V(0,.035*size.Y,0)
			radius=math.max(size.Y*2.4,size.X*1.71,size.Z*1.78)
			api.step(time())
		end
		fallback.Visible=not model
		local fmt=protocol.compact
		level.Text="Level "..p.pcId
		balance.Text="$"..fmt(p.coins)
		xp.Text=fmt(p.xp)
		rate.Text="+"..protocol.xpRate(p.speed)
		range.Text=fmt(p.distance).." m"
		goal.Text=p.nextZone and display(p.nextZone).."    "..fmt(p.nextDistance-p.distance).."m to go" or "Last zone reached"
		progress(p.nextDistance and p.distance/p.nextDistance or 1)
		local pc=p.nextPc
		name.Text=pc and display(pc.name) or "Max level"
		speed.Text=pc and "+"..protocol.xpRate(pc.xpPerSecond*p.pcScale).." XP/s" or "All PCs unlocked"
		upgrade.Caption.Text=pc and "Upgrade   $"..fmt(pc.price) or "Max"
		upgrade.Interactable=pc~=nil
		W.tint(upgrade,pc and Money.compare(p.coins,pc.price)>=0 and "green" or "dim")
	end
	function api.hide()
		panel.Visible=false
		if model then model:Destroy() model=nil end
	end
	return api
end
