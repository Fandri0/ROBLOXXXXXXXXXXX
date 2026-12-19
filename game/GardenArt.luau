-- Run in the Studio edit model. All coordinates relative to the centre of a plot.
local K = require(game.ServerStorage.StyleKit)
local F,A,V,C = CFrame.new,CFrame.Angles,Vector3.new,Color3.fromHex
local pi = math.pi
local navy, ink, white, gold = "203574","101B42","FFF3C9","FFB510"
local blue, cyan, mint, pink = "1560E7","58EEFF","43FF9C","FF4F82"
local lit = Enum.Material.Neon
local plot = K.Demo(nil,F())
plot.Name = "Garden"
plot.WorldPivot = F()
local function group(parent,name,cf)
	local m = Instance.new("Model")
	m.Name,m.WorldPivot,m.Parent = name,cf,parent
	return m
end
local function b(m,name,pose,w,h,d,col,mat,solid)
	local p=Instance.new("Part")
	p.Name,p.Anchored=name,true
	p.Size,p.CFrame=V(w,h,d),m.WorldPivot*pose
	p.Material,p.Color=mat or Enum.Material.SmoothPlastic,C(col)
	p.CanCollide,p.CanTouch,p.CastShadow=solid==true,false,h>0.24 and mat~=lit
	p.Parent=m
	return p
end
local function disc(m,pose,r,depth,col,mat)
	local p=b(m,"Disc",pose*A(0,pi/2,0),depth,r*2,r*2,col,mat)
	p.Shape=Enum.PartType.Cylinder
	return p
end
local function wire(m,a,z,size,col,mat)
	b(m,"Lead",CFrame.lookAt((a+z)/2,z),size,size,(a-z).Magnitude+.04,col,mat)
end
local function pixels(m,origin,step,rows,palette)
	for y,row in rows do
		local x=1
		while x<=#row do
			local k=row:sub(x,x)
			local n=x+1
			while n<=#row and row:sub(n,n)==k do n+=1 end
			if palette[k] then
				b(m,"Pixel",origin*F((x+(n-x)/2-1-#row/2)*step,(#rows/2-y+.5)*step,0),step*(n-x),step,.09,palette[k],lit)
			end
			x=n
		end
	end
end
local function crt(parent,pose,name,face)
	local m=group(parent,name,pose)
	b(m,"Case",F(0,3.35,0),8,6.6,4,"D7C49E",nil,true).TopSurface=Enum.SurfaceType.Studs
	b(m,"Bezel",F(0,3.52,2),8.3,6.25,.9,white).FrontSurface=Enum.SurfaceType.Studs
	b(m,"Inset",F(0,3.6,2.47),7.35,5.13,.15,"998971")
	b(m,"Display",F(0,3.6,2.59),6.98,4.82,.16,"0B1831")
	b(m,"Drive",F(0,-.6,0),7.6,1.55,4.6,white,nil,true)
	b(m,"Disk",F(1.28,-.53,2.31),3.6,.35,.12,ink)
	b(m,"Light",F(-2.5,-.53,2.31),.57,.55,.12,"76FF29",lit)
	for i=1,4 do b(m,"Vent",F(4.01,4.8,i*.52-1.5),.08,2.2,.25,"756C6B") end
	if face then
		pixels(m,F(0,3.6,2.72),.44,{"..M.......MM.","..M......M...","..M.......MM.",".............","PP...M..M..PP","......MM....."},{M=mint,P=pink})
	else
		pixels(m,F(-1.7,3.95,2.72),.37,{"..GGG..",".GWWWG.","GWGGGGY","GWGWGGY","GGGWGGY","YGGGGGY",".YGGGY.","..YYY.."},{G="FFBB00",W="FFF5AC",Y="F58512"})
		for i=1,4 do
			b(m,"Graph",F(-.1+i*.74,1.86+i*.43,2.72),.47,i*.86,.1,if i==4 then "B6FF5D" else mint,lit)
		end
	end
	return m
end

local station=group(plot,"Dashboard",F(0,0,-9))
b(station,"Stand",F(0,.75,0),14,1.5,6,navy,nil,true)
b(station,"Lip",F(0,1.45,0),14.1,.2,6.1,"77ACFF")
for _,sign in {-1,1} do
	b(station,"Lamp",F(5.95*sign,.8,3.03),.65,.65,.15,gold,lit)
end
crt(station,F(0,2.94,0),"Monitor")
local keys=group(station,"Keys",F(0,1.57,3.55)*A(.18,0,0))
b(keys,"Plate",F(),6,.42,2.5,"E3CDA0")
for j=1,3 do for i=1,10 do
	b(keys,"Key",F((i-5.5)*.55,.29,(j-2)*.62),.49,.22,.48,if i==10 then pink else white)
end end

local function ram(parent,pose,scale)
	local m=group(parent,"RAM",pose)
	b(m,"PCB",F(),2.9,7,.55,"058364")
	for i=1,4 do
		b(m,"Chip",F(0,i*1.37-3.1,.3),2.02,1.02,.35,ink)
		b(m,"Pin",F((i-2.5)*.6,-3.35,.3),.41,.75,.2,gold)
	end
	m:ScaleTo(scale)
end
local function cap(parent,pose,scale)
	local m=group(parent,"Capacitor",pose)
	for _,t in {{1.5,3,1,"2558DD"},{3.05,.2,.97,"C4ECFF"},{.25,.25,1.02,ink}} do
		disc(m,F(0,t[1],0)*A(pi/2,0,0),t[3],t[2],t[4])
	end
	b(m,"Stripe",F(0,1.68,1),.26,2.59,.05,"75BEFF")
	m:ScaleTo(scale)
end
ram(station,F(5.2,4.12,0)*A(0,-.22,-.22),.79)
cap(station,F(-5.23,1.55,-.7),1.19)
cap(station,F(-5.62,1.55,1.16),.79)
for _,s in {-1,1} do
	for _,z in {-5,5} do
		b(plot,"Rail",F(s*22,.68,z),.55,.32,9,white)
		b(plot,"Rail",F(s*22,1.32,z),.55,.32,9,gold)
	end
	for _,z in {-10,10} do
		b(plot,"Rail",F(s*14,.68,z),15,.32,.55,white)
		b(plot,"Rail",F(s*14,1.32,z),15,.32,.55,gold)
		K.LED(plot,F(s*6,0,z))
	end
	for i=1,4 do
		b(plot,"Contact",F((i-.5)*s*1.34,.03,11),.96,.08,2.7,gold)
	end
end
b(plot,"Underside",F(0,-2.42,0),48,2.85,24,navy,nil,true)
b(plot,"Perimeter",F(0,-1.17,0),48.2,.26,24.2,cyan,lit)

local function card(parent,pose)
	local m=group(parent,"GPU",pose)
	b(m,"PCB",F(),5,2.28,.38,"07694C")
	b(m,"Bracket",F(-2.6,0,0),.26,2.85,1.15,"D8EBFF")
	b(m,"Housing",F(0,0,.32),4.82,2.17,.47,"162141")
	for i=1,13 do
		b(m,"Gold",F((i-7)*.28,-1.29,0),.21,.37,.21,gold)
	end
	for j=-1,1,2 do
		for i=1,3 do b(m,"Rib",F(j*(1.09+.33*i),0,.58)*A(0,0,-.16),.16,1.56,.12,"415787") end
	end
	b(m,"Tape",F(1.68,0,.75)*A(0,0,.32),.59,2.45,.15,"087BFF")
	disc(m,F(0,0,.62),1.1,.21,"96EDFF")
	disc(m,F(0,0,.76),1,.16,ink)
	for i=1,8 do b(m,"Blade",A(0,0,pi*i/4)*F(0,.56,.86)*A(0,0,-.46),.3,.75,.11,"7C99BE") end
	disc(m,F(0,0,.98),.33,.16,cyan,lit)
	return m
end
local podium=group(plot,"CardStand",F(17,0,-5.8)*A(0,-.56,0))
b(podium,"Foot",F(0,.65,0),6.7,1.3,4,ink,nil,true)
b(podium,"Line",F(0,1.32,0),6.74,.14,4.1,cyan,lit)
b(podium,"Base",F(0,1.64,0),6.3,.52,3.6,navy)
card(podium,F(0,3.94,0)*A(-.17,0,.1))
local pc=group(plot,"PC",F(-16,0,-6)*A(0,.52,0))
b(pc,"Desk",F(0,2.57,0),9,.46,3.9,"F3C16F",nil,true)
for _,s in {-1,1} do b(pc,"Leg",F(s*3.65,1.18,0),.56,2.4,3.59,navy,nil,true) end
crt(pc,pc.WorldPivot*F(-1,3.49,-.25),"Screen",true):ScaleTo(.49)
b(pc,"Tower",F(1.95,4.24,0),1.57,2.89,2.65,white,nil,true)
b(pc,"Drive",F(1.95,5.18,1.34),1.24,.22,.08,ink)
b(pc,"Button",F(1.95,3.52,1.34),.32,.32,.08,mint,lit)
b(pc,"Potato",F(3.6,3.35,.7)*A(.12,.3,.23),1.64,1.22,1.4,"CC8145").Shape=Enum.PartType.Ball
for i=1,3 do b(pc,"Spot",F(3.14+i*.23,3.15+i%2*.31,1.34),.14,.16,.1,"864821") end
for _,s in {-1,1} do
	local col=if s==1 then pink else ink
	wire(pc,V(1.9+s*.28,5.63,0),V(2.94+s*.34,6,.42),.095,col)
	wire(pc,V(2.94+s*.34,6,.42),V(3.52+s*.26,3.79,.85),.095,col)
end
b(pc,"Keyboard",F(-1,2.9,1.36),3,.23,.9,"C0A987").TopSurface=Enum.SurfaceType.Studs
local seat=Instance.new("Seat")
seat.Name,seat.Anchored,seat.Size="Seat",true,V(2.5,.46,2.35)
seat.Color=C("2656B8")
seat.CFrame=pc.WorldPivot*F(-1,1.67,3.63)
seat.Parent=pc
b(pc,"Stem",F(-1,.78,3.63),.56,1.54,.56,ink)
b(pc,"Back",F(-1,2.45,4.74),2.62,2.6,.48,navy)
b(pc,"BackTrim",F(-1,3.77,4.74),2.65,.34,.52,cyan)
b(pc,"Foot",F(-1,.19,3.63),2.63,.36,2.39,ink)

-- Keep a single editable starter plot. Runtime plots reuse this geometry.
plot:PivotTo(F(0,4,40))
plot.ModelStreamingMode=Enum.ModelStreamingMode.Atomic
assert(not workspace:FindFirstChild("NeuroGarden"))
local world=group(workspace,"NeuroGarden",F())
plot.Parent=world
local lawn=K.Floor(world,F(0,3.91,40),112,80,"Meadow",8)
b(lawn,"Board",F(0,-2.6,0),112,3.15,80,"148957",nil,true)
local scenery=group(nil,"Scenery",F(0,4,40))
local rainbow={"FF4C64","FF8817","FFE724","5DEC32","00CAFC","4B6EFF","9F43EE"}
for k,color in rainbow do
	local radius=18-k*1.1
	for n=1,18 do
		local angle=pi*(n-.5)/18
		local pose=F(9,0,-24)*A(0,.1,angle)*F(radius,0,0)
		b(scenery,"Ribbon",pose,1.13,2*(radius+.57)*math.tan(pi/36),2.35,color).TopSurface=Enum.SurfaceType.Studs
	end
end
for _,s in {-1,1} do
	for i=0,4 do
		local x,z=s*(29+i%2*4),-31+i*15
		local h=({13,7,3,5,10})[i+1]
		b(scenery,"Block",F(x,h/2-1,z),8,h,12,if i%2==0 then "068373" else "12AE67",nil,true).FrontSurface=Enum.SurfaceType.Studs
		b(scenery,"Turf",F(x,h-1,z),8.2,1.4,12.2,"8DE926",nil,true).TopSurface=Enum.SurfaceType.Studs
		if i%2==0 then ram(scenery,F(x,h+3,z)*A(0,-s*.39,s*.09),1.54)
		else cap(scenery,F(x,h-.3,z),1.51) end
		cap(scenery,F(x-4*s,-.15,z+5),1.34)
		cap(scenery,F(x-6*s,-.15,z+6),.87)
	end
	local boss=crt(scenery,F(s*21,9,-23)*A(0,-s*.42,-s*.09),"Buddy",true)
	boss:ScaleTo(if s==-1 then 1.8 else 1.25)
	for i=1,4 do
		b(scenery,"CPU",F(s*21,i*1.86,-23),10,1.75,8,if i%2==1 then "055F5E" else "10955A",nil,true)
	end
	for i=1,4 do
		b(scenery,"Cable",F(s*(21+i*1.99),9+i*1.48,-23),2.4,2.4,2.4,white)
	end
	for i=-1,1 do b(scenery,"Fingers",F(s*(29+i*1.41),16.2,-23),1.2,2.18,1.3,white) end
end
scenery.Parent=world
do
local world=workspace.NeuroGarden
local g=world.Garden
for _,m in g.Dashboard:GetChildren() do
	if m:IsA("Model") then m:PivotTo(m:GetPivot()+Vector3.new(0,0,-9)) end
end
local gpu=g.CardStand.GPU
gpu:PivotTo(g.CardStand:GetPivot()*g:GetPivot():ToObjectSpace(gpu:GetPivot()))
local sc=world.Scenery
for _,m in sc:GetChildren() do
	if m:IsA("Model") then m:PivotTo(sc:GetPivot()*m:GetPivot()) end
end
end

