local root=workspace.NeuroGarden
local sky=Instance.new('Model') sky.Name="Skyline"
local rng=Random.new(702)
local function block(label,x,y,z,w,h,d,hex)
	local p=Instance.new("Part")
	p.Name,p.Anchored,p.CanCollide,p.CanTouch=label,true,false,false
	p.Position,p.Size,p.Color=Vector3.new(x,y,z),Vector3.new(w,h,d),Color3.fromHex(hex)
	p.Material=Enum.Material.SmoothPlastic
	p.Parent=sky
	return p
end
for i=-10,10 do
	local x=i*10
	local h=rng:NextInteger(7,20)+math.min(15,math.abs(i)*2)
	local z=rng:NextInteger(-52,-28)
	block("Far bank",x,h/2-4,z,12,h+8,22,i%2==0 and "12978D" or "12ADA3")
	block("Far turf",x,h,z,12.3,2.1,22.3,"67DD48")
	if i%2==0 then
		block("Bark",x,h+3,z,2.4,6,2.4,"984F31")
		block("Crown",x,h+8,z,8,8,8,"2EBD48")
		block("Tip",x,h+13,z,5,4,5,"80EE25")
	end
	local near=rng:NextInteger(6,11)
	block("Near bank",x,near/2-2,-10,10,near+4,18,i%2==0 and "068662" or "067A50")
	block("Turf",x,near,-10,10,1.85,18.25,"87E92D")
end
for i=-4,4 do
	local y=rng:NextInteger(33,50)
	local x=i*32
	for j=-1,1 do block("Cloud",x+j*7,y-math.abs(j)*2,-78+rng:NextInteger(-3,3),10,7-math.abs(j)*3,10,"F4FFFF").CastShadow=false end
end
sky.Parent=root
local sp=workspace.SpawnLocation
sp.CFrame=CFrame.new(0,3.3,58) sp.Neutral=true sp.Duration=0
workspace.CurrentCamera.CFrame=CFrame.lookAt(Vector3.new(0,19,73),Vector3.new(0,7.8,38))
return #sky:GetChildren()
