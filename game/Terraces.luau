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

assert(not scene:FindFirstChild("Meadow"))
local meadow=group("Meadow",F(0,4,0))
for i=0,5 do
	local valley=scene["Valley_"..i]
	for _,v in valley:GetChildren() do
		local p=v.Position
		if p.Z < -56 then
			if v.Name=="Cascade" and p.Y>0 then v.Size+=V(0,26,0) v.Position-=V(0,13,0) end
			v.Position-=V(0,0,96)
		elseif p.Z< -8 then
			for j=1,2 do
				local t=v:Clone() t.Position-=V(0,0,48*j)
				if t.Name=="Upper turf" or t.Name=="Upper bank" or t.Name=="Clay" or t.Name=="Grass" or t.Name=="Undercut" or t.Name=="Fringe" or t.Name=="Measure" then t.Parent=meadow end
			end
		end
	end
end
scene.Grid:PivotTo(F(0,-22,-584))
for _,s in {-1,1} do
	for i=1,6 do
		local z=-48-16*i
		tree(meadow,55*s,25,z,r:NextNumber(.76,1.37),i%2==1)
		tree(meadow,72*s,33,z,r:NextNumber(.8,1.4),i%3==1)
		if i%2==0 then tree(meadow,40*s,-26,z,.88,i%4==2) end
		scatter(meadow,s*39,-26,z+4)
		block(meadow,"Ledge",F(43*s,2,z),10,3.98,16,"A56B43")
		block(meadow,"Turf",F(43*s,4,z),10,2,16,"74DF21")
		tree(meadow,43*s,5,z,r:NextNumber(.56,1),i%2==1)
	end
	for i=1,3 do
		local z=-16*i
		block(meadow,"Ledge",F(43*s,2,z),10,3.98,16,"AE7145")
		block(meadow,"Turf",F(43*s,4,z),10,2,16,"74DF21")
		scatter(meadow,42*s,5,z+3)
		if i>1 then tree(meadow,44*s,5,z,.86,i==2) end
	end
end
meadow.Parent=scene
return #meadow:GetChildren()
