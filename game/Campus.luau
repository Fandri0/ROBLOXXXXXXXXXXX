-- Upgrade the existing plot in place, keeping the player's computer and card.
local scene=workspace.NeuroGarden
local P=require(game.ReplicatedStorage.Protocol)
local K=require(game.ServerStorage.StyleKit)
local V,F,A,C=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromHex
local function group(name,cf)
	local m=Instance.new("Model") m.Name=name m.WorldPivot=cf or F() return m
end
local function block(m,n,cf,w,h,d,c,solid,plain)
	local p=Instance.new("Part")
	p.Name=n p.Anchored=true p.CanCollide=solid==true p.CanTouch=false
	p.Size=V(w,h,d) p.CFrame=m.WorldPivot*cf p.Color=C(c)
	p.Material=plain and Enum.Material.SmoothPlastic or Enum.Material.Plastic
	if not plain then
		p.TopSurface=Enum.SurfaceType.Studs p.FrontSurface=Enum.SurfaceType.Studs
		p.BackSurface=Enum.SurfaceType.Studs p.LeftSurface=Enum.SurfaceType.Studs p.RightSurface=Enum.SurfaceType.Studs
	end
	p.Parent=m return p
end
local function sign(part,text,name,color)
	local ui=Instance.new("SurfaceGui")
	ui.Name="Print" ui.Face=Enum.NormalId.Back ui.CanvasSize=Vector2.new(620,190) ui.LightInfluence=.1 ui.Parent=part
	local t=Instance.new("TextLabel")
	t.Name=name t.Size=UDim2.fromScale(.95,.87) t.Position=UDim2.fromScale(.025,.065)
	t.BackgroundTransparency=1 t.Font=Enum.Font.GothamBlack t.TextScaled=true t.TextColor3=C(color or "FFFFFF")
	t.Text=text t.Parent=ui
	local border=Instance.new("UIStroke") border.Thickness=6 border.Color=C("241714") border.Parent=t
end
local r=Random.new(696)
local function flower(m,x,y,z,c)
	block(m,"Stem",F(x,y+.62,z),.21,1.24,.21,"209D39")
	block(m,"Petals",F(x,y+1.21,z),1.12,.29,.48,c)
	block(m,"Petals",F(x,y+1.24,z),.46,.32,1.1,c)
	block(m,"Pollen",F(x,y+1.48,z),.45,.26,.44,"FFBB12")
end
local function tree(m,x,y,z,scale,birch)
	local f=F(x,y,z)
	local function t(n,dx,dy,dz,w,h,d,color,solid)
		return block(m,n,f*F(dx*scale,dy*scale,dz*scale),w*scale,h*scale,d*scale,color,solid)
	end
	t("Trunk",0,4,0,1.9,8,1.9,birch and "FFF1D2" or "904524",true)
	if birch then
		for i=1,4 do t("Bark",i%2-.5,i*1.5,0,.89,.43,1.96,"3A2E32") end
	end
	local green=birch and "65CD31" or "27B942"
	t("Leaves",0,8,0,7,2.4,6,green)
	t("Leaves",0,10,0,9,3,8,green)
	t("Leaves",0,12,0,6.5,2,6.5,birch and "91E632" or "48C435")
	t("Crown",0,13.4,0,4.5,1.5,4.5,"80E32D")
	if not birch then t("Branch",2.9,8.2,1.65,4.6,3.8,4.4,"34BD41") end
end
local function hedge(m,x,y,z)
	block(m,"Bush",F(x,y+1,z),5,2,3.4,"21AF39")
	block(m,"Leaves",F(x-.3,y+2,z),3.4,1.6,2.7,"62D51E")
end
local function scatter(m,x,y,z)
	hedge(m,x,y,z)
	for i=1,3 do flower(m,x-3+i*1.52,y,z+1.9,({"FF639B","FFF9DF","AF77FF"})[i]) end
end
local function field(m,x,z,w,d,step,c1,c2)
	for a=1,w/step do for b=1,d/step do
		block(m,"Grass",F(x-w/2+(a-.5)*step,-.5,z-d/2+(b-.5)*step),step,1,step,(a+b)%2==0 and c1 or c2,true)
	end end
end

local old=scene.Garden
assert(not scene:FindFirstChild("Avenue"))
local archive=Instance.new("Folder") archive.Name="PreviousDecor" archive.Parent=game.ServerStorage
for _,v in scene:GetChildren() do if v~=old then v.Parent=archive end end
for _,v in old:GetChildren() do
	if not table.find({"PC","CardStand","Dashboard"},v.Name) then v.Parent=archive end
end
old:PivotTo(P.origin(1))
local origin=old:GetPivot()
old.PC:PivotTo(origin*F(-16,.28,-30))
old.CardStand:PivotTo(origin*F(16,.28,-30))
old.Dashboard:PivotTo(origin*F(0,.28,-30))
local lot=group("Yard",origin)
field(lot,0,0,80,70,10,"8EDC33","98E837")
for _,s in {-1,1} do
	for i=-3,3 do
		block(lot,"Fence",F(s*39,1.45,i*10),.74,1.38,10,"BC723C",true)
		block(lot,"Fence",F(s*39,2.54,i*10),.8,.51,10,"FFD679",true)
		block(lot,"Post",F(s*39,1.65,i*10+4.5),1.34,3.3,1.34,"99502C",true)
	end
	for _,z in {-34,34} do
		local length=z<0 and 39 or 33
		local center=39-length*.5
		block(lot,"Fence",F(s*center,1.42,z),length,1.3,.66,"BC723C",true)
		block(lot,"Rail",F(s*center,2.52,z),length,.51,.72,"FFD679",true)
		for i=0,3 do block(lot,"Post",F(s*(6+i*11),1.75,z),1.32,3.5,1.3,"9C5128",true) end
	end
	tree(lot,33*s,0,-29,1.06,s>0)
	scatter(lot,s*31,0,29)
	scatter(lot,s*23,0,-30)
	block(lot,"Workbench",F(s*16,.12,-30),11,.28,8,"D98E43",true)
	block(lot,"Gate",F(s*6,2.55,34),1.6,5.1,1.6,"854629",true)
	block(lot,"Light",F(s*6,5.35,34),1.76,1.2,1.76,"FFFF96").Material=Enum.Material.Neon
end
for i=-2,3 do block(lot,"Path",F(0,.055,i*10),9,.11,9.88,i%2==0 and "FDCA70" or "FFDA83") end
for i=1,12 do
	local socket=K.Socket(old,origin*P.slot(i),i)
	socket:ScaleTo(.92)
	socket.Rim.Material=Enum.Material.Plastic socket.Plate.Material=Enum.Material.Plastic
	socket.Plate.TopSurface=Enum.SurfaceType.Studs
end
for _,s in {-1,1} do
	local x=15*s
	block(lot,"Signpost",F(x,3.9,34),1,7.8,1,"88421D",true)
	block(lot,"Frame",F(x,6.19,34),14,5.9,.74,"693818",true)
	local board=block(lot,s==1 and "Upgrade" or "Owner",F(x,7.25,34.46),13.34,2.92,.22,"BD773B")
	local sub=block(lot,s==1 and "Price" or "Rate",F(x,4.56,34.48),13.34,2.08,.22,s==1 and "29C64F" or "914523")
	sign(board,s==1 and "12 → 13 мест" or "Свободно","Value")
	sign(sub,s==1 and "+1 место     120 $" or "НЕЙРОСАД","Value",s==1 and "FFFFFF" or "FFE276")
end
lot.Parent=old
old:SetAttribute("PlotId",1)
for i=2,5 do
	local nextPlot=old:Clone()
	nextPlot.Name=P.plotName(i)
	nextPlot:SetAttribute("PlotId",i)
	nextPlot:PivotTo(P.origin(i))
	nextPlot.Parent=scene
	task.wait()
end
local grass=group("Avenue",F(0,3.97,0))
field(grass,0,135,240,270,10,"83DF25","8AE926")
block(grass,"Foundation",F(0,-2.4,135),240,3,270,"945836",true)
grass.Parent=scene task.wait()
local park=group("Orchard",F(0,4,0))
for _,s in {-1,1} do
	for i=0,11 do
		local x,z=s*(106+r:NextInteger(-4,4)),i*22+8
		tree(park,x,0,z,r:NextNumber(1.1,2.1),i%3==0)
		if i%2==0 then scatter(park,x-5*s,0,z+5) end
		local h=r:NextInteger(11,19)
		block(park,"Earth",F(s*118,h*.5,z),10,h,24,"B27549",true)
		block(park,"Grass",F(s*118,h,z),11,3,24,"65D827",true)
	end
	for _,z in {10,97,185} do
		for i=1,4 do
			local x=s*(18+i*17)
			tree(park,x,0,z,r:NextNumber(.9,1.4),i%2==0)
			scatter(park,x-5*s,0,z+1)
		end
	end
	for _,z in {23,85,109,171} do
		hedge(park,s*22,0,z)
		flower(park,s*19,0,z,"FF4D6F")
	end
	for i=1,5 do
		tree(park,s*(43+i*10),0,200+i*10,1.2,i%2==0)
	end
end
for i=-6,6 do
	local h=r:NextInteger(13,20)
	block(park,"Bank",F(i*20,h*.5,265),20,h,10,"A87148",true)
	block(park,"Grass",F(i*20,h,265),20,3,11,"70DD28",true)
	tree(park,i*20,h+1,265,r:NextNumber(.9,1.4),i%2==0)
end
park.Parent=scene task.wait()
workspace.SpawnLocation.CFrame=F(0,3.3,24)
local l=game.Lighting
l.ClockTime=11 l.Brightness=2.55 l.EnvironmentDiffuseScale=.28
l.Ambient=C("9D9DAB") l.OutdoorAmbient=C("BBC3D6")
l.Atmosphere.Density=.31 l.Atmosphere.Haze=1.36 l.Atmosphere.Color=C("C6EFFF")
l.Bloom.Intensity=.065
return {#scene:GetDescendants(),#old:GetDescendants()}
