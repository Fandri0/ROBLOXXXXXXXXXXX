-- One live viewport, opened from an Index entry. Only the collected finishes
-- are available here. The giant bit is recorded independently of the finish.
local Run=game:GetService("RunService")
local display=require(script.Parent.DisplayNames)
local art=require(script.Parent.Sculpture)
local scale=require(script.Parent.ArtifactScale)
local palette=require(script.Parent.RevealPalette)
local motion=require(script.Parent.MotionSettings)
local Money=require(script.Parent.Money)
local W=require(script.Parent.ClubWidgets)
local U,V,F=UDim2.fromOffset,Vector3.new,CFrame.new
local names={"Basic","Gold","Diamond","Emerald","Rainbow"}
local colors={"435D83",W.gold,"076881",W.mint,"9F3183"}
return function(sheet,catalog)
	local layer=W.box(sheet,"Specimen",11,54,404,268)
	layer.Visible=false layer.Active=true layer.ZIndex=6
	local field=W.card(layer,"Stage",0,0,220,268,"E1F7EE")
	local view,camera=W.viewport(field,"Exhibit",2,3,216,215,31)
	local details=W.card(layer,"Details",228,0,176,268)
	local info=W.box(details,"Info",8,0,160,139)
	local title=W.label(info,"Name",0,5,160,28,"",W.ink,23)
	local rarity,badge=W.pill(info,"Rarity",27,35,106,23,"",W.ink)
	local height=W.label(info,"Size",0,63,160,21,"",W.soft,13,nil,true)
	local kind=W.label(info,"Finish",0,85,160,22,"",W.ink,16)
	local income=W.label(info,"Income",0,108,160,26,"",W.mint,20)
	local rotateL=W.button(field,"Left",9,222,45,37,"‹","blue",nil,24)
	local rotateR=W.button(field,"Right",166,222,45,37,"›","blue",nil,24)
	W.label(field,"Rotate",54,222,112,37,"Rotate",W.ink,16)
	local skin=W.button(details,"Finish",9,140,158,35,"Next skin","purple",nil,16)
	local xl=W.button(details,"Giant",9,181,158,35,"Show XL","gold",nil,16)
	local back=W.button(details,"Back",9,222,158,37,"‹  Back","blue",nil,16)
	local model,step,loop,entry,unlocked,selected,angle,xlarge,seconds,skinMultipliers,giantMultiplier
	local function stop()
		if loop then loop:Disconnect() loop=nil end
		if model then model:Destroy() model=nil step=nil end
		if layer.Visible then
			layer.Visible=false
			catalog.Visible=true
		end
	end
	local function pose()
		local yaw=angle+(motion.limited() and 0 or .23*math.sin(seconds*1.35))
		model:PivotTo(CFrame.Angles(0,yaw,0))
		step(motion.limited() and 0 or seconds)
	end
	local function show()
		if model then model:Destroy() end
		local finish=unlocked[selected]
		local id=entry.id
		local index=scale.tier(id)
		local style=palette.make({row={},rarity=palette.name(index)})
		local h=scale.height(id,xlarge)
		title.Text=display(entry.name)
		rarity.Text=style.rarity rarity.TextColor3=style.ink
		badge.BackgroundColor3=style.ice
		field.BackgroundColor3=style.tint:Lerp(Color3.fromHex(W.white),.83)
		height.Text=string.format("×%.2f    %.1f studs",h/2.4,h)
		kind.Text=(xlarge and "XL   " or "")..names[finish] kind.TextColor3=Color3.fromHex(colors[finish])
		local rate=Money.mul(entry.income,skinMultipliers[finish]*(xlarge and giantMultiplier or 1))
		income.Text="$"..Money.format(rate).."/s"
		xl.Caption.Text=xlarge and "Show normal" or "Show XL"
		model,step=art({id=id,hue=entry.hue,skin=finish,giant=xlarge},F())
		model.Parent=view
		local w=scale.layout(id,xlarge).radius*h/3
		-- Stable lens for the whole rotation. The front and rear of a wide
		-- exhibit may move closer than the bounding box at rest.
		local distance=math.max(w*1.86,h*1.92)+w*.39
		camera.CFrame=CFrame.lookAt(V(0,.068,1).Unit*distance,V(0,0,0))
		pose()
	end
	rotateL.Activated:Connect(function() angle-=math.pi/4 pose() end)
	rotateR.Activated:Connect(function() angle+=math.pi/4 pose() end)
	back.Activated:Connect(stop)
	skin.Activated:Connect(function() selected=selected%#unlocked+1 show() end)
	xl.Activated:Connect(function() xlarge=not xlarge show() end)
	sheet:GetPropertyChangedSignal("Visible"):Connect(function() if not sheet.Visible then stop() end end)
	layer.Destroying:Connect(stop)
	return function(m,mask,state)
		stop()
		if not m or not mask or mask==0 then return end
		unlocked={}
		for i=1,5 do if bit32.btest(mask,2^(i-1)) then table.insert(unlocked,i) end end
		if #unlocked==0 then return end
		skinMultipliers,giantMultiplier=state.skinMultipliers,state.giantMultiplier
		entry,selected,angle,xlarge,seconds=m,#unlocked,-.14,false,0
		skin.Visible=#unlocked>1
		xl.Visible=bit32.btest(mask,32)
		skin.Position=U(9,xl.Visible and 140 or 181)
		local options=(skin.Visible and 1 or 0)+(xl.Visible and 1 or 0)
		info.Position=U(8,(2-options)*20)
		catalog.Visible=false
		layer.Visible=true
		show()
		local dt=0
		loop=Run.Heartbeat:Connect(function(delta)
			dt+=delta
			if dt<.033 or motion.limited() then return end
			seconds+=dt dt=0 pose()
		end)
	end
end
