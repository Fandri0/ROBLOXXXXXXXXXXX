local motionSettings=require(game:GetService("ReplicatedStorage"):WaitForChild("MotionSettings"))
local display=require(game:GetService("ReplicatedStorage"):WaitForChild("DisplayNames"))
-- Device-safe HUD and local 3D equipment viewer. Values come from Net.Reply.
local Shared = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local Input = game:GetService("UserInputService")
local Tween = game:GetService("TweenService")
local player = Players.LocalPlayer
local gui = player:WaitForChild("PlayerGui"):WaitForChild("HUD")
local net = Shared:WaitForChild("Net")
local protocol = require(Shared:WaitForChild("Protocol"))
local Money = require(Shared:WaitForChild("Money"))
local C,U,P = Color3.fromHex,UDim2.fromOffset,UDim2.new
local ink,white = "081334","FFFFFF"
local W=require(Shared:WaitForChild("ClubWidgets"))
local function new(class,parent,props)
	local object=Instance.new(class)
	for key,value in props do object[key]=value end
	object.Parent=parent
	return object
end
local function box(parent,name,x,y,w,h,color,r,button)
	local o=new(button and "TextButton" or "Frame",parent,{
		Name=name,Position=U(x,y),Size=U(w,h),BorderSizePixel=0,
		BackgroundColor3=C(color or white),BackgroundTransparency=color and 0 or 1})
	if button then o.Text="" end
	if r then new("UICorner",o,{CornerRadius=UDim.new(0,r)}) end
	return o
end
local function stroke(o,color,thickness)
	new("UIStroke",o,{Color=C(color),Thickness=thickness,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
end
local heavy=Font.fromEnum(Enum.Font.GothamBlack)
local function txt(parent,name,x,y,w,h,value,size,color,left)
	return new("TextLabel",parent,{Name=name,Position=U(x,y),Size=U(w,h),BackgroundTransparency=1,
		FontFace=heavy,TextSize=size,TextColor3=C(color or white),Text=value,
		TextXAlignment=left and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center})
end
local style=require(Shared.HUDStyle)
local function enamel(o,color,base)
	style.enamel(o,color,base,3)
end
local function anchored(o,ax,ay)
	o.AnchorPoint=Vector2.new(ax,ay)
	o.Position=P(ax,o.Position.X.Offset,ay,o.Position.Y.Offset)
	return new("UIScale",o,{})
end
local function outlined(t,w)
	style.outline(t,w)
	return t
end
local function button(p,name,x,y,w,h,text,top,bottom)
	local b=box(p,name,x,y,w,h,white,4,true)
	enamel(b,top,bottom)
	style.lip(b,"Edge")
	outlined(txt(b,"Caption",0,0,w,h,text,19))
	return b
end
local info,current,starfall,club
local requestId=0
local function send(action,param)
	requestId+=1
	net.Request:FireServer(requestId,action,param)
end
local runner=require(Shared.ByteRun)(gui,send)
local feedback=require(Shared.GardenFeedback)
-- The next tap in a double click must not train, place, or throw on the next screen.
local guard=box(gui,"DismissGuard",0,0,1,1,nil,nil,true)
guard.Visible=false guard.Size=P(1,0,1,0) guard.ZIndex=20 guard.Selectable=false
local ui=box(gui,"Actions",0,0,1,1)
ui.Size=P(1,0,1,0)
-- Hide movement/jump only while our full-screen panels have the focus.
-- Restore the player's previous choice after closing, including on respawn.
local GuiService=game:GetService("GuiService")
local restoreTouch
local function releaseTouch()
	if restoreTouch~=nil then GuiService.TouchControlsEnabled=restoreTouch restoreTouch=nil end
end
local function touchMode()
	if ui.Visible or Input.PreferredInput~=Enum.PreferredInput.Touch then releaseTouch() return end
	if restoreTouch==nil then restoreTouch=GuiService.TouchControlsEnabled end
	if GuiService.TouchControlsEnabled then GuiService.TouchControlsEnabled=false end
end
ui:GetPropertyChangedSignal("Visible"):Connect(function() task.defer(touchMode) end)
Input:GetPropertyChangedSignal("PreferredInput"):Connect(touchMode)
gui.Destroying:Connect(releaseTouch)
local previewDrop
local testControls=require(Shared.StudioControls)(ui,send,function(index,selectDrop)
	if previewDrop then previewDrop(index,selectDrop) end
end,function() return info end)
local buttons,left,right,wallet=require(Shared.SeedTheme)(ui)
local sw=wallet.UIScale
local sl=anchored(left,0,.5)
local sr=anchored(right,1,.5)
local main=buttons[5]
local bar=box(ui,"Timing",0,0,59,302,white,6)
local sb=anchored(bar,.5,.5)
stroke(bar,"080913",4)
new("UIGradient",bar,{Rotation=90,Color=ColorSequence.new({
	ColorSequenceKeypoint.new(0,C("72FF24")),ColorSequenceKeypoint.new(.25,C("BAFF2A")),
	ColorSequenceKeypoint.new(.51,C("FFF333")),ColorSequenceKeypoint.new(.76,C("FFA62B")),
	ColorSequenceKeypoint.new(1,C("F32421"))})})
for i=1,4 do box(bar,"Tick",0,i*60.4,59,2,ink).BackgroundTransparency=.54 end
box(bar,"Shine",8,18,11,267,white,8).BackgroundTransparency=.59
local needle=box(bar,"Needle",-14,0,87,18,white,4) stroke(needle,"080910",3)
local percent=outlined(txt(needle,"Value",96,-11,89,40,"",22,white,true),3)
local aim=require(Shared.AimHUD)(ui,bar,box,txt,outlined,anchored,button,new)
local tap=box(ui,"Tap",0,0,1,1,nil,nil,true) tap.Size=P(1,0,1,0) tap.ZIndex=0
tap.Visible=false bar.Visible=false
local prompt=outlined(txt(ui,"TapHint",0,-38,450,48,"TAP TO THROW!",23,white),3)
local sy=anchored(prompt,.5,1)
prompt.Visible=false
local hint=outlined(txt(ui,"Hint",0,4,464,36,"",21,white),2.8)
local sh=anchored(hint,.5,0)
hint.TextScaled=true new("UITextSizeConstraint",hint,{MaxTextSize=21})
local toast=outlined(txt(gui,"Notice",0,42,580,45,"",23,"FFEA57"),3)
local st=anchored(toast,.5,0)
toast.ZIndex=10 toast.TextScaled=true
new("UITextSizeConstraint",toast,{MaxTextSize=23})
local function unlockText(wins)
	local titles={}
	for i=1,math.min(2,#wins) do titles[i]=display(wins[i].title) end
	return "Unlocked   "..table.concat(titles,"  +  ")..(#wins>2 and "   +"..(#wins-2).." more" or "")
end
-- A single next action for new players, below the play field and above the dock.
local nextStep=W.button(ui,"NextStep",0,0,352,42,"","green",nil,18)
W.edge(nextStep,W.white,2.5)
nextStep.Visible=false
local stepScale=anchored(nextStep,.5,1)
local nextText=nextStep.Caption
local goalAction
local function nextGoal(p)
	if p.count==0 then return "Launch","Throw a GPU to find your first AI   ›" end
	if p.used==0 then return "Place","Place an AI to earn coins   ›" end
	if p.distance>=60 and p.research.farthest<2 then
		return "Launch",if p.distance<140 then "Zone 2 ready    Aim for PERFECT   ›" else "PERFECT reaches "..p.distance.."m   ›"
	end
	if p.pcId==1 and p.nextPc and Money.compare(p.coins,p.nextPc.price)>=0 then
		return "Upgrade","Upgrade PC    $"..protocol.compact(p.nextPc.price).."   ›"
	end
	if p.distance<60 then
		return "Train","Train at PC    "..protocol.compact(math.max(0,p.nextXP-p.xp)).." XP to 60m   ›"
	end
	return nil,""
end
local shade=W.backdrop(gui,"MenuBackdrop")
local sheet=W.window(gui,"Inspect",426,334)
sheet.Visible=false
sheet.Active=true
local ss=new("UIScale",sheet,{})
W.scaleText(sheet,ss)
-- Put feedback on a solid strip so it never mixes with the header text.
local status=W.box(sheet,"Status",7,4,363,46,W.ink,18)
status.ZIndex=10 status.Visible=false
local message=W.label(status,"Message",9,2,345,42,"",W.white,17)
local serial=0
local function notice(s)
	serial+=1
	local key=serial
	if sheet.Visible then
		status.Visible=true
		message.Text=display(s)
	else
		toast.Text=display(s)
	end
	task.delay(2.3,function()
		if key==serial then toast.Text="" status.Visible=false end
	end)
end
local title=W.label(sheet,"Title",59,4,154,44,"",W.ink,25,"left")
local exit=W.close(sheet,375,7)
local collection=W.box(sheet,"Inventory",11,54,404,268)
local list=W.scroll(collection,"Collection",0,0,404,159,0)
local stats=W.card(collection,"Summary",0,164,404,52)
local specs=W.label(stats,"Specs",11,1,242,25,"",W.mint,17,"left")
local subtitle=W.label(stats,"Info",11,25,242,23,"",W.soft,13,"left",true)
local autoSell=W.button(stats,"AutoSell",261,6,134,40,"Auto-sell: Off","purple",nil,15)
local buy=W.button(collection,"Buy",0,223,254,45,"","green",nil,19)
local best=W.button(collection,"Best",263,223,141,45,"Best","blue",nil,18)
local gpuArt=require(Shared:WaitForChild("GPUArt"))
local gpuShop,petShop,refreshShop,pcPanel
local Dock=require(Shared.GardenDock)
local dock,layout
local confirmAuto=false
local bondCatalog=require(Shared.BondCatalog)
local panel,confirmBest
local function bestLabel()
	best.Caption.Text=confirmBest and "Confirm?" or "Best"
	W.tint(best,confirmBest and "gold" or "blue")
end
local function hintFor(p)
	local total=#p.bonds.active
	if total==0 then return "" end
	local first
	for _,item in p.bonds.active do
		if item.left~=nil and (not first or item.left<first.left) then first=item end
	end
	local prefix="Pairs  "..total.."/3    "
	if p.perks.gravity then return prefix.."Gravity    +25% XP" end
	if not first then return prefix..bondCatalog.list[p.bonds.active[1].key][4].." active" end
	local title=bondCatalog.list[first.key][4]
	if first.pay then title=(first.key==1 and "Pulse + G-Plex" or title).."   +$"..protocol.compact(first.pay)
	elseif first.key==4 then return prefix.."Gravity in "..math.max(0,first.left-12).."s" end
	return prefix..title..(first.left>0 and " in "..first.left.."s" or " ready!")
end
autoSell.Activated:Connect(function()
	if not info.autoSell and not confirmAuto then
		confirmAuto=true autoSell.Caption.Text="Confirm ON?"
		W.tint(autoSell,"gold")
		subtitle.Text="Sell future duplicates only?"
		return
	end
	confirmAuto=false send("AutoSell",info.revision)
end)
local function gardenOf(p)
	local scene=workspace:FindFirstChild("NeuroGarden")
	return scene and scene:FindFirstChild(protocol.plotName(p.plotId))
end
local function refresh()
	if not info then return end
	local p=info
	if club then club.refresh(p) end
	if testControls then testControls(p.studio) end
	if starfall then starfall.update(p) end
	local fmt=protocol.compact
	goalAction,nextText.Text=nextGoal(p)
	if dock then dock.refresh(p) layout() end
	wallet.Coins.Text="$"..fmt(p.coins)
	wallet.Reach.Text=p.distance.."m"
	hint.Text=hintFor(p)
	if confirmBest~=p.revision then confirmBest=nil end
	bestLabel()
	if current==4 then
		title.Text=panel.pane.Visible and "Abilities" or "My AIs   "..p.used.." / "..p.slots
		panel.refresh(p)
		specs.Text="Balance  $"..fmt(p.coins).."     +$"..fmt(p.rate).."/s"
		autoSell.Caption.Text=confirmAuto and "Confirm ON?" or p.autoSell and "Auto-sell: ON" or "Auto-sell: Off"
		W.tint(autoSell,confirmAuto and "gold" or p.autoSell and "green" or "purple")
		subtitle.Text=confirmAuto and "Sell future duplicates only?" or "Stored: "..p.stored.."     First finds protected"
		buy.Caption.Text=p.price and "+1 Slot     $"..fmt(p.price) or "Max"
		W.tint(buy,p.price and "green" or "dim")
		buy.Interactable=p.price~=nil
	elseif current==1 then
		title.Text=display(p.pc)
		pcPanel.refresh(p,gardenOf(p))
	elseif current==6 then
		refreshShop(p)
	elseif current==7 then
		petShop.refresh(p)
	elseif current==2 then
		gpuShop.refresh(p)
	end
end
local window,gearTab,cardTab,blur,petTab,donation
local function close()
	confirmBest=nil
	if panel then panel.set(false) panel.tab.Visible=false end
	blur.Size=0
	gpuShop.hide()
	if petShop then petShop.hide() end
	if club then club.hide() end
	sheet.Visible=false ui.Visible=true current=nil
	pcPanel.hide()
	shade.Enabled=false status.Visible=false
end
pcPanel=require(Shared:WaitForChild("PCPanel"))(sheet,send,close,notice)
window,gearTab,cardTab,blur,petTab,refreshShop,donation=require(Shared.FieldGuide)(sheet,function(i)
	if not info or not info.hasThrown or not info.course[i] or info.distance<info.course[i].min then return end
	aim.target=i
	close()
	send("Launch")
end,send,notice,close)

local flying,near=false,false
local art=require(Shared.Sculpture)
local dimensions=require(Shared.ArtifactScale)
local camera=workspace.CurrentCamera
local F,V,A=CFrame.new,Vector3.new,CFrame.Angles
local placing,preview,rotation,waiting,selected,waitingPair,partner,spots,freeSpots,waitingAuto
local plane=box(gui,"Place",0,0,1,1,nil,nil,true) plane.Size=P(1,0,1,0)
plane.Visible=false
local tools=box(plane,"Tools",0,-119,440,111)
local ts=anchored(tools,.5,1)
local placeHeader=W.box(plane,"Heading",0,6,440,61,W.paper,17)
W.edge(placeHeader,W.white,3)
local headerScale=anchored(placeHeader,.5,0)
local guide=W.label(placeHeader,"Guide",10,2,420,32,"",W.ink,24)
local rot=W.box(placeHeader,"Rotate",0,33,440,27,nil,nil,true)
W.label(rot,"Help",8,0,424,24,"",W.soft,15,nil,true)
local auto=W.button(tools,"Auto",7,66,205,45,"Auto","gold",nil,19)
local storeBtn=W.button(tools,"Store",228,66,205,45,"Store","blue",nil,19)
local match=W.button(tools,"Match",145,66,150,45,"Pair","green",nil,16)
for _,control in {auto,storeBtn,match} do W.edge(control,W.white,2) end
local function stopPlace()
	feedback.select(nil)
	waitingAuto=nil
	placing=nil waiting=nil selected=nil partner=nil waitingPair=nil freeSpots=nil
	dock.select(nil)
	if preview then preview:Destroy() preview=nil end
	if spots then spots:Destroy() spots=nil end
	plane.Visible=false ui.Visible=true
	camera.CameraType=Enum.CameraType.Custom
end
local function framePlot()
	if not placing then return end
	local cf=protocol.origin(info.plotId)
	local v=camera.ViewportSize
	local aspect=v.X/math.max(1,v.Y)
	local aim=cf*V(0,0,1.3)
	local zoom=math.max(1,1.11/aspect,395/math.max(v.Y,1))
	camera.CFrame=CFrame.lookAt(aim+(cf*V(0,58,27)-aim)*zoom,aim)
	camera.Focus=F(aim)
end
local function startPlace(row,preferred)
	if not row or flying then return end
	close() stopPlace()
	feedback.select(row.uid)
	placing=row rotation=info.positions[tostring(row.uid)] and info.positions[tostring(row.uid)].rot or 0
	ui.Visible=false plane.Visible=true
	guide.Text="Place your "..display(row.title)
	local used={}
	for _,link in info.bonds.active do used[link.a]=true used[link.b]=true end
	for _,other in info.rows do
		local key=bondCatalog.partner(row.id,other.id)
		if key and (not preferred or key==preferred) and info.positions[tostring(other.uid)] then
			if not partner or used[partner.uid] then partner=other end
		end
	end
	match.Visible=partner~=nil
	if partner then
		local pair=bondCatalog.list[bondCatalog.partner(row.id,partner.id)]
		match.Caption.Text="Pair    "..display(partner.title)
		guide.Text=display(row.title).."    /    "..pair[4]
	end
	local width=partner and 128 or 205
	for _,b in {auto,storeBtn} do
		b.Size=U(width,45) b.Caption.Size=U(width-8,45)
	end
	storeBtn.Position=U(433-width,66)
	dock.select(row.uid)
	rot.Help.Text=Input.PreferredInput==Enum.PreferredInput.Touch and "Tap the grass     Tap here to rotate" or "Click where it goes   R rotate   Q store"
	camera.CameraType=Enum.CameraType.Scriptable
	local cf=protocol.origin(info.plotId)
	if partner then
		local at=info.positions[tostring(partner.uid)]
		local function vacant(x,z)
			if not protocol.valid(x,z) then return false end
			for key,pos in info.positions do
				if key~=tostring(row.uid) and (pos.x-x)^2+(pos.z-z)^2<52 then return false end
			end
			return true
		end
		spots=new("Folder",workspace,{Name="PartnerSpots"})
		local options=bondCatalog.candidates(at,vacant,8)
		freeSpots=options
		for _,pos in options do
			local here=cf*F(pos.x,.16,pos.z)
			for i=1,2 do
				local size=i==1 and 2.82 or 2.1
				new("Part",spots,{Name="PairSite",Anchored=true,CanCollide=false,CanQuery=false,CanTouch=false,CastShadow=false,
					Shape=Enum.PartType.Cylinder,Material=Enum.Material.Neon,Size=V(.07,size,size),
					CFrame=here*F(0,i*.05,0)*A(0,0,math.pi*.5),Color=C(i==1 and "A9FFFC" or "078786")})
			end
			for i=0,1 do
				new("Part",spots,{Name="Plus",Anchored=true,CanCollide=false,CanQuery=false,CanTouch=false,CastShadow=false,
					Material=Enum.Material.Neon,Size=V(.32,.08,1.42),CFrame=here*F(0,.18,0)*A(0,i*math.pi*.5,0),Color=C("F3FFD5")})
			end
		end
		rot.Help.Text=if #options>0 then "Glowing spots link your AIs    Tap here to rotate"
			elseif used[row.uid] then "Already paired    Store an AI to free a spot"
			else "No room near your partner yet"
		match.Visible=#options>0
	end
	framePlot()
	preview=art(row,cf*F(0,dimensions.lift(row.id,row.giant),0))
	preview.Parent=workspace
end
local function choose(row,preferred,automatic)
	if waiting or flying or placing or not row then return end
	close()
	waiting=row waitingPair=preferred waitingAuto=automatic
	send("Home")
	task.delay(5,function() if waiting==row then waiting=nil waitingAuto=nil notice("Open your garden again") end end)
end
local function putAway()
	if not placing then return end
	if info.positions[tostring(placing.uid)] then send("Place",{uid=placing.uid,mode="Store"})
	else stopPlace() notice("Stored") end
end
storeBtn.Activated:Connect(putAway)
match.Activated:Connect(function()
	if placing and partner then
		send("Place",{uid=placing.uid,mode="Match",partner=partner.uid,revision=info.revision})
	end
end)
auto.Activated:Connect(function() if placing then send("Place",{uid=placing.uid,mode="Auto"}) end end)
rot.Activated:Connect(function() rotation=(rotation+1)%4 end)
local function project(x,y)
	local ray=camera:ScreenPointToRay(x,y)
	if ray.Direction.Y>=-.01 then return end
	local pos=ray.Origin+ray.Direction*((4-ray.Origin.Y)/ray.Direction.Y)
	local v=protocol.origin(info.plotId):PointToObjectSpace(pos)
	if freeSpots then
		local best,distance=nil,2.1^2
		for _,pos in freeSpots do
			local ds=(pos.x-v.X)^2+(pos.z-v.Z)^2
			if ds<distance then best=pos distance=ds end
		end
		if best then return V(best.x,0,best.z) end
	end
	if protocol.valid(v.X,v.Z) then return v end
end
plane.Activated:Connect(function(input)
	if not placing then return end
	local point=project(input.Position.X,input.Position.Y)
	if not point then notice("Choose a spot inside your garden") return end
	send("Place",{uid=placing.uid,x=point.X,z=point.Z,rot=rotation})
end)
local function updateThumbnails()
	if not info or current~=4 then return end
	local top=list.CanvasPosition.Y/math.max(.01,list.AbsoluteSize.X/404)
	for _,item in list:GetChildren() do
		local index=item:GetAttribute("Row")
		if not index then continue end
		local offset=item.Position.Y.Offset-top
		local v=item:FindFirstChildOfClass("ViewportFrame")
		if offset>-item.Size.Y.Offset and offset<list.Size.Y.Offset then
			if not v then Dock.preview(item,art(info.rows[index],F()),3,1,48,46,V(-.17,.15,1),2.25) end
		elseif v then v:Destroy() end
	end
end
list:GetPropertyChangedSignal("CanvasPosition"):Connect(updateThumbnails)
list:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateThumbnails)
local function inventory()
	for _,item in list:GetChildren() do item:Destroy() end
	local y=0
	for i=#info.rows,1,-1 do
		local row=info.rows[i]
		local status=info.positions[tostring(row.uid)] and "Placed" or "Stored"
		local buttonRow=W.box(list,"Item"..i,2,y+2,394,48,W.white,13,true)
		W.edge(buttonRow,"D8E4F3",1)
		buttonRow:SetAttribute("Row",i)
		W.box(buttonRow,"Tile",5,3,44,42,"E1F7EE",10).BackgroundColor3=Color3.fromHSV(row.hue/360,.13,1)
		W.label(buttonRow,"Title",56,2,119,25,display(row.title),W.ink,17,"left")
		local variant=(row.giant and "XL   " or "")..({"Basic","Gold","Diamond","Emerald","Rainbow"})[row.skin]
		local partnerName=bondCatalog.hint(row.id)
		W.label(buttonRow,"Skin",56,26,119,20,partnerName and "+ "..partnerName or variant,W.soft,13,"left",true)
		if partnerName then W.label(buttonRow,"Variant",179,27,96,17,variant,W.soft,12) end
		W.label(buttonRow,"Rate",179,0,96,partnerName and 30 or 48,"+$"..protocol.compact(row.rate).."/s",W.mint,16)
		if not row.protected and status=="Stored" then
			local sell=W.button(buttonRow,"Sell",283,5,104,37,"Sell $"..protocol.compact(row.sale),"gold",nil,15)
			local rev=info.revision
			sell.Activated:Connect(function()
				if sell.Caption.Text=="Confirm?" then send("Sell",{uid=row.uid,revision=rev})
				else sell.Caption.Text="Confirm?" W.tint(sell,"rose") end
			end)
		else
			local placed=status=="Placed"
			local chip=W.box(buttonRow,"State",283,5,104,37,placed and "D9ECFF" or "FFF0D0",12)
			W.label(chip,"Status",0,0,104,37,status.."   ›",placed and "194975" or W.gold,15)
		end
		buttonRow.Activated:Connect(function() choose(row) end)
		y+=53
	end
	if y==0 then
		local intro=W.card(list,"Empty",2,2,396,155,"E1F7EE")
		W.icon(intro,5,161,16,74,74)
		W.label(intro,"Intro",10,93,376,25,"Throw your GPU to find your first AI",W.ink,19)
		W.label(intro,"Hint",10,117,376,22,"Place it in your garden to earn coins",W.soft,14,nil,true)
	end
	list.CanvasSize=U(0,y)
	updateThumbnails()
end
panel=require(Shared.BondPanel)(sheet,send,choose)
panel.tab.Activated:Connect(function()
	if current~=4 then return end
	local opening=not panel.pane.Visible
	confirmAuto=false confirmBest=nil
	panel.set(opening)
	collection.Visible=not opening
	refresh()
end)
local function inspect(i,group)
	if not info or i==current then close() return end
	close() current=i
	confirmAuto=false
	window(i,info,group)
	feedback.menu()
	title.Visible=i<5
	panel.tab.Visible=i==4
	collection.Visible=i==4
	if i==2 then
		title.Text="GPU Shop"
		gpuShop.open(info)
	elseif i==4 then
		inventory()
	end
	toast.Text="" sheet.Visible=true shade.Enabled=true ui.Visible=false
	refresh()
end
gpuShop=require(Shared:WaitForChild("GPUShop"))(sheet,send,
	function() inspect(6) end,function() close() send("Launch") end)
local function openPets(preferred)
	if not info or flying or placing or runner.active then return end
	close()
	ui.Visible=false current=7 toast.Text=""
	blur.Size=9
	petShop.open(info,preferred)
	feedback.menu()
end
local function openClub(page,pet)
	if not info or not info.club or flying or placing or runner.active then return end
	close()
	ui.Visible=false current=8 toast.Text=""
	blur.Size=9
	club.open(info,page,pet)
	feedback.menu()
end
petShop=require(Shared.PetShop)(gui,send,close,function(id) openClub(2,id) end)
petTab.Activated:Connect(function() openPets() end)
game:GetService("ProximityPromptService").PromptTriggered:Connect(function(p,who)
	if p.Name=="GpuShop" and who==player and not flying and not placing and not runner.active and not current then
		inspect(2)
	end
end)
wallet.PC.Activated:Connect(function() inspect(1) end)
gearTab.Activated:Connect(function() inspect(1) end)
cardTab.Activated:Connect(function() inspect(2) end)
buttons[1].Activated:Connect(function() inspect(5) end)
buttons[2].Activated:Connect(function() inspect(6) end)
buttons[3].Activated:Connect(function() send("Home") end)
buttons[4].Activated:Connect(function() inspect(4) end)
exit.Activated:Connect(close)
nextStep.Activated:Connect(function()
	if not info or flying or placing or current or runner.active then return end
	if goalAction=="Train" then send("PC")
	elseif goalAction=="Upgrade" then inspect(1)
	elseif goalAction=="Launch" then send("Launch")
	elseif goalAction=="Place" then choose(info.rows[#info.rows]) end
end)
buy.Activated:Connect(function()
	if current==4 and info.price then send("Buy",info.revision) end
end)
best.Activated:Connect(function()
	if current~=4 or panel.pane.Visible then return end
	send("Best",confirmBest)
	confirmBest=nil bestLabel()
end)


dock=Dock.start(ui,choose,function() inspect(4) end)
local reveal=require(Shared.Discovery)
local motion=require(Shared.ThrowMotion)
local back=W.button(ui,"Back",-14,-14,115,39,"Go Back","blue")
W.edge(back,W.white,2)
local bs=anchored(back,1,1)
back.Visible=false
back.Activated:Connect(function() send("Home") end)
local function trigger()
	if not info or flying or placing then return end
	if current then close() return end
	if near and info.throwReady and info.throwReady>workspace:GetServerTimeNow() then return end
	if near then send("Throw",{target=aim.target,still=motionSettings.limited()}) else send("Launch") end
end

tap.Activated:Connect(trigger)
main.Activated:Connect(trigger)
local bindings=new("InputContext",Shared,{Name="GardenControls",Priority=5,Enabled=true})
for i,key in {Enum.KeyCode.One,Enum.KeyCode.Two,Enum.KeyCode.Three,Enum.KeyCode.Four,Enum.KeyCode.Q,Enum.KeyCode.F,Enum.KeyCode.R,Enum.KeyCode.Five,Enum.KeyCode.P,Enum.KeyCode.C,Enum.KeyCode.G,Enum.KeyCode.I,Enum.KeyCode.H} do
	local action=new("InputAction",bindings,{Name="View"..i,Type=Enum.InputActionType.Bool})
	new("InputBinding",action,{KeyCode=key})
	action.Pressed:Connect(function()
		if Input:GetFocusedTextBox() or (Run:IsStudio() and gui.Parent:FindFirstChild("ArtifactGallery")) then return end
		if flying then
			if i==6 and starfall then starfall.tap() end
			return
		end
  if runner.active then
   if i==5 or i==11 then send("Home") elseif i==6 then send("Launch") end
   return
  end
		if placing then
			if i==5 then putAway() elseif i==7 then rotation=(rotation+1)%4 end
			return
		end
		if i==13 then
			if current==8 then close() else openClub(1) end
		elseif i<=4 or i==8 then
			local row=dock.rows[i==8 and 5 or i]
			if row then choose(row) end
		elseif i==5 then close() elseif i==6 then trigger()
		elseif i==11 then close() send("Home") elseif i>=9 then inspect(i-8) end
	end)
end
layout=function()
	local v=gui.AbsoluteSize
	sb.Scale=math.min(1.56,v.Y/736,v.X/670)
	local dockHeight=dock.layout(v)
	stepScale.Scale=math.min(1.15,(v.X-26)/352,v.Y/465)
	nextStep.Position=P(.5,0,1,-math.max(15,dockHeight+10,#dock.rows>0 and 76*dock.strip.UIScale.Scale+35 or 0))
	bar.Position=P(.5,math.min(v.X*.34,math.max(190,276*sb.Scale)),.48,-8)
	percent.Position=U(-102,-11) percent.TextXAlignment=Enum.TextXAlignment.Right
	sy.Scale=sb.Scale
	prompt.Position=P(.5,0,.80,0)
	bs.Scale=math.min(1,math.max(.88,v.Y/550))
	ts.Scale=math.min(1.3,(v.X-16)/440,math.max(.86,v.Y/650))
	headerScale.Scale=math.min(ts.Scale,v.Y/430)
	tools.Position=P(.5,0,1,-10)
	framePlot()
	local touch=Input.PreferredInput==Enum.PreferredInput.Touch
	local narrow=touch and v.X<660
	if narrow then
		dock.strip.Position=P(.5,0,1,-108)
		nextStep.Position=P(.5,0,1,-(109+(#dock.rows>0 and dockHeight+22 or 0)))
		if #dock.rows>0 and v.Y<570 then
			dock.strip.Position=P(.5,0,1,-8)
			dock.strip.UIScale.Scale=math.min(dock.strip.UIScale.Scale,math.max(.36,(v.X-208)/math.max(1,dock.strip.Size.X.Offset)))
			nextStep.Position=P(.5,0,1,-88)
		end
	else
		dock.strip.Position=P(.5,0,1,-9)
	end
	local a=math.clamp(math.min(v.X/1390,v.Y/760),.61,1.46)
	sl.Scale=a sr.Scale=a
	local centerWidth=math.max(352*stepScale.Scale,dock.strip.Size.X.Offset*dock.strip.UIScale.Scale)
	local room=(v.X-centerWidth)/2-30
	local walletTop=touch or room<120
	sw.Scale=if walletTop then math.min(a,(v.X-24)/216) else math.min(a,room/216)
	left.Position=P(0,10,.5,touch and -12 or 0)
	right.Position=P(1,-10,.5,touch and -12 or 0)
	sh.Scale=math.min(a,v.X/476) st.Scale=math.min(1,v.X/590,math.max(.67,v.Y/608))
	back.Position=P(1,-12,1,touch and -102 or -12)
	-- In short landscape viewports the top of the left rail shares a row
	-- with the wallet. Leave the Index shortcut clear of the balance.
	local beside=walletTop and v.X>=580 and v.Y<350
	wallet.Position=if walletTop then U(beside and 22+80*a or 10,6) else P(0,17,1,-12)
	wallet.AnchorPoint=Vector2.new(0,walletTop and 0 or 1)
	local top=if narrow then 128 elseif touch and v.Y<500 then 46 else 61
	hint.Position=P(.5,0,0,top)
	toast.Position=P(.5,0,0,top+math.floor(34*sh.Scale))
	ss.Scale=math.max(.02,math.min(1.65,(v.X-26)/426,(v.Y-20)/334,math.max(1,v.Y/410)))
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
Input:GetPropertyChangedSignal("PreferredInput"):Connect(layout)
layout()
local fx,film
local generation=0
local prop,readyPose,oldFov,oldView,grade,oldFocus
local chase=require(Shared.FlightShot)
local function stopPose()
 if readyPose then readyPose.stop() readyPose=nil end
end
local function reset()
 runner.stop()
	
	generation+=1 flying=false
 stopPose()
 if grade then grade:Destroy() grade=nil end
 if oldFov then camera.FieldOfView=oldFov oldFov=nil end
 if oldView then camera.CFrame=oldView camera.Focus=oldFocus oldView=nil oldFocus=nil end
	if film then film.comet=nil film.cut() end
	if starfall then starfall.reset() end
 if fx then fx.Visible=false end
	if prop then prop:Destroy() prop=nil end
	camera.CameraType=Enum.CameraType.Custom
	local ch=player.Character
	if ch and ch:FindFirstChildOfClass("Humanoid") then camera.CameraSubject=ch:FindFirstChildOfClass("Humanoid") end
	stopPlace() hint.Text="" close()
end
local minZoom,maxZoom=player.CameraMinZoomDistance,player.CameraMaxZoomDistance
local zoomSession=0
local function face(cf)
	if flying or placing or runner.active then return end
	local focus=cf.Position+V(0,1.7,0)
	local garden=cf.Position.Z>25 and not (info and info.seated)
	local height=garden and 16 or 5
	zoomSession+=1
	local session=zoomSession
	local zoom=garden and 39 or 14
	player.CameraMaxZoomDistance=zoom
	player.CameraMinZoomDistance=zoom
	task.delay(.5,function()
		if zoomSession==session then
			player.CameraMaxZoomDistance=maxZoom
			player.CameraMinZoomDistance=minZoom
		end
	end)
	camera.CFrame=CFrame.lookAt(focus+V(0,height,0)-cf.LookVector*(garden and 33 or 15),focus)
	camera.Focus=F(focus)
end
local function track(ch)
	aim.clear()
	reset()
	local root=ch:WaitForChild("HumanoidRootPart",10)
	if not root then return end
	local h=ch:WaitForChild("Humanoid",10)
	if h then h.Died:Connect(function() aim.clear() reset() end) end
	local limit=time()+7
	repeat task.wait() until ch:GetAttribute("AtGarden") or time()>limit
	if ch==player.Character then face(root.CFrame) end
end
player.CharacterAdded:Connect(track)
if player.Character then task.spawn(track,player.Character) end


fx=box(gui,"Discover",0,0,1,1)
fx.Size=P(1,0,1,0) fx.Visible=false
film=require(Shared.Cine)(gui,fx,box,outlined,anchored,txt,button,new)
local skip=film.skip
club=require(Shared:WaitForChild("ClubInterface"))(gui,ui,send,{open=openClub,shop=openPets,close=close,notice=notice})
local function growthText(growth)
	if not growth then return nil end
	local pet=require(Shared.PetCatalog)[growth.id]
	local stage=require(Shared.ClubCatalog).stages[growth.stage]
	return pet.name..(growth.evolved and " evolved    "..stage or "    Level "..growth.level)
end
starfall=require(Shared.StarfallHUD)(gui,ui,fx,send,function()
	if not flying and not placing and not runner.active then inspect(5,7) end
end,box,txt,outlined,anchored,stroke,new)
film.pending=starfall.pending
local fast=false
skip.Activated:Connect(function() if skip.Visible then fast=true skip.Visible=false end end)
local function flight(data)
 if flying then return end
	close()
	flying=true fast=false generation+=1  skip.Visible=true
	local token=generation
	ui.Visible=false fx.Visible=true toast.Text=""
	data.fullGarden=info.used>=info.slots
	data.autoPlaced=data.row.uid~=nil and info.positions[tostring(data.row.uid)]~=nil
	data.aimHint=aim.result(info,data)
	local scale=film.start(data)
	film.comet=data.comet
	starfall.begin(data)
	stopPose()
 local d=data.d
 oldView=camera.CFrame oldFocus=camera.Focus oldFov=camera.FieldOfView
 grade=new('ColorCorrectionEffect',camera,{Name='LaunchGrade'})
 local function active() return generation==token and not fast end
	local distance=protocol.trackLength(d)
	local target=V(0,-20.5,-distance)
 -- A flight can turn static after the wind-up. Request the landing once
 -- whether a system setting changes, the player skips, or it began static.
 local requested,loaded=false,false
 local function streamLanding()
  if requested or not workspace.StreamingEnabled or distance<=600 then return end
  requested=true
  task.spawn(function() loaded=pcall(player.RequestStreamAroundAsync,player,target,3) end)
 end
 if data.quick or motionSettings.limited() then streamLanding() end
 local gpu=gpuArt.build(info.gpus[info.equippedGpu])
	local folder=Instance.new("Folder") folder.Name="LocalFlight" folder.Parent=workspace
	prop=folder gpu.Parent=folder
	camera.CameraType=Enum.CameraType.Scriptable
	local still=motionSettings.limited()
	local sight=not still and require(Shared.ZoneVisibility).prepare(folder)
	local function playing()
		if motionSettings.limited() then still=true end
		return not still and active()
	end
	local release=playing() and motion.pitch(player.Character,gpu,playing,film,data,scale)
 if token~=generation then return end
 starfall.offer()
 local from=release or data.from+V(1.8,2,0)
 if playing() then
  chase(data,gpu,from,target,scale,playing,film,sight,function()
   if requested and not loaded then still=true return false end
   return true
  end)
 end
 if sight then sight.close() end
 if token~=generation then return end
	-- Skip only shortens the presentation. Reuse this roll and its original comet trial.
	if fast then fast=false still=true end
	if still then
		streamLanding()
		if not requested or loaded then require(Shared.ZoneScenery).landed(data,folder,target) end
	end
	local brief=protocol.briefResult(data)
	if still or brief then skip.Visible=false end
	film.impact()
	local decision=reveal(data,folder,target,scale,data.fresh,active,film,gpu,grade,still or brief)
	if token==generation and fast then
		fast=false still=true
		film.impact()
		decision=reveal(data,folder,target,scale,data.fresh,active,film,gpu,grade,true)
	end
	if token~=generation then return end
	guard.Visible=true
	task.delay(.45,function() guard.Visible=false end)
	fx.Visible=false reset()
	refresh() if not data.sale and not still and not motionSettings.limited() then dock.pop() end
	if decision~="Again" then aim.clear() end
	if (decision=="Place" or decision=="Auto") and not data.fullGarden and not data.autoPlaced then
		choose(data.row,nil,decision=="Auto")
	else
		send(decision=="Again" and "EndFlight" or "Home")
		if decision=="Place" then inspect(4) end
	end
	if data.wins and #data.wins>0 then
		notice(unlockText(data.wins))
	elseif data.growth then notice(growthText(data.growth))
	elseif data.petCoins and Money.compare(data.petCoins,Money.zero)>0 then notice("Pet harvest    +$"..protocol.compact(data.petCoins))
	elseif data.sale then notice("Duplicate sold for $"..protocol.compact(data.sale))
	elseif data.autoPlaced then notice("Auto Arrange   •   Garden +$"..protocol.compact(info.rate).."/s")
	elseif info.used>=info.slots then notice("Stored! Tap a placed AI and choose STORE to free a slot") end
end
-- Local preview reuses the real reveal without requesting a roll, changing
-- an inventory or entering the server's launch / travel / comet paths.
if Run:IsStudio() then
	local palette=require(Shared.RevealPalette)
	local samples={1,11,21,30,39,47,55,62,68,73,88,221}
	local function preview(index)
		local exemplar
		for _,entry in info.catalog do if entry.id==samples[index] then exemplar=entry break end end
		if not exemplar then return end
		local data={preview=true,rarity=palette.name(index),skin="Basic",title=exemplar.name,
			row={id=exemplar.id,skin=1,hue=exemplar.hue,giant=false},wins={}}
		close()
		flying=true fast=false generation+=1
		local token=generation
		ui.Visible=false fx.Visible=true skip.Visible=true toast.Text=""
		local scale=film.start(data)
		oldView=camera.CFrame oldFocus=camera.Focus oldFov=camera.FieldOfView
		stopPose()
		grade=new("ColorCorrectionEffect",camera,{Name="LaunchGrade"})
		local folder=new("Folder",workspace,{Name="LocalFlight"})
		prop=folder
		local gpu=gpuArt.build(info.gpus[info.equippedGpu])
		gpu.Parent=folder
		local target=V(0,-20.5,-protocol.trackLength(50))
		camera.CameraType=Enum.CameraType.Scriptable
		camera.CFrame=CFrame.lookAt(target+V(0,7,17),target)
		camera.Focus=F(target)
		film.impact()
		local decision=reveal(data,folder,target,scale,false,function()
			return token==generation and not fast
		end,film,gpu,grade,motionSettings.limited())
		if token~=generation then return end
		reset() refresh()
		return decision
	end
	previewDrop=function(index,selectDrop)
		if flying or placing or current or runner.active or not info or not info.studio or not info.catalog then return end
		while true do
			local ok,answer=pcall(preview,index)
			if not ok then reset() warn(answer) return end
			if answer=="Again" then index=index%#samples+1 selectDrop(index)
			elseif answer~="Place" then return end
		end
	end
end

Run.RenderStepped:Connect(function(dt)
 if current==2 then gpuShop.step(time()) end
 if runner.active then
  near=false stopPose() runner.step(dt)
  return
 end
	if current==1 then pcPanel.step(time()) end
	local ch=player.Character
	local root=ch and ch:FindFirstChild("HumanoidRootPart")
	if not root then stopPose() return end
	if flying then
		local h=ch:FindFirstChildOfClass("Humanoid")
		if h then h:Move(Vector3.zero) end
		return
	end
	local v=root.Position
	local onPad=protocol.onLaunchPad(v)
	if near and not onPad then aim.clear() end
	near=onPad
	local visiting=club and club.showVisit(not near and not placing and not current)
	nextStep.Visible=not visiting and not near and goalAction~=nil and not placing and not current
	left.Visible=not near right.Visible=not near wallet.Visible=not near
	dock.strip.Visible=not near and #dock.rows>0
	back.Visible=near bar.Visible=near tap.Visible=near prompt.Visible=near
	local power=info and info.studio and info.studio.power or protocol.power(workspace:GetServerTimeNow(),info and info.perks.window)
	needle.Position=U(-14,284*(1-power))
	percent.Text=math.floor(100*power).."%"
	hint.Visible=not near
	prompt.Text=aim.update(info,near) or (info and info.studio and info.studio.power~=nil and "FIXED POWER    TAP TO THROW!" or info and info.distance>=60 and "TAP!   Low power = earlier zones" or "TAP TO THROW!")
	if near and info and info.throwReady then
		local left=info.throwReady-workspace:GetServerTimeNow()
		if left>0 then prompt.Text=string.format("READY IN %.1f s",math.ceil(left*10)/10) end
	end
	if near and not flying and not placing and not current then
		camera.CameraType=Enum.CameraType.Scriptable
		local aspect=camera.ViewportSize.X/camera.ViewportSize.Y
  local distance=7.1*math.max(1,.78/aspect)/math.tan(math.rad(camera.FieldOfView*.5))*.70
  local pos=v+V(1.08,2.15,distance)
  camera.CFrame=CFrame.lookAt(pos,pos+V(0,-.106,-1))
  camera.Focus=F(v+V(0,1,0))
  if readyPose and (readyPose.root~=root or not readyPose.hand.Parent) then stopPose() end
  if not readyPose and info then readyPose=motion.ready(ch,info.gpus[info.equippedGpu]) end
  if readyPose then readyPose.hold(camera) end
  sy.Scale=math.max(.68,sb.Scale)*(motionSettings.limited() and 1 or 1+.033*math.sin(time()*5))
  prompt.TextColor3=C(power>.99 and 'FFE443' or 'FFFFFF')
	elseif not flying and not placing and camera.CameraType==Enum.CameraType.Scriptable then
		camera.CameraType=Enum.CameraType.Custom
	end
	if readyPose and (not near or placing or current) then stopPose() end
	if placing and preview then
		local cursor=Input:GetMouseLocation()-GuiService:GetGuiInset()
		local point=project(cursor.X,cursor.Y)
		if point then selected=point end
		local pos=selected or Vector3.zero
		preview:PivotTo(protocol.origin(info.plotId)*F(pos.X,dimensions.lift(placing.id,placing.giant),pos.Z)*A(0,rotation*math.pi/2,0))
	end
end)
-- A nearby model's three lines of income information take priority over
-- distant models and the garden title. Project at most 30 labels per pass.
do
	local elapsed=0
	local widths=setmetatable({},{__mode="k"})
	Run.Heartbeat:Connect(function(dt)
		elapsed+=dt
		if elapsed<.1 or not info then return end
		elapsed=0
		local garden=gardenOf(info)
		if not garden or not garden:FindFirstChild("Models") or not garden:FindFirstChild("Yard") then return end
		local visible=not placing and not flying and not current and not runner.active
		local candidates,shown={},{}
		local function clear(x,y,w,h)
			for _,r in shown do
				if math.abs(x-r.x)<w+r.w+5 and math.abs(y-r.y)<h+r.h+5 then return false end
			end
			return true
		end
		for _,model in garden.Models:GetChildren() do
			local pole=model:FindFirstChild("Handle")
			local tag=pole and pole:FindFirstChild("Tag")
			if not tag then continue end
			local distance=(camera.CFrame.Position-pole.Position).Magnitude
			local pt,onScreen=camera:WorldToViewportPoint(pole.Position+tag.StudsOffsetWorldSpace)
			if not visible or not onScreen or distance>tag.MaxDistance then
				tag.Enabled=false
				continue
			end
			local label=tag:FindFirstChildOfClass("TextLabel")
			-- Unrendered BillboardGuis can report a placeholder width of 1px.
			if label and label.TextBounds.X>4 then widths[tag]=label.TextBounds.X end
			local width=widths[tag] or tag.Size.X.Offset
			local dialogue=pole:FindFirstChild("Dialogue")
			local extra=dialogue and distance<=dialogue.MaxDistance and dialogue.Size.Y.Offset+4 or 0
			if extra>0 then width=math.max(width,dialogue.Size.X.Offset) end
			table.insert(candidates,{tag=tag,d=distance,x=pt.X,y=pt.Y-extra/2,
				w=width/2,h=(tag.Size.Y.Offset+extra)/2})
		end
		table.sort(candidates,function(a,b) return a.d<b.d end)
		for _,r in candidates do
			r.tag.Enabled=clear(r.x,r.y,r.w,r.h)
			if r.tag.Enabled then table.insert(shown,r) end
		end
		local yard=garden.Yard
		local pt=camera:WorldToViewportPoint(yard.Owner.Position)
		if visible and pt.Z>0 and #shown>0 then
			local scale=camera.ViewportSize.Y/(2*math.tan(math.rad(camera.FieldOfView/2))*pt.Z)
			local size=yard.Owner.Print.Size
			visible=clear(pt.X,pt.Y,size.X.Scale*scale/2,size.Y.Scale*scale/2)
		end
		yard.Owner.Print.Enabled=visible
		yard.Rate.Print.Enabled=visible
	end)
end
local function install()
	if not info then return end
	local garden=gardenOf(info)
	if not garden then return end
	local seat=garden.PC.Seat
	if not seat:FindFirstChild("Boost") then
		local b=new("ProximityPrompt",seat,{Name="Boost",ObjectText="My PC",ActionText="Boost",MaxActivationDistance=9,RequiresLineOfSight=false})
		b.Triggered:Connect(function() if not current and not flying and not placing and not info.seated then send("PC") end end)
	end
	seat.Boost.Enabled=not info.seated and not placing and not current
	local visible=not placing and not flying and not current and not runner.active
	local kiosk=workspace.NeuroGarden:FindFirstChild("GPUKiosk")
	local service=kiosk and kiosk:FindFirstChild("Service")
	local shopPrompt=service and service:FindFirstChild("GpuShop")
	if shopPrompt then shopPrompt.Enabled=visible end
	for _,g in workspace.NeuroGarden:GetChildren() do
		local y=g:FindFirstChild("Yard")
		local tag=y and y:FindFirstChild("Owner")
		if tag and tag:FindFirstChild("Print") then
			local portrait=tag.Print.Portrait
			portrait.Visible=portrait.IsLoaded and portrait.Image~="" and g:GetAttribute("OwnerId")~=nil
		end
	end
	local price=garden.Yard.Price
	if not price:FindFirstChild("Expand") then
		local click=new("ClickDetector",price,{MaxActivationDistance=45})
		click.MouseClick:Connect(function() if not current and not flying and not placing and not near and not runner.active then inspect(6) end end)
		local p=new("ProximityPrompt",price,{Name="Expand",ObjectText="Garden",ActionText="Add Slot",MaxActivationDistance=11,RequiresLineOfSight=false})
		p.Triggered:Connect(function() if not current and not flying and not placing and not runner.active then inspect(6) end end)
	end
	price.Expand.Enabled=not current and not placing and not runner.active
	for _,m in garden.Models:GetChildren() do
		local pole=m:FindFirstChild("Handle")
		if pole and not pole:FindFirstChild("Move",true) then
			local anchor=new("Attachment",pole,{Name="Interaction",Position=V(0,2.1-dimensions.clearance-(m:GetAttribute("CoreHeight") or 4)*.5,0)})
			local p=new("ProximityPrompt",anchor,{Name="Move",ActionText="Move",MaxActivationDistance=8,RequiresLineOfSight=false})
			p.Triggered:Connect(function()
				if not current and not flying and not placing and not runner.active then
					for _,row in info.rows do if row.uid==m:GetAttribute("Uid") then choose(row) break end end
				end
			end)
		end
  if pole and pole:FindFirstChild("Move",true) then pole:FindFirstChild("Move",true).Enabled=visible end
	end
end
net.Reply.OnClientEvent:Connect(function(id,p,event,data)
	-- A confirmed receipt is independent of the inventory revision and menu.
	if event=="Donation" and p.userId==player.UserId then donation(data) end
	if id>requestId or p.userId~=player.UserId or (info and p.revision<info.revision) then return end
	if not p.rows and info then p.rows=info.rows p.positions=info.positions p.index=info.index end
	p.catalog=p.catalog or (info and info.catalog)
	p.skinMultipliers=p.skinMultipliers or (info and info.skinMultipliers)
	p.giantMultiplier=p.giantMultiplier or (info and info.giantMultiplier)
	p.course=p.course or (info and info.course)
	p.rewards=p.rewards or (info and info.rewards)
	p.gpus=p.gpus or (info and info.gpus)
	p.club=p.club or (info and info.club)
	if not p.rows or not p.catalog or not p.gpus then return end
	if info and p.equippedGpu~=info.equippedGpu then stopPose() end
	if info and Money.compare(p.bonds.coins,info.bonds.coins)>0 and not flying and not current and not runner.active and not placing then
		notice("Pair reward   +$"..protocol.compact(Money.sub(p.bonds.coins,info.bonds.coins)))
	end
	local firstIncome=event=="Placed" and info and not info.hasPlaced and p.used==1
	feedback.sync(info,p,event)
	info=p
 if not flying then
  local active=runner.active
  if p.seated and p.run and not active then
   close() stopPlace() stopPose() aim.clear() near=false
  end
  runner.update(p,gardenOf(p))
  if runner.active or active then ui.Visible=not runner.active end
  refresh()
 end
	if event=="CometOpen" or event=="CometResult" then
		starfall.receive(event,data)
		if event=="CometResult" and data.hit and (not flying or film.comet~=data.id) then
			notice(#data.wins>0 and unlockText(data.wins) or "Comet caught!  +1 star")
		end
	elseif event=="Face" then
		if current==8 then close() end
		if waiting and waitingAuto then
			local row=waiting
			waiting=nil waitingAuto=nil
			task.defer(face,data)
			send("Place",{uid=row.uid,mode="Auto"})
		elseif waiting then startPlace(waiting,waitingPair) else task.defer(face,data) end
	elseif event=="Club" or event=="Social" then
		local msg=data.message or ""
		if data.growth then
			msg=if msg=="" then growthText(data.growth) else msg.."    "..growthText(data.growth)
		end
		if not flying and msg~="" then
			if current==7 then petShop.status(msg) else club.announce(msg) end
		end
	elseif event=="Flight" then
		serial+=1
		local ok,err=pcall(flight,data)
		if not ok then fx.Visible=false reset() warn(err) end
		refresh()
	elseif event=="Bought" or event=="Placed" then
		stopPlace() close()
		if firstIncome then notice("Earning $"..protocol.compact(info.rate).."/s    Train at your PC")
		else notice(data) end
		if event=="Bought" then task.delay(.2,send,"Home") else task.defer(face,protocol.origin(info.plotId)*F(0,3.3,44)) end
	elseif event=="ConfirmBest" and current==4 and not panel.pane.Visible then
		confirmBest=info.revision bestLabel() notice(data)
		local token=confirmBest
		task.delay(5,function()
			if confirmBest==token then confirmBest=nil bestLabel() end
		end)
	elseif event=="Notice" then
		if current==4 then inventory() end
		if current==7 then petShop.status(data) else notice(data) end
	end
end)
while gui.Parent do
	if not info then send(protocol.Snapshot) else install() end
	task.wait(.55)
end
