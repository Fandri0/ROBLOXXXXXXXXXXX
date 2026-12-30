local W=require(script.Parent.ClubStyle)
local style=require(script.Parent.HUDStyle)
local C=require(script.Parent.ClubCatalog)
local P=require(script.Parent.Protocol)
local art=require(script.Parent.PetArt)
local pets=require(script.Parent.PetCatalog)
local H,F,V=Color3.fromHex,CFrame,Vector3.new

local function portrait(view,cam,id,stage)
	local model,pose=art.build(id,stage)
	model.Parent=view
	return function(t,thumb)
		local size=view.AbsoluteSize
		local aspect=math.max(.95,size.X/math.max(1,size.Y))
		local distance,center=art.portrait(id,stage,aspect)
		local focus=V(0,center,0)
		local angle=thumb and .18 or .21+.27*math.sin(1.11*t)
		cam.CFrame=F.lookAt(focus+V(math.sin(angle),.12,math.cos(angle))*distance,focus)
		pose(F.identity,t,0)
	end,model
end

return function(ctx)
	local root,w,h,tall=ctx.body,ctx.w,ctx.h,ctx.tall
	local mem=ctx.memory
	local function journal() return ctx.info.club.journal end
	local function owned(id) return C.has(ctx.info.pets.mask,id) end
	local selected=mem.pet or (journal().trip and journal().trip.id) or math.max(ctx.info.pets.equipped,1)
	local route=mem.route or 1
	local y=tall and 55 or 69
	local gap=tall and 5 or 8
	local tw=(w-(#pets-1)*gap)/#pets
	local tiles={}
	local refresh,pose,model,lastKey
	local nextTripTap=0
	for i,pet in pets do
		local tile=W.option(root,"Pet"..i,(i-1)*(tw+gap),0,tw,y-10,"panel",tall and 2 or 2.6)
		local view,cam=W.viewport(tile,"Thumbnail",0,1,tw,y-(tall and 12 or 23),30)
		local draw=portrait(view,cam,i,1)
		draw(.42,true)
		local value=W.label(tile,"Value",2,y-28,tw-4,16,"",W.soft,13)
		value.Visible=not tall
		local state=W.box(tile,"Active",tw-11,4,8,8,W.mint,4)
		tile.Activated:Connect(function()
			selected=i mem.pet=i mem.form=nil
			refresh()
		end)
		local tone=H(pet.tone)
		tiles[i]={button=tile,value=value,state=state,
			gradient=ColorSequence.new(tone:Lerp(H(W.white),.15),tone:Lerp(H("19164F"),.66))}
	end
	local lw=tall and w or 304
	local lh=tall and h-y-258 or h-y
	local rx,ry,rw=tall and 0 or lw+12,tall and y+lh+9 or y,tall and w or w-lw-12
	local left=W.card(root,"PetView",0,y,lw,lh,"purple")
	style.shine(left)
	local hero,cam=W.viewport(left,"Creature",0,31,lw,lh-114,29)
	local name=W.label(left,"Name",13,7,lw-130,27,"",W.ink,21,"left")
	local status=W.pill(left,"Status",lw-108,9,96,23,"",W.ink)
	local level=W.label(left,"Level",13,lh-86,130,23,"",W.ink,15,"left")
	local xp=W.label(left,"XP",145,lh-86,lw-158,23,"",W.ink,14,"right")
	local bar=W.bar(left,"Growth",13,lh-60,lw-26,8,"81FA4D")
	local stages={}
	for i,stage in C.stages do
		local width=(lw-38)/3
		stages[i]=W.button(left,"Form"..i,11+(i-1)*(width+8),lh-44,width,34,stage.." "..({1,3,6})[i],"dim",function()
			mem.form=i refresh()
		end,14)
	end
	local right=W.card(root,"Expedition",rx,ry,rw,h-ry)
	local ability=W.label(right,"Power",13,5,rw-26,25,"",W.ink,17,"left")
	local tip=W.label(right,"Tip",13,29,rw-26,20,"",W.soft,14,"left")
	local lines={}
	local timeX=tall and 126 or 134
	local rewardX=timeX+59
	for i,trip in C.routes do
		local b=W.option(right,"Route"..i,11,54+(i-1)*40,rw-22,34,"inset",2)
		W.icon(b,({3,15,18})[i],6,5,25,25)
		-- A one-line height keeps TextScaled from wrapping short routes and times.
		W.label(b,"Name",36,8,timeX-38,18,trip.name,W.ink,15,"left")
		W.label(b,"Time",timeX,8,56,18,(trip.seconds/60).." min",W.soft,13)
		local pay=W.label(b,"Reward",rewardX,8,rw-rewardX-32,18,"",trip.color,14,"right")
		b.Activated:Connect(function()
			local current=journal().trip
			if current then
				selected=current.id mem.pet=selected mem.form=nil
			else route=i mem.route=i end
			refresh()
		end)
		lines[i]={button=b,cost=pay}
	end
	local hint=W.label(right,"Hint",8,171,rw-16,24,"",W.soft,14)
	W.button(right,"Shop",10,198,98,41,"Pet shop","blue",function() ctx.shop(selected) end,15)
	local go=W.button(right,"Trip",115,198,rw-125,41,"Send","green",function()
		if time()<nextTripTap then return end
		local current=journal().trip
		if current then
			if selected~=current.id then
				selected=current.id mem.pet=selected mem.form=nil
				refresh()
			elseif current.ends<=workspace:GetServerTimeNow() then
				nextTripTap=time()+.8
				mem.form=nil
				ctx.request("ClaimPet",{id=current.id,ends=current.ends})
			else ctx.toast("Exploring    "..C.formatTime(current.ends-workspace:GetServerTimeNow())) end
		elseif not owned(selected) then
			ctx.shop(selected)
		else
			nextTripTap=time()+.6
			ctx.request("SendPet",{id=selected,route=route})
		end
	end,15)
	local function clock(stamp)
		local current=journal().trip
		if not current then return end
		local leftTime=current.ends-stamp
		if selected~=current.id then
			go.Caption.Text=pets[current.id].name.."   ›"
			hint.Text=if leftTime<=0 then "Your pet is back!" else "One trip at a time    "..C.formatTime(leftTime)
			W.tint(go,"purple")
		elseif leftTime<=0 then
			local earned=C.tripXP(journal().levels[selected],current.route)
			local detail=if earned>0 then "+"..earned.." pet XP" else "Max level"
			hint.Text="Ready!   +$"..P.compact(current.pay).."    "..detail
			go.Caption.Text="Collect rewards"
			W.tint(go,"gold")
		else
			hint.Text="Trips run offline. You can use another pet."
			go.Caption.Text="Returns in   "..C.formatTime(leftTime)
			W.tint(go,"dim")
		end
	end
	refresh=function()
		local data=journal()
		local trip=data.trip
		local chosen=trip and trip.route or route
		local active=ctx.info.pets.equipped
		local pet=pets[selected]
		local id=selected
		for i,tile in tiles do
			local b=tile.button
			local on=id==i
			local away=trip and trip.id==i
			W.paint(b,on and "selected" or "panel")
			tile.value.Text=if away then "On trip" elseif active==i then "Active" elseif owned(i) then "Lv "..C.growth(data.levels[i]) else "Shop"
			tile.state.Visible=away or active==i
			tile.state.BackgroundColor3=H(away and W.gold or W.mint)
		end
		local petXP=data.levels[id]
		local lv,stage=C.growth(petXP)
		local form=mem.form or stage
		local preview=stage~=form or not owned(id)
		local key=id*10+form
		if key~=lastKey then
			if model then model:Destroy() end
			lastKey=key
			pose,model=portrait(hero,cam,id,form)
			pose(0,false)
		end
		left.UIGradient.Color=tiles[id].gradient
		name.Text=pet.name
		status.Text=if preview then "Preview" elseif trip and trip.id==id then "On trip" elseif active==id then "Following" else "Resting"
		level.Text=(owned(id) and "Lv "..lv or "Locked").."    "..C.stages[stage]
		local nextXP=C.levels[lv+1]
		xp.Text=if nextXP then petXP.." / "..nextXP.." XP" else "MAX    "..petXP.." XP"
		bar(if nextXP then (petXP-C.levels[lv])/(nextXP-C.levels[lv]) else 1)
		for i,b in stages do W.tint(b,form==i and "purple" or "dim") end
		ability.Text=C.ability(id,form)
		tip.Text="+"..(pet.bonus+form-1).."% PC XP    "..(if preview then "Preview level "..({1,3,6})[form] else "Throws +4   Perfect +6   Chips +3")
		for i,line in lines do
			local selectedRoute=i==chosen
			local b=line.button
			W.paint(b,selectedRoute and "selected" or "inset")
			local price=if selectedRoute and trip then trip.pay else data.prices[i]
			local earned=C.tripXP(petXP,i)
			line.cost.Text=(if earned>0 then "+"..earned.." XP" else "MAX").."    $"..P.compact(price)
		end
		if trip then
			clock(workspace:GetServerTimeNow())
		elseif owned(id) then
			hint.Text=if active==id then "Your pet’s power pauses during a trip." elseif nextXP then "Your pet earns coins and XP offline." else "Max level pets still earn coins offline."
			go.Caption.Text="Send to "..C.routes[route].name
			W.tint(go,"green")
		else
			hint.Text="Unlock this pet to go on trips."
			go.Caption.Text="View for $"..P.compact(pet.price)
			W.tint(go,"gold")
		end
	end
	return {update=refresh,clock=clock,animate=function(t) if pose then pose(t,false) end end}
end
