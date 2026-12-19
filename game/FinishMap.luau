local w=workspace.NeuroGarden
assert(w:GetAttribute("CleanEdges") and not w:GetAttribute("Porch"))
local V,F,C=Vector3.new,CFrame.new,Color3.fromHex
for _,p in w:GetDescendants() do
	if not p:IsA("BasePart") then continue end
	local n=p.Name
	if n=="Foam" then p.Size-=V(0,0,.09)
	elseif n=="Leaves" and (p.Position-V(-224,16.3,126)).Magnitude<.04 then p.Position+=V(0,.15,0)
	elseif n=="Petals" and p.Size.X>1 and p.Parent.Name=="Horizon" then p.Size=V(.94,p.Size.Y,p.Size.Z)
	elseif n=="Coolant" then p.Size-=V(0,.08,0) p.Position-=V(0,.04,0)
	elseif n=="Bark" and p.Parent.Name=="Launch" then p.Size+=V(.07,0,0) end
end
local function porch(g)
	local origin=g:GetPivot()
	local y=g.Yard
	g.PC:PivotTo(origin*F(-30,.18,42))
	for _,p in g.PC:GetChildren() do
		if p.Name=="Stem" then p.Size-=V(0,.14,0) p.Position+=V(0,.07,0) end
	end
	local function brick(name,x,h,z,a,b,d,color)
		local p=Instance.new("Part")
		p.Name=name p.Anchored=true p.CanCollide=false p.CanTouch=false
		p.Size=V(a,b,d) p.CFrame=origin*F(x,h,z) p.Color=C(color)
		p.TopSurface=Enum.SurfaceType.Smooth p.BottomSurface=Enum.SurfaceType.Smooth
		p.Parent=y return p
	end
	brick("DeskBorder",-30,.06,43,14,.12,10,"88522D")
	brick("Deck",-30,.15,43,13.62,.06,9.62,"F3BD72").TopSurface=Enum.SurfaceType.Studs
	for _,p in y:GetChildren() do
		if p.Name=="Signpost" or p.Name=="Frame" then p:Destroy() end
	end
	for _,s in {-1,1} do
		local x=s*15
		local a,b=s<0 and "225198" or "11715C",s<0 and "13356A" or "0B473F"
		for _,j in {-1,1} do
			brick("Upright",x+5.3*j,2.5,35.3,.76,5,.72,"9D512C")
			brick("Boot",x+5.3*j,.4,35.3,1.12,.8,1,"663724")
		end
		brick("Frame",x,6.2,35.22,14.8,6.36,.94,"683421")
		brick("Trim",x,6.23,35.76,14.32,5.87,.25,"FFC46C")
		brick("Face",x,6.23,35.94,13.87,5.46,.18,b)
		brick("Cap",x,9.37,35.27,15.1,.38,1.35,"E59946")
		for _,j in {-1,1} do
			for _,k in {-1,1} do
				brick("Rivet",x+j*6.63,6.23+k*2.44,36.05,.27,.27,.16,"FFDE80")
			end
		end
		local function label(id,h,height,color,fg)
			local p=y[id]
			p.Size=V(12.82,height,.14) p.CFrame=origin*F(x,h,36.065)
			p.Color=C(color) p.TopSurface=Enum.SurfaceType.Smooth p.BottomSurface=Enum.SurfaceType.Smooth
			local f=p.Print
			f.CanvasSize=Vector2.new(641,math.round(height*50))
			local t=f.Value
			t.TextColor3=C(fg) t.Font=Enum.Font.GothamBlack
			t:FindFirstChildOfClass("UIStroke").Thickness=5
			t:FindFirstChildOfClass("UIStroke").Color=C("06132F")
		end
		label(s<0 and "Owner" or "Upgrade",7.39,2.65,a,"FFFFFF")
		label(s<0 and "Rate" or "Price",4.9,2.02,b,s<0 and "73F8FF" or "FFE552")
	end
end
for _,g in w:GetChildren() do if g:FindFirstChild("PC") and g:FindFirstChild("Yard") then porch(g) end end
porch(game.ServerStorage.EmptyYard)
w:SetAttribute("Porch",true)
return w.Garden.PC:GetPivot()
