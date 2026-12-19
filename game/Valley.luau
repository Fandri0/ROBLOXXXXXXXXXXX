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

local line=group("Launch",F(0,4,0))
block(line,"Stripe",F(0,.025,.38),96,.12,.78,"FFFCDF",true)
block(line,"Launch",F(0,-.45,-4),96,1,8,"FFB808",true)
for _,s in {-1,1} do
	for k=1,3 do
		block(line,"Arrow",F(1.45*s,.13,4+k*4)*A(0,-s*.6,0),3.7,.13,.94,"FFF9DE")
	end
	for i=1,5 do
		local x=(i*16+40)*s
		block(line,"Wall",F(x,8,-8),16,19,16,"B0754C",true)
		block(line,"Turf",F(x,18,-8),16,3,16,"68DC18",true)
		tree(line,x,19,-7,1+i*.07,i%2==1)
		scatter(line,x-2,19,-4)
	end
end
line.Parent=scene
local function mushroom(m,x,y,z,scale)
	block(m,"Mushroom",F(x,y+scale,z),1.4*scale,2*scale,1.4*scale,"FFF0BA")
	block(m,"Cap",F(x,y+2.33*scale,z),3.9*scale,.9*scale,3.9*scale,"F74135")
	block(m,"Cap",F(x,y+3*scale,z),2.75*scale,.66*scale,2.75*scale,"FF6241")
	block(m,"Spot",F(x-.58*scale,y+3.38*scale,z),.8*scale,.16*scale,.7*scale,"FFF4AA")
end
local function bank(m,s,i,theme)
	local z=-8-16*(i-.5)
	local clay,soil,leaf,edge=unpack(({
		{"A96C48","B67B54","67D71A","81EB28"},
		{"487BAD","4C8BBC","28D5C6","8BFFEF"},
		{"6651A4","7951BB","CB54EA","EBA4FF"}
	})[theme])
	for k=0,1 do
		for t=0,2 do
			block(m,"Clay",F(s*52,4+t*8,z-4+8*k),8,8,8,(t+k)%2==0 and clay or soil,true)
		end
	end
	block(m,"Grass",F(59*s,24,z),22,3,16,leaf,true)
	for a=1,4 do
		local h=r:NextInteger(2,6)
		block(m,"Fringe",F(47.97*s,23-h*.5,z-10+4*a),.22,h,4,a%2==0 and leaf or edge)
	end
	block(m,"Upper bank",F(s*74,14,z),12,36,16,soil,true)
	block(m,"Upper turf",F(s*74,32,z),13,3,16,edge,true)
	if theme==1 then
		tree(m,s*57,25.5,z,r:NextNumber(.8,1.32),i%2==1)
		tree(m,s*74,33.5,z+4,1.3,i%3==1)
		scatter(m,s*51,25.5,z+1)
		if i%2==0 then tree(m,s*42,0,z,1,i%4==0) else mushroom(m,42*s,0,z,1.25) end
		scatter(m,39*s,0,z+4)
	elseif theme==2 then
		local x=41*s
		block(m,"Conduit",F(x,8,z),3,16,3,"E1F7FF")
		block(m,"Coolant",F(x,8,z+1.54),1.1,14,.22,"13FFFF").Material=Enum.Material.Neon
		for k=0,2 do block(m,"Collar",F(x,1+k*7,z),3.4,.8,3.4,"294D86") end
		block(m,"Pipe",F(s*46,16,z),13,3,3,"EDFCFF")
		if i%2==0 then
			for a=1,3 do
				local h=r:NextInteger(23,38)
				block(m,"Cascade",F(s*(48-a*.18),h/2,z-14+a*3),2,h,3,a==2 and "46E6FF" or "279BF7")
				block(m,"Foam",F(s*45,1,z-14+a*3),6,2.55,3.2,"DEFFFA")
			end
		else tree(m,55*s,25,z,1.25,true) end
	else
		local panel=F(42*s,r:NextInteger(9,19),z)*A(0,-s*1,math.sin(i)*.25)
		block(m,"Window",panel,15,11,.82,"302768")
		block(m,"Titlebar",panel*F(0,4.85,.44),15,1.3,.18,"FF61A9")
		for a=1,3 do block(m,"Dot",panel*F(a*1.25-7.6,4.85,.55),.86,.86,.1,"FFFCCC") end
		for a=1,6 do
			block(m,"Bits",panel*F(r:NextInteger(-6,6),r:NextInteger(-4,3),.6),r:NextInteger(1,4),.63,.14,a%2==1 and "60FEFF" or "FF6CCC").Material=Enum.Material.Neon
		end
	end
end
for chunk=0,5 do
	local m=group("Valley_"..chunk,F(0,4,0))
	for i=chunk*5+1,chunk*5+5 do
		local z=8+16*(i-.5)
		local theme=z<60 and 1 or z<140 and 2 or 3
		local palette=({{"6DDB25","80E837"},{"30D7C9","40E9DB"},{"B362FF","AA56F1"}})[theme]
		field(m,0,-z,96,16,8,palette[1],palette[2])
		if i%2==0 then block(m,"Measure",F(0,.022,8-z),96,.061,.54,"FFFEF2") end
		for _,s in {-1,1} do bank(m,s,i,theme) end
	end
	m.Parent=scene task.wait()
end
local endcap=group("Grid",F(0,4,-488))
block(endcap,"Sunset",F(0,14,-2),160,34,3,"FC9BC0",true)
endcap.Parent=scene
return #scene:GetDescendants()
