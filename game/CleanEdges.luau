local world=workspace.NeuroGarden
assert(not world:GetAttribute("CleanEdges"))
local V=Vector3.new
local function trim(p,y)
	p.Size-=V(0,y,0)
	p.Position-=V(0,y/2,0)
end
-- Tile edges in this footprint end at the garden's boundary instead of continuing underneath it.
for _,p in world.Island:GetChildren() do
	if p.Name~="Grass" then continue end
	local x,y,z=p.Position.X,p.Position.Y,p.Position.Z
	local l,r,b,t=x-5,x+5,z-5,z+5
	if t<53 or b>123 then continue end
	local function rect(x1,x2,z1,z2)
		if x2-x1<.01 or z2-z1<.01 then return end
		local q=p:Clone() q.Size=V(x2-x1,1,z2-z1)
		q.Position=V((x1+x2)/2,y,(z1+z2)/2)
		q.Parent=world.Island
	end
	local cut=false
	for k=-2,2 do
		local a,d=k*88-40,k*88+40
		if r<=a or l>=d then continue end
		if not cut then rect(l,r,b,53) rect(l,r,123,t) end
		cut=true
		rect(l,a,math.max(53,b),math.min(123,t))
		l=math.max(l,d)
	end
	if cut then
		rect(l,r,math.max(53,b),math.min(123,t))
		p:Destroy()
	end
end
local function fix(m)
	local posts={}
	for _,p in m:GetDescendants() do
		if not p:IsA("BasePart") then continue end
		local n=p.Name
		local x,y,z=p.Position.X,p.Position.Y,p.Position.Z
		local sign=math.sign(x)
		if n=="Stone" and m.Name=="Grove" then trim(p,1)
		elseif n=="Bark" then p.Size+=V(.12,0,.048)
		elseif n=="Pollen" then p.Size-=V(.055,0,.055)
		elseif n=="Top" and p.Parent.Name=="PC" and p.Size.X>10 then p.Size+=V(.13,0,.13)
		elseif n=="Stem" and p.Parent.Name=="PC" then p.Size-=V(0,0,.12)
		elseif n=="Post" and p.Parent.Name=="Yard" then
			local cf=p.Parent:GetPivot():PointToObjectSpace(p.Position)
			if math.abs(cf.X)<7 or (math.abs(cf.X)>38 and math.abs(cf.Z-34.5)<.03) then p:Destroy() end
		elseif m.Name=="Launch" then
			if n=="Wall" or n=="Turf" then
				p.Size-=V(0,0,8) p.Position+=V(0,0,4)
				if n=="Wall" then trim(p,1) end
			elseif n=="Stripe" then p.Size-=V(.16,0,0)
			elseif n~="Launch" then p.Position+=V(0,0,2) end
		elseif n=="Rim" then trim(p,.45)
		elseif n=="Clay" and y>20 then trim(p,1.5)
		elseif n=="Undercut" and y>-2 then trim(p,.5)
		elseif n=="Ledge" then trim(p,.99)
		elseif n=="Upper bank" then trim(p,1.5)
		elseif n=="Grass" and y>20 then
			p.Size-=V(2,0,0)
			p.Position-=V(sign,0,0)
		elseif n=="Fringe" then
			p.Size=V(.22,p.Size.Y-.5,4) p.Position=V(sign*47.89,y-.25,z)
		elseif n=="Pipe" then
			p.Size=V(8.5,3,3) p.Position=V(sign*43.75,y,z)
		elseif n=="Conduit" then trim(p,1.5)
		elseif n=="Coolant" then trim(p,.5)
		elseif n=="Foam" then p.Size=V(5.86,2.55,3) p.Position=V(sign*44.92,-20.72,z)
		elseif n=="Cascade" then p.Size-=V(.19,.13,0)
		elseif n=="Measure" then p.Size=V(95.8,.055,.57) p.Position=V(x,-21.968,z) end
	end
end
for _,m in world:GetChildren() do fix(m) task.wait() end
fix(game.ServerStorage.EmptyYard)
world:SetAttribute("CleanEdges",true)
return #world:GetDescendants()
