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

assert(not scene:FindFirstChild("Horizon"))
local backdrop=group("Horizon",F())
for i=1,27 do
	local a=2*math.pi*i/27
	local x,z=440*math.cos(a),440*math.sin(a)
	local h=r:NextInteger(50,108)
	for j=-1,1 do
		local cloud=block(backdrop,"Cloud",F(x+j*23,h-math.abs(j)*6,z+r:NextNumber(-7,7)),33,19-8*math.abs(j),19,"F4FFFF",false,true)
		cloud.CastShadow=false
	end
end
for i=-5,5 do
	local x,z=i*56+14,r:NextNumber(212,310)
	local h=r:NextInteger(1,20)
	block(backdrop,"DistantIsland",F(x,h-35,z),44,68,49,"A76F44")
	block(backdrop,"Field",F(x,h,z),46,4,50,"6AC826")
	tree(backdrop,x,h+2,z,1.8,i%2==0)
	tree(backdrop,x+11,h+2,z-9,1.17,i%3==0)
end
for _,s in {-1,1} do
	for i=0,4 do
		local z=13+i*32
		local x=s*(255+r:NextNumber(1,18))
		block(backdrop,"Islet",F(x,-28,z),26,46,28,"A76F44")
		block(backdrop,"Leaf",F(x,-4,z),27,3,29,"78D32A")
		tree(backdrop,x,-3,z,1.62,i%2==0)
	end
	for i=0,10 do
		local x=s*(55+15*i)
		for j=1,4 do flower(backdrop,x+j,4,r:NextNumber(13,17),({"FFF7BF","FF566D","B996FF","FFFFFF"})[j]) end
	end
end
backdrop.Parent=scene
return #backdrop:GetChildren()
