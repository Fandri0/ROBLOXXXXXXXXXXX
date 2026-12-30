local motionSettings=require(script.Parent.MotionSettings)
local W=require(script.Parent.ClubWidgets)
local display=require(script.Parent.DisplayNames)
local foley=require(script.Parent.GardenSFX)
local art=require(script.Parent.Sculpture)
local dock=require(script.Parent.GardenDock)
local viewer=require(script.Parent.ArtifactViewer)
local sizes=require(script.Parent.ArtifactScale)
local palette=require(script.Parent.RevealPalette)
local zoneArt=require(script.Parent.ZoneArt)
local compact=require(script.Parent.Protocol).compact
local C,U=Color3.fromHex,UDim2.fromOffset

local function shopTile(shop,name,x,y,id,heading,detail,fill)
	local tile=W.box(shop,name,x,y,197,102,fill,16,true)
	W.edge(tile,"BCCDE2",1,.53)
	W.icon(tile,id,73,3,51,51)
	W.label(tile,"Caption",5,54,187,24,heading,W.ink,20)
	W.label(tile,"Detail",8,78,181,20,detail,W.soft,14,nil,true)
	return tile
end

local function lock(block)
	local handle=W.box(block,"Shackle",39,28,16,19,nil,8)
	W.edge(handle,"99B0CF",4)
	local base=W.box(block,"Lock",32,36,30,23,"99B0CF",6)
	W.box(base,"Keyhole",12,7,6,9,W.white,3)
end

return function(sheet,aim,send,notice,close)
	local blur=W.new("BlurEffect",workspace.CurrentCamera,{Name="MenuFocus",Size=0})
	local body=W.box(sheet,"Catalog",11,54,404,268)
	local scroll=W.scroll(body,"Pages",0,61,404,207,0)
	local shop=W.box(sheet,"Store",11,54,404,268)
	local emblem=W.box(sheet,"Emblem",13,7,40,40)
	local title=W.label(sheet,"WindowName",59,4,210,44,"",W.ink,25,"left")
	local totals=W.label(sheet,"Totals",133,6,139,41,"",W.soft,14,"left",true)
	local balance=W.wallet(shop,"Balance",269,-44,86,34,19)
	local gear=shopTile(shop,"PC",0,0,8,"Upgrade PC","Faster training","DBEEFF")
	local card=shopTile(shop,"Card",207,0,5,"GPU Shop","Better luck","FFF2CF")
	local pets=shopTile(shop,"Pets",0,112,11,"Pets","Boost PC XP","F0E7FF")
	local buy=shopTile(shop,"Expand",207,112,3,"Garden Slots","","E1F7EE")
	local more=W.button(shop,"Robux",0,224,404,44,"Robux · Passes, Boosts & Cash","gold",nil,20)
	W.icon(more,12,16,5,34,34)
	W.label(more,"Arrow",353,0,42,42,"›","613D1D",30)
	local last
	local viewEntry=viewer(sheet,body)
	buy.Activated:Connect(function() if last and last.price then send("Buy",last.revision) end end)

	local colors={"A7C3EF","FFCA4C","4FDEEF","59DEA1","FF87CE","FFA268"}
	local labels={"Basic","Gold","Diamond","Emerald","Rainbow","Giant"}
	local widths={53,48,75,72,78,53}
	local offset=0
	for i,label in labels do
		local key=W.box(body,"Key"..i,offset,38,widths[i],20,colors[i],8)
		key.BackgroundTransparency=.39
		W.label(key,"Label",0,0,widths[i],20,label,W.ink,13)
		offset+=widths[i]+5
	end
	-- Keep only the visible 3D thumbnails, even for a complete collection.
	local previews,tabs={},{}
	local activeGroup=1
	local inMap=false
	local map=W.button(sheet,"ZoneMap",279,9,87,36,"Zones ›","blue",nil,16)
	local musicButton=W.button(sheet,"Music",125,9,66,36,"Music On","green",nil,14)
	local motionButton=W.button(sheet,"Motion",197,9,80,36,motionSettings.caption(),"purple",nil,14)
	local sfxButton=W.button(sheet,"SFX",125,9,62,36,foley.enabled() and "SFX On" or "SFX Off","blue",nil,14)
	sfxButton.Visible=false
	sfxButton.Activated:Connect(function()
		sfxButton.Caption.Text=if foley.toggle() then "SFX On" else "SFX Off"
	end)
	motionButton.Caption.Size=UDim2.new(1,-8,1,0)
	motionButton.Activated:Connect(function()
		motionSettings.toggle()
		motionButton.Caption.Text=motionSettings.caption()
	end)
	local focusZone
	local subtitle=W.label(body,"Goal",0,37,404,21,"",W.soft,13,nil,true)
	local function setMode(mode)
		inMap=mode
		map.Caption.Text=mode and "‹ Index" or "Zones ›"
		title.Size=U(212,44)
		subtitle.Position=U(0,mode and 0 or 37)
		W.place(scroll,0,mode and 24 or 61,404,mode and 244 or 207)
	end
	local function scrollTo(y)
		local limit=math.max(0,scroll.CanvasSize.Y.Offset-scroll.Size.Y.Offset)
		scroll.CanvasPosition=Vector2.new(0,scroll.AbsoluteSize.X/scroll.Size.X.Offset*math.clamp(y,0,limit))
	end
	local function special(p)
		local r=p.research
		local stars=activeGroup==7
		local models,found={},0
		for _,m in p.rewards do
			if (m.group=="Starfall")==stars then
				table.insert(models,m)
				if p.index[tostring(m.id)] then found+=1 end
			end
		end
		title.Text=(stars and "Starfall" or "Research sets").."   "..found.." / "..#models
		subtitle.Text=if stars then r.stars.." stars    Best zone "..r.farthest.."    +1 per throw"
			else r.species.." unique finds    PERFECT throws after unlock"
		scroll.CanvasSize=U(0,68*#models)
		local first
		for i,m in models do
			local mask=p.index[tostring(m.id)]
			local owned=mask~=nil
			if not owned and not first then first=i end
			local color=if owned then W.mint elseif stars then W.gold else "245F95"
			local tile=W.box(scroll,"Reward"..m.id,3,(i-1)*68+3,394,62,W.white,14,owned)
			if owned then tile.Activated:Connect(function() viewEntry(m,mask,p) end) end
			W.edge(tile,first==i and W.ink or "D8E4F3",first==i and 2 or 1)
			W.box(tile,"Tile",5,4,58,54,stars and "F0E7FF" or "DBEEFF",11)
			previews[tile]=function()
				local model=art({id=m.id,hue=m.hue,skin=1},CFrame.new())
				dock.preview(tile,model,6,4,56,54,Vector3.new(.23,.12,1),2.3)
			end
			W.label(tile,"Name",73,3,190,23,display(m.name),W.ink,19,"left")
			local tag=if owned then "Collected" elseif stars then "Zone "..m.zone else m.group
			W.label(tile,"Set",268,4,114,20,tag,color,14,"right")
			local value,target,unit
			local extra=""
			if stars then
				value,target,unit=r.stars,m.required,"stars"
				extra=if r.farthest>=m.zone then "Zone "..m.zone.." reached" else "Reach zone "..m.zone
			elseif r[m.group]==nil then
				value,target,unit=r.species,m.species,"unique finds"
				extra="Then "..m.required.." PERFECT"
			else
				value,target,unit=r[m.group] or 0,m.required,"PERFECT"
				extra=math.max(0,target-value).." to go"
			end
			local status=if owned then "Base   $"..compact(m.income).."/s" else math.min(value,target).." / "..target.." "..unit.."    "..extra
			W.label(tile,"Progress",73,25,309,19,status,W.soft,13,"left",true)
			local bar=W.bar(tile,"Rail",73,48,309,6,if owned then "62DCAF" elseif stars then "FFCB53" else "74C2FF")
			bar(if owned then 1 else value/target)
		end
		scrollTo(68*((first or 1)-1))
	end
	local function updateViews()
		local topY=scroll.CanvasPosition.Y/math.max(.01,scroll.AbsoluteSize.X/scroll.Size.X.Offset)
		for block,preview in previews do
			local y=block.Position.Y.Offset-topY
			local view=block:FindFirstChildOfClass("ViewportFrame")
			if y>-block.Size.Y.Offset and y<scroll.Size.Y.Offset then
				if not view then preview() end
			elseif view then view:Destroy() end
		end
	end
	scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(updateViews)
	scroll:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateViews)
	local pages
	local function showMap(p)
		title.Text="Flight map   "..p.distance.." m"
		subtitle.Text=if p.hasThrown then "Tap a zone for its AIs    •    Aim here sets a distance limit" else "Throw once to aim at a zone    •    Tap to see its AIs"
		local step=94
		local counts={}
		for i=1,#p.course do counts[i]={total=0,known=0} end
		for _,m in p.catalog do
			local c=counts[m.zone] c.total+=1
			if p.index[tostring(m.id)] then c.known+=1 end
		end
		local here=1
		for i,z in p.course do
			local value=counts[i]
			local theme=zoneArt.themes[i]
			local canReach=p.distance>=z.min
			local current=canReach and p.distance<=z.max
			local tile=W.box(scroll,"Zone"..i,3,(i-1)*step+3,394,87,current and "E1F7EE" or W.white,14,true)
			W.edge(tile,current and W.ink or "D8E4F3",current and 2 or 1)
			local bg=W.box(tile,"Art",7,12,62,62,theme.accent,13)
			bg.BackgroundTransparency=.67
			previews[tile]=function()
				dock.preview(tile,zoneArt.make(i),7,12,62,62,Vector3.new(.23,.18,1),2.18)
			end
			local tag=W.box(tile,"Number",77,7,32,21,theme.accent,8)
			W.label(tag,"Label",0,0,32,21,string.format("%02d",i),W.ink,14)
			W.label(tile,"Name",115,5,178,24,display(z.name),W.ink,18,"left")
			local distance=(i==1 and "0" or z.min).."–"..z.max.." m"
			W.label(tile,"Band",78,29,216,18,distance.."    Base ×"..compact(z.luck),W.soft,13,"left",true)
			local normal=z.luck*p.luck
			local range="Normal   ×"..compact(normal*.5).." – ×"..compact(normal*1.5)
			W.label(tile,"NormalLuck",78,47,216,18,range,W.ink,14,"left")
			local message
			if current then
				here=i message="PERFECT lands here"
			elseif canReach then message=if i==1 then "Any power when targeted" else "Aim here, then time your throw"
			else message=compact(math.max(0,z.xp-p.xp)).." XP to reach" end
			W.label(tile,"Status",78,65,216,18,message,canReach and W.mint or W.soft,13,"left")
			local selectable=p.hasThrown and canReach
			local mark=W.box(tile,"Found",299,selectable and 6 or 17,87,selectable and 33 or 52,"EFF4FA",11)
			W.label(mark,"Count",3,1,81,25,value.known.." / "..value.total.."  ›",W.ink,16)
			if selectable then
				W.button(tile,"Aim",299,44,87,36,"Aim here","green",function() aim(i) end,15)
			else
				W.label(mark,"Label",2,23,83,18,"AI finds",W.soft,13)
			end
			local bar=W.bar(mark,"Rail",10,selectable and 25 or 42,67,4,"5BCAAD")
			bar(value.known/value.total)
			tile.Activated:Connect(function()
				focusZone=i activeGroup=math.ceil(i/4)
				setMode(false) pages(p,i)
			end)
		end
		scroll.CanvasSize=U(0,step*#p.course)
		scrollTo(step*((focusZone or here)-2))
	end
	pages=function(p,focus)
		viewEntry()
		table.clear(previews)
		scroll:ClearAllChildren()
		scroll.CanvasPosition=Vector2.zero
		local grid=not inMap and activeGroup<=5
		for i,tab in tabs do
			tab.Visible=not inMap
			tab.BackgroundTransparency=i==activeGroup and 0 or 1
			tab.Caption.TextColor3=C(i==activeGroup and W.ink or W.soft)
		end
		for i=1,6 do body["Key"..i].Visible=grid end
		totals.Visible=grid
		subtitle.Visible=not grid
		title.Size=U(grid and 70 or 212,44)
		if inMap then showMap(p) updateViews() return end
		if activeGroup>5 then special(p) updateViews() return end

		local models={}
		local count,styles=0,0
		for _,m in p.catalog do
			local mask=p.index[tostring(m.id)] or 0
			if mask~=0 then count+=1 end
			for k=1,5 do if bit32.btest(mask,2^(k-1)) then styles+=1 end end
			if math.ceil(m.zone/4)==activeGroup then table.insert(models,m) end
		end
		for _,reward in p.rewards do if p.index[tostring(reward.id)] then count+=1 end end
		title.Text="Index"
		totals.Text="AIs  "..count.." / "..(#p.catalog+#p.rewards).."\nZone skins  "..styles.." / "..(#p.catalog*5)
		scroll.CanvasSize=U(0,math.ceil(#models/4)*102+1)
		for i,m in models do
			local mask=p.index[tostring(m.id)] or 0
			local owned=mask~=0
			local y=3+102*math.floor((i-1)/4)
			local block=W.box(scroll,"Entry"..i,3+100*((i-1)%4),y,94,97,W.white,12,owned)
			W.edge(block,m.zone==focus and W.ink or "D8E4F3",m.zone==focus and 2 or 1)
			if m.zone==focus and (not models[i-1] or models[i-1].zone~=focus) then scrollTo(y-3) end
			local label=W.label(block,"Zone",4,2,86,17,"Zone "..m.zone,W.soft,13)
			local finish
			for k=1,6 do
				local known=bit32.btest(mask,2^(k-1))
				local mark=W.box(block,"Mark"..k,6+(k-1)*13,82,k==6 and 17 or 10,10,known and colors[k] or "DFE8F4",4)
				if k==6 then
					W.label(mark,"Giant",0,-1,17,12,"XL",known and W.ink or W.soft,10)
				elseif known then
					finish=k
				end
			end
			if finish then
				local quality=palette.make({row={},rarity=palette.name(sizes.tier(m.id))})
				block.BackgroundColor3=quality.tint:Lerp(C(W.white),.83)
				label.Text="Z"..m.zone.."   "..quality.rarity
				label.TextColor3=quality.ink
				previews[block]=function()
					local row={id=m.id,hue=m.hue,skin=finish}
					dock.preview(block,art(row,CFrame.new()),4,19,86,43,Vector3.new(.2,.13,1),2.25)
				end
				block.Activated:Connect(function() viewEntry(m,mask,p) end)
			else
				lock(block)
			end
			W.label(block,"Title",3,61,88,20,owned and display(m.name) or "Locked",owned and W.ink or W.soft,14)
		end
		updateViews()
	end
	map.Activated:Connect(function()
		if not last or not map.Visible then return end
		setMode(not inMap)
		pages(last)
	end)
	for i,caption in {"1–4","5–8","9–12","13–16","17–20","Sets","Stars"} do
		local tab=W.box(body,"Group"..i,1+(i-1)*58,0,54,34,"D9E9FD",12,true)
		W.label(tab,"Caption",2,0,50,34,caption,W.soft,15)
		tabs[i]=tab
		tab.Activated:Connect(function()
			if i==activeGroup or not body.Visible or not last then return end
			activeGroup=i
			pages(last)
		end)
	end
	local function layoutShop()
		local music=musicButton:GetAttribute("Available")==true
		musicButton.Visible=music
		emblem.Visible=not music
		title.Position=U(music and 4 or 59,4)
		W.place(musicButton,67,9,66,36)
		W.place(sfxButton,music and 138 or 125,9,62,36)
		W.place(motionButton,music and 205 or 193,9,music and 72 or 84,36)
		W.place(balance,269,-44,86,34)
	end
	local robux
	robux=require(script.Parent.RobuxShop)(sheet,send,notice,function()
		robux.hide()
		shop.Visible=true title.Visible=true
		sfxButton.Visible=true motionButton.Visible=true
		layoutShop()
	end,close)
	more.Activated:Connect(function()
		if not sheet.Visible or not shop.Visible then return end
		shop.Visible=false title.Visible=false emblem.Visible=false
		motionButton.Visible=false musicButton.Visible=false sfxButton.Visible=false
		robux.open()
	end)
	local function updateShop(p)
		last=p
		robux.refresh(p)
		balance.Text="$"..compact(p.coins)
		buy.Detail.Text=p.price and "+1 Slot    $"..compact(p.price) or "All slots unlocked"
		buy.Caption.Text="Garden   "..p.used.." / "..p.slots
		gear.Detail.Text=p.nextPc and "Faster training    $"..compact(p.nextPc.price) or "Max PC level"
	end
	musicButton:GetAttributeChangedSignal("Available"):Connect(function()
		if motionButton.Visible then layoutShop() end
	end)
	local function show(i,p,group)
		viewEntry()
		robux.hide()
		if group then activeGroup=group end
		last=p
		body.Visible=i==5 shop.Visible=i==6
		map.Visible=i==5 motionButton.Visible=i==6 musicButton.Visible=false
		sfxButton.Visible=i==6
		motionButton.Caption.Text=motionSettings.caption()
		setMode(false)
		focusZone=nil
		blur.Size=10
		emblem.Visible=true title.Position=U(59,4)
		emblem:ClearAllChildren()
		W.icon(emblem,({8,5,3,4,1,2})[i],0,0,40,40)
		title.Visible=i>=5 totals.Visible=false
		if i==5 then pages(p)
		elseif i==6 then
			title.Text="Shop"
			title.Size=U(61,44)
			layoutShop()
			updateShop(p)
		end
	end
	return show,gear,card,blur,pets,updateShop,robux.donation
end
