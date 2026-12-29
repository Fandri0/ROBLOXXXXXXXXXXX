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
local C,U,P = Color3.fromHex,UDim2.fromOffset,UDim2.new
local navy,ink,sky,white,mint,gold = "142653","081334","5DDCFF","FFFFFF","60FFAB","FFDA46"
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
local function enamel(o,color,base)
	stroke(o,ink,3)
	new("UIGradient",o,{Color=ColorSequence.new(C(color),C(base)),Rotation=90})
end
local function anchored(o,ax,ay)
	o.AnchorPoint=Vector2.new(ax,ay)
	o.Position=P(ax,o.Position.X.Offset,ay,o.Position.Y.Offset)
	return new("UIScale",o,{})
end
local function outlined(t,w)
	new("UIStroke",t,{Thickness=w or 2.1,Color=C("0B0B13")})
	return t
end
local function button(p,name,x,y,w,h,text,top,bottom)
	local b=box(p,name,x,y,w,h,white,4,true)
	enamel(b,top,bottom)
	box(b,"Edge",2,h-5,w-4,3,"111223",1).BackgroundTransparency=.57
	outlined(txt(b,"Caption",0,0,w,h,text,19))
	return b
end
local info,current,object,focus,radius
local requestId=0
local function send(action,param)
	requestId+=1
	net.Request:FireServer(requestId,action,param)
end
local runner=require(Shared.ByteRun)(gui,send)
local feedback=require(Shared.GardenFeedback)
local ui=box(gui,"Actions",0,0,1,1)
ui.Size=P(1,0,1,0)
local testControls=require(Shared.StudioControls)(ui,send)
local wallet=box(ui,"Wallet",11,-10,226,89)
local sw=anchored(wallet,0,1)
local gear=box(wallet,"PC",120,1,40,40,nil,nil,true)
local reach=outlined(txt(wallet,"Reach",51,0,125,42,"",30,"6BD3FF",true),2.8)
reach:GetPropertyChangedSignal("TextBounds"):Connect(function() gear.Position=U(59+math.ceil(reach.TextBounds.X/sw.Scale),1) end)
local money=outlined(txt(wallet,"Coins",51,42,206,48,"",32,"99FF49",true),3)
local left=box(ui,"Equipment",10,0,80,172)
local sl=anchored(left,0,.5)
local right=box(ui,"Garden",-10,0,80,264)
local sr=anchored(right,1,.5)
local buttons={}
for i,spec in {{"8BEAFF","1680F5"},{"FF8FC4","EF165A"},{"E5FF81","69C11F"},{"CEAEFF","8445EB"},{"FFE976","FF891B"}} do
	local b=box(i<=2 and left or right,"Tab"..i,0,92*(i<=2 and i-1 or i-3),80,80,white,6,true)
	stroke(b,"111329",2.6)
	new("UIGradient",b,{Color=ColorSequence.new(C(spec[1]),C(spec[2])),Rotation=90})
	buttons[i]=b
end
local main=buttons[5] main.Name="Launch"
local bar=box(ui,"Timing",0,0,59,302,white,30)
local sb=anchored(bar,.5,.5)
stroke(bar,"0E0D13",7)
new("UIGradient",bar,{Rotation=90,Color=ColorSequence.new({
	ColorSequenceKeypoint.new(0,C("72FF24")),ColorSequenceKeypoint.new(.25,C("BAFF2A")),
	ColorSequenceKeypoint.new(.51,C("FFF333")),ColorSequenceKeypoint.new(.76,C("FFA62B")),
	ColorSequenceKeypoint.new(1,C("F32421"))})})
for i=1,4 do box(bar,"Tick",0,i*60.4,59,2,ink).BackgroundTransparency=.54 end
box(bar,"Shine",8,18,11,267,white,8).BackgroundTransparency=.59
local needle=box(bar,"Needle",-14,0,87,18,white,10) stroke(needle,"080910",3)
local percent=outlined(txt(needle,"Value",96,-11,89,40,"",22,white,true),3)
local tap=box(ui,"Tap",0,0,1,1,nil,nil,true) tap.Size=P(1,0,1,0) tap.ZIndex=0
tap.Visible=false bar.Visible=false
local prompt=outlined(txt(ui,"TapHint",0,-38,450,48,"TAP TO THROW!",23,white),3)
local sy=anchored(prompt,.5,1)
prompt.Visible=false
local hint=outlined(txt(ui,"Hint",0,4,464,36,"",21,white),2.8)
local sh=anchored(hint,.5,0)
local toast=outlined(txt(gui,"Notice",0,42,580,45,"",23,"FFEA57"),3)
local st=anchored(toast,.5,0)
toast.ZIndex=10
local serial=0
local function notice(s)
	serial+=1 local key=serial
	toast.Text=display(s)
	task.delay(2.3,function() if key==serial then toast.Text="" end end)
end

local sheet=box(gui,"Inspect",0,-98,426,334,"080F18",3)
sheet.Visible=false
stroke(sheet,"080913",2) sheet.BackgroundTransparency=.21
local ss=anchored(sheet,.5,.5)
local title=outlined(txt(sheet,"Title",60,3,310,43,"",22,white,true),3) title.ZIndex=3 title.TextScaled=true new("UITextSizeConstraint",title,{MaxTextSize=23})
local exit=box(sheet,"Close",-7,6,37,37,white,2,true) exit.ZIndex=4 enamel(exit,"FF5E8B","D30037")
anchored(exit,1,0)
outlined(txt(exit,"Cross",0,0,37,37,"X",24,white),2.6).ZIndex=5
local viewport=new("ViewportFrame",sheet,{Name="Preview",Position=U(13,57),Size=U(400,145),BackgroundColor3=C(ink),
	BorderSizePixel=0,Ambient=Color3.fromRGB(176,183,214),LightColor=C("FFF5C5"),LightDirection=Vector3.new(-1,-2,-1)})
new("UICorner",viewport,{CornerRadius=UDim.new(0,13)})
local previewCam=new("Camera",viewport,{FieldOfView=33})
viewport.CurrentCamera=previewCam
local specs=txt(sheet,"Specs",6,207,414,27,"",18,mint)
local subtitle=txt(sheet,"Info",6,233,414,21,"",14,"D3E5FF")

local buy=button(sheet,"Buy",12,269,251,52,"","9BFA52","25BA47")
local best=button(sheet,"Best",273,269,141,52,"Best","55C4FF","2076E5")
local Dock=require(Shared.GardenDock)
local dock,layout
local autoSell=button(sheet,"AutoSell",284,234,130,25,"Auto-sell: Off","716884","4B4163")
autoSell.Caption.TextSize=13 autoSell.Visible=false
local confirmAuto=false
autoSell.Activated:Connect(function()
	if not info.autoSell and not confirmAuto then
		confirmAuto=true autoSell.Caption.Text="Confirm ON?"
		subtitle.Text="Sell future duplicates only?"
		return
	end
	confirmAuto=false send("AutoSell",info.revision)
end)
local function refresh()
	if not info then return end
	local p=info
	if testControls then testControls(p.studio) end
	local fmt=protocol.compact
	if dock then dock.refresh(p) layout() end
	money.Text="$"..fmt(p.coins10/10)
	reach.Text=p.distance.."m"
	gear.Position=U(59+math.ceil(reach.TextBounds.X/sw.Scale),1)
	hint.Text=p.orderLeft and ("Pulse + G-Plex   ·   $"..fmt(p.orderBonus10/10).." in "..p.orderLeft.."s") or ""
	if current==3 or current==4 then
		title.Text="My AIs   "..p.used.." / "..p.slots
		specs.Text="Balance  $"..fmt(p.coins10/10).."     +$"..fmt(p.rate10/10).."/s"
		autoSell.Caption.Text=confirmAuto and "Confirm ON?" or p.autoSell and "Auto-sell: ON" or "Auto-sell: Off"
		subtitle.Text=confirmAuto and "Sell future duplicates only?" or "Stored: "..p.stored.."   ·   First finds protected"
		buy.Caption.Text=p.price and "+1 Slot     $"..fmt(p.price) or "Max"
	elseif current==1 then
		specs.Text=p.xp.." XP     +"..p.speed.." XP/s     "..p.distance.."m"
		subtitle.Text=p.nextZone and display(p.nextZone).."     next "..(p.nextDistance-p.distance).."m" or "Last zone"
	end
end
local list=new("ScrollingFrame",sheet,{Name="Collection",Position=U(12,57),Size=U(402,145),ScrollBarThickness=6,CanvasSize=U(0,0),BackgroundColor3=C(ink),BorderSizePixel=0})
list.BackgroundTransparency=.72
local window,gearTab,cardTab,blur=require(Shared.FieldGuide)(sheet,box,txt,outlined,stroke,new,button,nil,send)
local function close()
	blur.Size=0
	sheet.Visible=false ui.Visible=true current=nil
	if object then object:Destroy() object=nil end
end
local function gardenOf(p)
	local scene=workspace:FindFirstChild("NeuroGarden")
	return scene and scene:FindFirstChild(protocol.plotName(p.plotId))
end

local flying,near=false,false
local art=require(Shared.Sculpture)
local camera=workspace.CurrentCamera
local F,V,A=CFrame.new,Vector3.new,CFrame.Angles
local placing,preview,rotation,waiting,selected
local plane=box(gui,"Place",0,0,1,1,nil,nil,true) plane.Size=P(1,0,1,0)
plane.Visible=false
local tools=box(plane,"Tools",0,-119,440,111)
local ts=anchored(tools,.5,1)
local guide=outlined(txt(tools,"Guide",0,0,440,36,"",25,white),3)
local rot=box(tools,"Rotate",0,35,440,25,nil,nil,true)
outlined(txt(rot,"Help",0,0,440,24,"Click where it goes     R rotate",15,white))
local auto=button(tools,"Auto",7,66,205,45,"AUTO","FFED8F","F59B30")
local storeBtn=button(tools,"Store",228,66,205,45,"STORE","FAFCFF","969EAF")
local function stopPlace()
	placing=nil waiting=nil selected=nil
	dock.strip.Parent=ui dock.select(nil)
	if preview then preview:Destroy() preview=nil end
	plane.Visible=false ui.Visible=true
	camera.CameraType=Enum.CameraType.Custom
end
local function startPlace(row)
	if not row or flying then return end
	close() stopPlace()
	placing=row rotation=info.positions[tostring(row.uid)] and info.positions[tostring(row.uid)].rot or 0
	ui.Visible=false plane.Visible=true
	guide.Text="Place your "..display(row.title)
	dock.strip.Parent=plane dock.select(row.uid)
	rot.Help.Text=Input.TouchEnabled and "Tap the grass     Tap here to rotate" or "Click where it goes   R rotate   Q store"
	camera.CameraType=Enum.CameraType.Scriptable
	local cf=protocol.origin(info.plotId)
	local aspect=camera.ViewportSize.X/camera.ViewportSize.Y
	local aim=cf*V(0,0,1)
	camera.CFrame=CFrame.lookAt(cf*V(0,math.max(54,60/aspect),35),aim)
	preview=art(row,cf*F(0,4,0))
	preview.Parent=workspace
end
local function choose(row)
	if waiting or flying or placing or not row then return end
	close()
	waiting=row
	send("Home")
	task.delay(1.6,function() if waiting==row then waiting=nil notice("Open your garden again") end end)
end
local function putAway()
	if not placing then return end
	if info.positions[tostring(placing.uid)] then send("Place",{uid=placing.uid,mode="Store"})
	else stopPlace() notice("Stored") end
end
storeBtn.Activated:Connect(putAway)
auto.Activated:Connect(function() if placing then send("Place",{uid=placing.uid,mode="Auto"}) end end)
rot.Activated:Connect(function() rotation=(rotation+1)%4 end)
local function project(x,y)
	local ray=camera:ScreenPointToRay(x,y)
	if ray.Direction.Y>=-.01 then return end
	local pos=ray.Origin+ray.Direction*((4-ray.Origin.Y)/ray.Direction.Y)
	local v=protocol.origin(info.plotId):PointToObjectSpace(pos)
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
	local top=list.CanvasPosition.Y
	for _,item in list:GetChildren() do
		local index=item:GetAttribute("Row")
		if not index then continue end
		local offset=item.Position.Y.Offset-top
		local v=item:FindFirstChildOfClass("ViewportFrame")
		if offset>=-58 and offset<165 then
			if not v then Dock.preview(item,art(info.rows[index],F()),3,1,48,46,V(-.17,.15,1),2.25) end
		elseif v then v:Destroy() end
	end
end
list:GetPropertyChangedSignal("CanvasPosition"):Connect(updateThumbnails)
local function inventory()
	for _,item in list:GetChildren() do item:Destroy() end
	local y=0
	for i=#info.rows,1,-1 do
		local row=info.rows[i]
		local status=info.positions[tostring(row.uid)] and "Placed" or "Stored"
		local buttonRow=box(list,"Item"..i,4,y+2,383,48,"161F29",3,true)
		buttonRow:SetAttribute("Row",i)
		local titleLabel=txt(buttonRow,"Title",54,3,115,24,display(row.title),16,white,true)
		local style=({"Basic","Gold","Diamond","Emerald","Rainbow"})[row.skin]
		txt(buttonRow,"Skin",54,25,120,18,(row.giant and "XL     " or "")..style,12,"ADCCFF",true)
		titleLabel.TextScaled=true
		new("UITextSizeConstraint",titleLabel,{MaxTextSize=16})
		txt(buttonRow,"Rate",166,0,102,48,"+$"..protocol.compact(row.rate10/10).."/s",15,mint)
		if not row.protected and status=="Stored" then
			local sell=button(buttonRow,"Sell",274,7,102,34,"Sell $"..protocol.compact(row.sale10/10),"FFB74E","E86A2D")
			sell.Caption.TextScaled=true new("UITextSizeConstraint",sell.Caption,{MaxTextSize=14})
			local rev=info.revision
			sell.Activated:Connect(function()
				if sell.Caption.Text=="Confirm?" then send("Sell",{uid=row.uid,revision=rev})
				else sell.Caption.Text="Confirm?" end
			end)
		else
			txt(buttonRow,"Status",268,0,110,48,status.."   ›",15,status=="Stored" and gold or sky)
		end
		buttonRow.Activated:Connect(function() choose(row) end)
		y+=53
	end
	if y==0 then txt(list,"Intro",0,32,397,76,"Throw your GPU to find your first AI",19,white) end
	list.CanvasSize=U(0,y)
	updateThumbnails()
end
local function inspect(i)
	if not info or i==current then close() return end
	close() current=i
	confirmAuto=false autoSell.Visible=i==4
	subtitle.Size=U(i==4 and 270 or 414,21)
	window(i,info)
	feedback.menu()
	title.Visible=i<5 specs.Visible=i<5 subtitle.Visible=i<5 buy.Visible=i<5
	buy.Size=U(i<3 and 402 or 251,52) buy.Caption.Size=buy.Size buy.Edge.Size=U(buy.Size.X.Offset-4,3)
	local garden=gardenOf(info)
	if i==1 then
		title.Text=display(info.pc)
		buy.Caption.Text="Use PC"
		if garden then object=garden.PC:Clone() end
	elseif i==2 then
		title.Text=display(info.gpu).."     "..display(info.gpuName)
		subtitle.Text="Your GPU returns after every throw"
		specs.Text="Luck   ×"..info.luck
		object=Shared.FlightCard:Clone()
		buy.Caption.Text="Go to Throw"
	elseif i==4 then
		inventory()
	end
	list.Visible=i==4 best.Visible=i==4
	if object then
		object:PivotTo(CFrame.new())
		object.Parent=viewport
		local cf,size=object:GetBoundingBox()
		focus=cf.Position radius=math.max(size.Y*2.1,size.X*.94,size.Z*1.38)*1.14
	end
	viewport.Visible=object~=nil
	sheet.Visible=true ui.Visible=false
	refresh()
end
gear.Activated:Connect(function() inspect(1) end)
gearTab.Activated:Connect(function() inspect(1) end)
cardTab.Activated:Connect(function() inspect(2) end)
buttons[1].Activated:Connect(function() inspect(5) end)
buttons[2].Activated:Connect(function() inspect(6) end)
buttons[3].Activated:Connect(function() send("Home") end)
buttons[4].Activated:Connect(function() inspect(4) end)
exit.Activated:Connect(close)
buy.Activated:Connect(function()
	if current==1 or current==2 then send(current==1 and "PC" or "Launch") close()
	elseif info.price then send("Buy",info.revision) end
end)
best.Activated:Connect(function() send("Best") end)


dock=Dock.start(ui,buttons,box,txt,outlined,stroke,new,choose,function() inspect(4) end)
local reveal=require(Shared.Discovery)
local motion=require(Shared.ThrowMotion)
local back=button(ui,"Back",-14,-14,115,39,"Go Back","DAFF69","4BC907")
local bs=anchored(back,1,1)
back.Visible=false
back.Activated:Connect(function() send("Home") end)
local function trigger()
	if not info or flying or placing then return end
	if current then close() return end
	send(near and "Throw" or "Launch")
end

tap.Activated:Connect(trigger)
main.Activated:Connect(trigger)
local bindings=new("InputContext",Shared,{Name="GardenControls",Priority=5,Enabled=true})
for i,key in {Enum.KeyCode.One,Enum.KeyCode.Two,Enum.KeyCode.Three,Enum.KeyCode.Four,Enum.KeyCode.Q,Enum.KeyCode.F,Enum.KeyCode.R,Enum.KeyCode.Five,Enum.KeyCode.P,Enum.KeyCode.C,Enum.KeyCode.G,Enum.KeyCode.I} do
	local action=new("InputAction",bindings,{Name="View"..i,Type=Enum.InputActionType.Bool})
	new("InputBinding",action,{KeyCode=key})
	action.Pressed:Connect(function()
		if Input:GetFocusedTextBox() or flying then return end
  if runner.active then
   if i==5 or i==11 then send("Home") elseif i==6 then send("Launch") end
   return
  end
		if placing then
			if i==5 then putAway() elseif i==7 then rotation=(rotation+1)%4 end
			return
		end
		if i<=4 or i==8 then
			local row=dock.rows[i==8 and 5 or i]
			if row then choose(row) end
		elseif i==5 then close() elseif i==6 then trigger()
		elseif i==11 then close() send("Home") elseif i>=9 then inspect(i-8) end
	end)
end
layout=function()
	local v=gui.AbsoluteSize
	sb.Scale=math.min(1.56,v.Y/736,v.X/670)
	dock.layout(v)
	bar.Position=P(.5,math.min(v.X*.30,276*sb.Scale),.46,-12)
	percent.Position=U(-102,-11) percent.TextXAlignment=Enum.TextXAlignment.Right
	sy.Scale=sb.Scale
	prompt.Position=P(.5,0,.80,0)
	bs.Scale=math.min(1,v.Y/550)
	ts.Scale=math.min(1.3,(v.X-16)/440,v.Y/650)
	tools.Position=P(.5,0,1,-math.max(82,112*ts.Scale))
	local touch=Input.PreferredInput==Enum.PreferredInput.Touch
	local narrow=v.X<500
	local a=math.clamp(math.min(v.X/1390,v.Y/760),.61,1.46)
	sl.Scale=a sr.Scale=a sw.Scale=a
	left.Position=P(0,10,.5,touch and -12 or 0)
	right.Position=P(1,-10,.5,touch and -12 or 0)
	gear.Position=U(59+math.ceil(reach.TextBounds.X/a),1)
	sh.Scale=math.min(a,v.X/476) st.Scale=math.min(1,v.X/590)
	back.Position=P(1,-12,1,touch and -102 or -12)
	wallet.Position=if touch then U(10,6) else P(0,17,1,-12)
	wallet.AnchorPoint=Vector2.new(0,touch and 0 or 1)
	if touch then hint.Position=P(.5,0,0,narrow and 72 or 6) end
	ss.Scale=math.min(1.38,math.max(.7,v.Y/605),(v.X-24)/426,(v.Y-15)/334)
	sheet.Position=P(.5,0,.5,0)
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
	if film then film.cut() end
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
	reset()
	local root=ch:WaitForChild("HumanoidRootPart",10)
	if not root then return end
	local h=ch:WaitForChild("Humanoid",10)
	if h then h.Died:Connect(reset) end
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
require(Shared.SeedTheme)(gui)
local fast=false
skip.Activated:Connect(function() fast=true end)
local function flight(data)
 if flying then return end
	close()
	flying=true fast=false generation+=1  skip.Visible=true
	local token=generation
	ui.Visible=false fx.Visible=true toast.Text=""
	local scale=film.start(data)
	stopPose()
 local d=data.d
 oldView=camera.CFrame oldFocus=camera.Focus oldFov=camera.FieldOfView
 grade=new('ColorCorrectionEffect',camera,{Name='LaunchGrade'})
 local function active() return generation==token and not fast end
	local distance=protocol.trackLength(d)
	local target=V(0,-20.5,-distance)
	local gpu=Shared.FlightCard:Clone()
	local folder=Instance.new("Folder") folder.Name="LocalFlight" folder.Parent=workspace
	prop=folder gpu.Parent=folder
	camera.CameraType=Enum.CameraType.Scriptable
	local still=game.GuiService.ReducedMotionEnabled
	local release=not still and motion.pitch(player.Character,gpu,active,film,data,scale)
 if token~=generation then return end
 local from=release or data.from+V(1.8,2,0)
 if not still and active() then chase(data,gpu,from,target,scale,active,film) end
 if token~=generation then return end
	local decision
	if not fast then
		film.impact()
		decision=reveal(data,folder,target,scale,data.fresh,active,film,gpu,grade,still)
	end
	if token~=generation then return end
	fx.Visible=false reset()
	refresh() if not data.sale10 and not still then dock.pop() end
	if decision~="Again" then send("Home") end
	if data.sale10 then notice("Duplicate sold for $"..protocol.compact(data.sale10/10))
	elseif info.used>=info.slots then notice("Garden full! "..display(data.title).." stored") end
end
Run.RenderStepped:Connect(function(dt)
 if runner.active then
  near=false stopPose() runner.step(dt)
  return
 end
 if object then
		local yaw=math.sin(time()*.82)*.45
		previewCam.CFrame=CFrame.lookAt(focus+V(math.sin(yaw),current>=3 and .7 or .24,math.cos(yaw))*radius,focus)
	end
	local ch=player.Character
	local root=ch and ch:FindFirstChild("HumanoidRootPart")
	if not root then stopPose() return end
	if flying then
		local h=ch:FindFirstChildOfClass("Humanoid")
		if h then h:Move(Vector3.zero) end
		return
	end
	local v=root.Position
	near=math.abs(v.X)<=46 and math.abs(v.Y-7)<=7 and math.abs(v.Z)<=10
	left.Visible=not near right.Visible=not near wallet.Visible=not near
	dock.strip.Visible=not near and #dock.rows>0
	back.Visible=near bar.Visible=near tap.Visible=near prompt.Visible=near
	local power=info and info.studio and info.studio.power or protocol.power(workspace:GetServerTimeNow())
	needle.Position=U(-14,284*(1-power))
	percent.Text=math.floor(100*power).."%"
	prompt.Text=info and info.studio and info.studio.power~=nil and "FIXED POWER · TAP TO THROW!" or info and info.distance>=60 and "TAP!   Low power = earlier zones" or "TAP TO THROW!"
	if near and not flying and not placing and not current then
		camera.CameraType=Enum.CameraType.Scriptable
		local aspect=camera.ViewportSize.X/camera.ViewportSize.Y
  local distance=7.1*math.max(1,.78/aspect)/math.tan(math.rad(camera.FieldOfView*.5))*.70
  local pos=v+V(1.08,2.15,distance)
  camera.CFrame=CFrame.lookAt(pos,pos+V(0,-.106,-1))
  camera.Focus=F(v+V(0,1,0))
  if readyPose and (readyPose.root~=root or not readyPose.hand.Parent) then stopPose() end
  if not readyPose then readyPose=motion.ready(ch) end
  if readyPose then readyPose.hold(camera) end
  sy.Scale=sb.Scale*(1+.033*math.sin(time()*5))
  prompt.TextColor3=C(power>.99 and 'FFE443' or 'FFFFFF')
	elseif not flying and not placing and camera.CameraType==Enum.CameraType.Scriptable then
		camera.CameraType=Enum.CameraType.Custom
	end
	if readyPose and (not near or placing or current) then stopPose() end
	if placing and preview then
		local cursor=Input:GetMouseLocation()-game:GetService("GuiService"):GetGuiInset()
		local point=project(cursor.X,cursor.Y)
		if point then selected=point end
		local pos=selected or Vector3.zero
		preview:PivotTo(protocol.origin(info.plotId)*F(pos.X,placing.giant and 5.12 or 3.6,pos.Z)*A(0,rotation*math.pi/2,0))
	end
end)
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
	local label=garden.Yard.Owner.Print
	local visible=not placing and not flying and not current and not runner.active
	label.Enabled=visible garden.Yard.Rate.Print.Enabled=visible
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
		if pole and not pole:FindFirstChild("Move") then
			local p=new("ProximityPrompt",pole,{Name="Move",ActionText="Move",MaxActivationDistance=8,RequiresLineOfSight=false})
			p.Triggered:Connect(function()
				if not current and not flying and not placing and not runner.active then
					for _,row in info.rows do if row.uid==m:GetAttribute("Uid") then choose(row) break end end
				end
			end)
		end
  if pole and pole:FindFirstChild("Move") then pole.Move.Enabled=not runner.active end
	end
end
net.Reply.OnClientEvent:Connect(function(id,p,event,data)
	if id>requestId or p.userId~=player.UserId or (info and p.revision<info.revision) then return end
	if not p.rows and info then p.rows=info.rows p.positions=info.positions p.index=info.index end
	p.catalog=p.catalog or (info and info.catalog)
	if not p.rows or not p.catalog then return end
	if info and p.orders>info.orders and not flying then notice("Dialogue complete!  +$"..protocol.compact(p.orderBonus10/10)) end
	feedback.sync(info,p,event)
	info=p
 if not flying then
  local active=runner.active
  if p.seated and p.run and not active then
   close() stopPlace() stopPose() near=false
  end
  runner.update(p,gardenOf(p))
  if runner.active or active then ui.Visible=not runner.active end
  refresh()
 end
	if event=="Face" then
		if waiting then startPlace(waiting) else task.defer(face,data) end
	elseif event=="Flight" then
		serial+=1
		local ok,err=pcall(flight,data)
		if not ok then fx.Visible=false reset() warn(err) end
		refresh()
	elseif event=="Bought" or event=="Placed" then
		stopPlace() close() notice(data)
		if event=="Bought" then task.delay(.2,send,"Home") else task.defer(face,protocol.origin(info.plotId)*F(0,3.3,44)) end
	elseif event=="Notice" then
		if current==4 then inventory() end
		notice(data)
	end
end)
while gui.Parent do
	if not info then send(protocol.Snapshot) else install() end
	task.wait(.55)
end
