-- One-time Edit build on top of LaserBus. The next extension can move the
-- complete terminus (including the flywheel and skyline) as a single model.
local world=workspace.NeuroGarden
local terminal=world.SkyCircuit.Terminus
local wall=world.Grid.Sunset
assert(world:FindFirstChild('LaserBus') and not world:FindFirstChild('CopperForge'))
assert(math.abs(terminal:GetPivot().Z+515.7)<.1,'Review moved terminus before building')
local P=require(game.ReplicatedStorage.Protocol:Clone())
local zone=require(game.ServerStorage.Balance).zones[5]
local first,last=P.trackLength(zone.start),P.trackLength(zone.stop)
assert(first==440 and last==568,'Check end of Valley_5')
local F,A,V,C=CFrame.new,CFrame.Angles,Vector3.new,Color3.fromHex
local pi=math.pi
local forge=Instance.new('Model') forge.Name='CopperForge' forge.WorldPivot=F(0,-22,-504)
local wheel=Instance.new('Model') wheel.Name='Flywheel' wheel.WorldPivot=F(0,12,-607)
local archive=Instance.new('Folder') archive.Name='PreForgePanels'
local steel,iron,oxide='174752','252539','0B908D'
local copper,bronze,gold,heat='EF7423','A8421C','FFBF4D','FFAC23'
local function part(n,f,x,y,z,c,lit)
	local p=Instance.new('Part')
	p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false
	p.Name=n p.CFrame=f p.Size=V(x,y,z) p.Color=C(c)
	p.Material=lit and Enum.Material.Neon or Enum.Material.SmoothPlastic
	p.CastShadow=not lit and y>2
	p.Parent=forge
	return p
end
local function disc(n,f,length,d,c,lit)
	local p=part(n,f,length,d,d,c,lit)
	p.Shape=Enum.PartType.Cylinder
	return p
end
local function stack(s,at,height)
	local axis=F(s*43,-22,-at)*A(0,0,pi/2)
	disc('Chimney',axis*F(height/2,0,0),height,8,steel)
	for j=1,3 do disc('Collar',axis*F(height-6*j,0,0),1.85,8.48,j==2 and gold or copper) end
	disc('Lip',axis*F(height,0,0),2.4,10,iron)
	local cap=disc('Hearth',axis*F(height+1.25,0,0),.32,8.6,heat,true)
	local steam=Instance.new('ParticleEmitter')
	steam.Texture='rbxasset://textures/particles/smoke_main.dds'
	steam.Color=ColorSequence.new(C('FFD58C'),C('FFF9D7'))
	steam.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.35),NumberSequenceKeypoint.new(1,1)})
	steam.Size=NumberSequence.new(7,15) steam.EmissionDirection=Enum.NormalId.Right
	steam.Lifetime=NumberRange.new(2.2,3) steam.Rate=4 steam.Speed=NumberRange.new(6,9)
	steam.Acceleration=V(-3,0,-1) steam.RotSpeed=NumberRange.new(-26,26) steam.Parent=cap
end
local function spool(s,at,turns)
	local foot=F(32*s,-22,-at)
	local axis=foot*A(0,0,pi/2)
	local height=turns*3.5
	part('Anvil',foot*F(0,2.4,0),21,5,21,iron)
	part('Patina',foot*F(0,4.7,0),19,1.3,19,oxide)
	disc('Spindle',axis*F(7+height/2,0,0),height+2,14,bronze)
	for j=1,turns do
		local ring=axis*F(5.25+3.5*j,0,0)
		disc('Winding',ring,3.16,17.2,copper)
		disc('Reflection',ring*F(.97,0,0),.73,17.42,gold)
		disc('Glow',ring*F(-1.68,0,0),.25,16.9,heat,true)
	end
	for _,h in {6.1,height+8} do
		disc('Bobbin',axis*F(h,0,0),2.4,22,steel)
		disc('Trim',axis*F(h,0,0),.72,22.26,oxide)
	end
	disc('Cap',axis*F(height+10,0,0),2.45,12,iron)
	disc('Post',axis*F(height+12,0,0),2.85,7.3,gold)
	disc('SparkGap',axis*F(height+13.5,0,0),.66,6.65,'FFF59B',true)
end
-- The copper bus bends outwards at every coil. Its corner studs flash in
-- sequence in FlightShot, not on the server or in other players' gardens.
for _,s in {-1,1} do
	for j,h in {6,10,7,9} do
		local at=first+16+32*(j-1)
		spool(s,at,h)
		if j<4 then stack(s,at+16,({48,61,44})[j]) end
		local f=F(s*16,-21.89,-at)
		part('Feed',f,10,.37,1.96,bronze)
		part('Current',f*F(0,.21,0),10.18,.16,.48,heat,true)
		local pin=f*F(5*s,0,0)*A(0,0,pi/2)
		disc('Socket',pin,1.42,5.2,iron)
		disc('Rivet',pin*F(1,0,0),1.1,3.7,gold)
		disc('SparkPlug',pin*F(1.63,0,0),.27,2.34,'FFF6A3',true)
		for _,k in {-1,1} do
			part('Bend',f*F(-6*s,0,3*k)*A(0,-s*k*pi/4,0),8.56,.34,1.94,copper)
			part('BendLight',f*F(-6*s,.23,3*k)*A(0,-s*k*pi/4,0),8.6,.15,.4,gold)
			part('Rail',f*F(-9*s,.04,11*k),1.94,.35,9.95,copper)
			part('RailLight',f*F(-9*s,.27,11*k),.49,.14,9.77,gold)
			local corner=f*F(-9*s,0,6*k)*A(0,0,pi/2)
			disc('Nut',corner,.92,3.38,iron)
			disc('Stud',corner*F(.58,0,0),.52,2.5,gold)
		end
	end
	for j=1,16 do
		local f=F(s*15.25,-21.81,-first-8*j+4)
		part('Tread',f,4.9,.37,4.8,steel)
		part('Warning',f*F(0,.24,0)*A(0,-s*.59,0),1.36,.18,4.39,gold)
	end
end
-- Surround the old end ring with chunky gear teeth and a cast anvil emblem.
local hub=wheel.WorldPivot
-- Apron under the wheel covers the skyline gap beyond the end of the board.
part('Apron',F(0,-24.3,-606),156,4.2,43.9,steel).Parent=wheel
for i=1,5 do
	part('MoltenSeam',F(0,-22.12,-582-4*i),96,.13,1.43,heat,true).Parent=wheel
end
for i=1,18 do
	local a=hub*A(0,0,i*pi/9)
	part('Tooth',a*F(0,26,0),5.29,8,5.7,steel).Parent=wheel
	disc('Bolt',a*F(0,24,3.64)*A(0,pi/2,0),1.6,2.18,gold).Parent=wheel
end
for i,c in {iron,copper,bronze,'FF8A29'} do
	disc('Crucible',hub*F(0,0,-4+i*.44)*A(0,pi/2,0),4,({46,41,38,34})[i],c,i==4).Parent=wheel
end
for i,r in {{0,-7,20,3},{0,-4.5,15,2},{0,-1.25,10,4.5},{0,2,16,1.98},{0,5,20,4},{-12,6,4,2},{-11.5,4,3,2}} do
	part('AnvilMark',hub*F(r[1],r[2],2),r[3],r[4],2.2+.06*i,iron).Parent=wheel
end
-- Steam outlets and brass collars on each feed, framing the sparks.
for _,s in {-1,1} do
	for j=0,3 do
		local z=-first-16-j*32
		local base=F(s*20,-18.82,z)
		disc('Elbow',base,6.43,3.8,bronze)
		disc('Coupling',base*F(-s*2.7,0,0),1.25,4.48,steel)
		disc('Tip',base*F(-s*3.4,0,0),.48,3.35,gold)
		disc('Core',base*F(-s*3.71,0,0),.26,2.4,'FFAE45',true)
	end
end
local colors={b362ff='E4823C',aa56f1='EB904D',['6651a4']='2C374B',['7951bb']='27485A',
	['7650bc']='224456',['6b4dab']='315D69',cb54ea='108885',eba4ff='42C6B3',
	['302463']=steel,ff75ee='FF982B',['76eaff']='FFDB58',['49ccff']=oxide,
	['6455c7']=steel,['393b8b']=iron,ff7ce8='FF8F26',['9b9dff']=gold}
local old={Window=true,Titlebar=true,Bits=true,Dot=true}
for _,m in {world.Valley_4,world.Valley_5,terminal} do
	local saved=Instance.new('Folder') saved.Name=m.Name
	for _,p in m:GetChildren() do
		if not p:IsA('BasePart') or -p.Position.Z<first then continue end
		local key=p.Color:ToHex():lower()
		if old[p.Name] or key=='fb98ff' then p.Parent=saved continue end
		if colors[key] then p.Color=C(colors[key]) end
	end
	if #saved:GetChildren()>0 then saved.Parent=archive end
end
archive.Parent=game.ServerStorage
terminal:PivotTo(terminal:GetPivot()-V(0,0,112))
wheel.Parent=terminal
-- Keep the physical stop, not the opaque pink wall that used to hide the ring.
wall.Transparency=1 wall.CastShadow=false
forge.Parent=world
return {parts=#forge:GetDescendants()+#wheel:GetChildren(),stored=#archive:GetDescendants()}
