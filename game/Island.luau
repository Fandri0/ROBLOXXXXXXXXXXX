-- Upgrade the existing plot in place, keeping the player's computer and card.
local scene=workspace.NeuroGarden
local P=require(game.ReplicatedStorage.Protocol:Clone())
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

local archive=game.ServerStorage.PreviousDecor
local pc=group("PC")
local function part(name,x,y,z,w,h,d,c,solid,stud)
	return block(pc,name,F(x,y,z),w,h,d,c,solid,not stud)
end
local cream,beige,black="FFF1CD","D9C29F","1B1B2A"
part("Oak",0,2.92,0,10.6,.51,5.45,"B87943",true)
part("Top",0,3.18,0,10.6,.16,5.45,"E1A96B")
part("Edge",0,2.6,0,10.34,.26,5.1,"ECCB98")
for _,s in {-1,1} do
	part("Side",s*4.61,1.34,0,.67,2.65,4.5,"975634",true)
	for i=0,6 do part("Stud",s*4.98,3.33,.01+i*.36,.21,.1,.2,"BC8154") end
end
part("Stand",-1.25,3.34,-1.29,2,.14,1.57,beige)
part("Stem",-1.25,3.68,-1.35,.65,.82,.61,beige)
part("Monitor",-1.25,5.55,-1.4,4.86,3.44,1.83,cream,true)
part("Bevel",-1.25,5.55,-.45,4.54,3.11,.12,black)
part("Screen",-1.25,5.55,-.36,4.31,2.91,.09,"08210D")
part("Terminal",-2.08,6.55,-.3,2.14,.074,.04,"4AFC66").Material=Enum.Material.Neon
part("Cursor",-2.95,6.28,-.3,.39,.1,.04,"ABFF98").Material=Enum.Material.Neon
part("LED",.78,3.99,-.3,.19,.13,.09,"48F63E").Material=Enum.Material.Neon
part("Tower",2.59,5.39,-1.11,2.28,4.21,2.42,cream,true)
part("Front",2.59,5.39,.12,2.1,4.04,.1,"E4D5B8")
for i=1,6 do
	part("Vents",2.59,3.43+i*.16,.19,1.62,.066,.05,"5F564D")
	part("SideVent",3.75,6.1,-.16-i*.26,.04,1.26,.085,"88786C")
	part("Fan",2.59,7.51,-1.99+i*.16,1.65,.045,.082,"938771")
end
part("Bay",2.59,6.81,.19,1.72,.57,.09,"8D8071")
part("Drive",2.59,6.84,.25,1.52,.31,.08,"423E3F")
part("Floppy",2.59,6.18,.21,1.56,.17,.11,"62574B")
local function circle(x,y,z,d,c)
	local a=part("Power",x,y,z,.1,d,d,c) a.Shape=Enum.PartType.Cylinder a.CFrame*=A(0,math.pi/2,0)
end
circle(2.59,5.38,.24,.55,"676476")
circle(2.59,5.38,.31,.32,"AAFE59")
part("Keyboard",-1.75,3.34,1.68,4.73,.16,1.37,beige)
for i=1,14 do for j=1,4 do
	if j<4 or i<5 or i>10 then part("Key",-1.75+(i-7.5)*.32,3.49,1.68+(j-2.5)*.317,.285,.17,.273,cream) end
end end
part("Space",-1.75,3.49,2.155,1.84,.17,.27,cream)
part("Mat",1.72,3.3,1.79,1.77,.08,1.56,"21284D")
part("Mouse",1.7,3.5,1.77,.83,.35,1,cream)
part("Wheel",1.7,3.71,1.59,.1,.14,.41,"9ED640")
part("Potato",3.74,3.78,1.53,1.65,1.01,1.39,"D98C29")
part("Top",3.74,4.39,1.53,1.17,.26,1.05,"F9AA32")
part("Peel",4.61,3.76,1.53,.16,.63,.84,"C7741A")
for j=1,5 do part("Spot",3.02+j*.235,3.47+((j*7)%4)*.17,2.24,.14,.16,.06,"914912") end
for i=0,1 do
	local x=3.36+i*.69
	part("Probe",x,4.72,1.53,.137,.75,.15,i==1 and "F4D669" or "A5B1DB")
	local a,z=V(2+i*.92,4.73,.25),V(x,4.92,1.53)
	block(pc,"Wire",CFrame.lookAt((a+z)/2,z),.084,.084,(z-a).Magnitude,i==1 and "116FEC" or "162143",false,true)
end
local seat=Instance.new("Seat") seat.Name="Seat" seat.Anchored=true seat.Size=V(2.58,.4,2.23) seat.CFrame=F(-1.27,1.85,4.23) seat.Color=C("443E39") seat.Parent=pc
part("Back",-1.27,2.74,5.32,2.62,2.49,.4,"54473E")
part("Trim",-1.27,4,5.32,2.66,.19,.46,"B57841")
part("Pole",-1.27,.92,4.23,.48,1.56,.48,"302C2D")
part("Foot",-1.27,.2,4.23,2.58,.28,2.28,"3D3434")

assert(not scene:FindFirstChild("Island"))
for _,old in {"Orchard","Avenue"} do scene[old].Parent=archive end
for i=1,5 do
	local g=scene[P.plotName(i)]
	for _,m in g:GetChildren() do if m.Name~="Yard" then m.Parent=archive end end
	for _,m in g.Yard:GetChildren() do
		if m.Name=="Workbench" or m.Name=="Path" then m.Parent=archive end
	end
	local base=P.origin(i)
	g:PivotTo(base)
	local terminal=pc:Clone()
	terminal:PivotTo(base*F(0,0,-30))
	terminal.Parent=g
	local a=Instance.new("Folder") a.Name="Models" a.Parent=g
	g.Yard.Rate.Print.Value.Text="ПУСТО"
	g.Yard.Owner.Print.Value.Text="Свободный сад"
	g.Yard.Upgrade.Print.Value.Text="12 → 13 мест"
	task.wait()
end
game.ServerStorage.EmptyYard.Parent=archive
local template=scene.Garden:Clone() template.Name="EmptyYard" template.Parent=game.ServerStorage
local island=group("Island",F(0,3.97,0))
field(island,0,75,460,150,10,"80E522","8AEB29")
block(island,"Cliff",F(0,-24,75),460,46,150,"98633E",true)
island.Parent=scene task.wait()
local border=group("Grove",F(0,4,0))
for j=-11,11 do
	local h=r:NextInteger(4,10)
	block(border,"Stone",F(20*j,h/2,142),20,h,16,"AF6D43",true)
	block(border,"Lawn",F(20*j,h,142),20,2,16,"65CB20",true)
	tree(border,20*j,h+1,142,r:NextNumber(1,1.83),j%3==0)
	tree(border,20*j-5,0,129,r:NextNumber(.63,1.28),j%2==0)
end
for _,s in {-1,1} do
	for j=1,7 do
		tree(border,s*224,0,j*18,1.23,j%2==0)
		scatter(border,s*220,0,j*18+3)
	end
	for i=1,9 do
		local x=s*(44+i*18)
		tree(border,x,0,8,r:NextNumber(.8,1.54),i%2==0)
		scatter(border,x-s*5,0,10)
	end
	for i=1,2 do
		local x=s*(44+88*(i-1))
		tree(border,x,0,51,1.12,i==1)
		scatter(border,x,0,47)
		hedge(border,x-7,0,49)
	end
end
border.Parent=scene task.wait()
-- The landing surface is 26 studs below the field. Keep high terraces and lower only the path.
for i=0,5 do
	local m=scene["Valley_"..i]
	for _,v in m:GetChildren() do
		local x=math.abs(v.Position.X)
		if x<47.8 and v.Position.Y<27 then
			v.Position-=V(0,26,0)
		end
	end
	for _,s in {-1,1} do
		for j=1,10 do
			local z=-4-80*i-8*j
			for k=0,2 do
				local colors=(z> -60 and {"B67949","A36942"}) or (z> -140 and {"427CA9","4374A3"}) or {"7650BC","6B4DAB"}
				block(m,"Undercut",F(52*s,-22+k*9,z),8,9,8,colors[(k+j)%2+1],true)
			end
		end
	end
	task.wait()
end
scene.Grid:PivotTo(F(0,-22,-488))
for _,p in scene.Launch:GetChildren() do if p.Name=="Arrow" then p.Parent=archive end end
local limits=group("IslandBounds",F())
for _,a in {{0,4,-8,465,150,1},{0,4,149,466,150,1},{-229,4,71,1,150,158},{229,4,71,1,150,158}} do
	local barrier=block(limits,"Limit",F(a[1],a[2],a[3]),a[4],a[5],a[6],"FFFFFF",true,true)
	barrier.Transparency=1 barrier.CastShadow=false
end
block(limits,"Rim",F(0,-11,-4),96,29,8,"A86B42",true)
block(limits,"Lagoon",F(0,-44,0),2000,2,2000,"30C4E2")
limits.Parent=scene
workspace.Baseplate.Position=V(0,-58,0)
workspace.SpawnLocation.CFrame=F(0,3.33,19)
return {#scene:GetDescendants(),#scene.Garden:GetDescendants()}
