-- Edit command for NeuroGarden v34. Keep the existing floor, cliff collision,
-- city lights and distant terminus. Only the old desktop panels go into storage.
local world=workspace.NeuroGarden
assert(not world:FindFirstChild('LaserBus'),'Laser Bus already built')
local F,A,V,C=CFrame.new,CFrame.Angles,Vector3.new,Color3.fromHex
local B=require(game.ServerStorage.Balance)
local P=require(game.ReplicatedStorage.Protocol:Clone())
local sector=B.zones[4]
local first,last=P.trackLength(sector.start),P.trackLength(sector.stop)
local span,mid=last-first,(first+last)/2
assert(first==328 and last==440,'Check v34 tile edges before rebuilding')
local group=Instance.new('Model') group.Name='LaserBus' group.WorldPivot=F(0,-22,-mid)
local archive=Instance.new('Folder') archive.Name='PreLaserPanels'
local function block(name,cf,x,y,z,color,lit)
	local p=Instance.new('Part')
	p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false
	p.Name=name p.Size=V(x,y,z) p.CFrame=cf p.Color=C(color)
	p.Material=lit and Enum.Material.Neon or Enum.Material.SmoothPlastic
	p.CastShadow=not lit and y>1
	p.Parent=group
	return p
end
local graphite,trim,red,hot,gold='252039','493048','DF263D','FF4735','FFB525'
-- Widen the top of the opening for the chase camera. The two outer housings
-- carry the beam; the centre stays empty even during close-up reveals.
local function gate(at,top)
	local function strut(a,b,w,d,color,lit,offset)
		local delta=b-a
		local cf=F((a+b)*.5+V(0,delta.X==0 and -1 or 0,offset))*A(0,0,math.atan2(delta.Y,delta.X))
		block('Jumper',cf,delta.Magnitude-(delta.X==0 and 2 or 4.3)+d*.08,w,d,color,lit)
	end
	for _,s in {-1,1} do
		local x=s*22
		local foot=F(x,-18,-at)
		block('Foot',foot,8,8,8,graphite)
		block('Bumper',foot*F(0,1.3,0),8.2,1.4,8.2,gold)
		block('Casing',foot*F(0,4.7,0),6,1.4,6,red)
		local line={V(x,-13,-at),V(x,top-11,-at),V(s*11,top,-at),V(0,top,-at)}
		for i=1,3 do
			local a,b=line[i],line[i+1]
			strut(a,b,4.1,4,graphite,false,0)
			strut(a,b,3.2,4.26,red,false,0)
			strut(a,b,.65,.25,hot,true,2.2)
		end
		for j=1,2 do
			local cf=F(line[j+1])*A(0,0,math.pi/4)
			block('Socket',cf,5,5,5,graphite)
			block('Contact',cf,3.75,3.75,5.25,gold)
			block('Diode',cf,2.5,2.5,5.44,'FFF6A1',true)
		end
		-- Ringed emitter, viewed down the length of the beam.
		local aim=F(x,1,-at)
		for j,tone in {graphite,'DA2542',trim,'FF6A23','FFF6AA'} do
			local d=10.4-1.6*j
			local ring=block('Lens',aim*A(0,math.pi/2,0),5+j*.65,d,d,tone,j>=4)
			ring.Shape=Enum.PartType.Cylinder
		end
		for j=0,3 do
			block('Vent',F(x,-11+j*1.35,-at+2.35)*A(0,0,s*.28),3.7,.64,.38,graphite)
		end
	end
	local badge=F(0,top,-at+2.3)*A(0,0,math.pi/4)
	block('Relay',badge,6,6,1.2,graphite)
	block('Relay',badge,4.85,4.85,1.36,'FF8326')
	block('Relay',badge,3.55,3.55,1.54,'FFF3BC',true)
end
for _,s in {-1,1} do
	local x=s*P.LaserRailX
	block('Track',F(x,-21.91,-mid),1.85,.38,span-.1,graphite)
	block('Filament',F(x,-21.67,-mid),.36,.1,span,'FF6F48',true)
	block('Beam',F(s*22,1,-mid),.46,.46,span-19,'FF613C',true)
	block('Halo',F(s*22,1,-mid),1.1,1.1,span-20,'FF2831',true).Transparency=.78
	for j=0,13 do
		local z=-first-4-j*8
		block('Pin',F(x+s*1.92,-21.9,z),1.95,.18,2.4,gold)
		block('Inset',F(x+s*2.39,-21.76,z),.62,.12,1.32,'FFDA77')
		block('Chevron',F(s*6.86,-21.88,z)*A(0,-s*.64,0),2.88,.18,.61,'FFE492',j%3==0)
	end
	-- Alternating fins on the final bank replace the receding towers.
	for j=1,5 do
		local h=30+math.sin(j*.88)*9
		local cf=F(39*s,-22,-390-j*9)
		block('Fin',cf*F(0,h/2-.38,0),8,h+.76,6.8,trim)
		block('HeatSink',cf*F(0,h,0),8.6,2.2,7.3,red)
		block('Ribbon',cf*F(-s*4.06,h*.56,0),.21,h*.68,2.46,j%2==1 and hot or gold,true)
		for k=1,3 do block('Fuse',cf*F(0,h-k*3,3.45),5.4,.7,.21,gold,true) end
	end
end
gate(first+10,31) gate(mid,25) gate(last-10,19)
block('Entry',F(0,-21.94,-first),95.8,.07,.63,'FFF4E2',true)
local colors={
	b362ff='F54A52',aa56f1='E83C4B',['6651a4']='86243E',['7951bb']='982743',
	['7650bc']='A42D43',['6b4dab']='B13346',cb54ea='F93946',eba4ff='FF7546',
	['241f60']='391F36',['261856']='552440',['633ade']='BC2545',
	['4ae9ff']='FFB532',ff3dba='FF463E',['40187c']='502136',['491e89']='961931',
	ffafff='FFE8A4',ff6fe3='FFAE48',
}
local old={Window=true,Titlebar=true,Bits=true,Dot=true}
local changed=0
for _,m in {world.Valley_2,world.Valley_3,world.Valley_4,world.Festival.WestCity,world.Festival.EastCity,world.Festival.PaceMarkers,world.SkyCircuit} do
	local saved=Instance.new('Folder') saved.Name=m.Name
	for _,p in m:GetChildren() do
		if not p:IsA('BasePart') or -p.Position.Z<first or -p.Position.Z>=last then continue end
		if old[p.Name] then p.Parent=saved continue end
		local tint=colors[p.Color:ToHex():lower()]
		if tint then p.Color=C(tint) changed+=1 end
	end
	if #saved:GetChildren()>0 then saved.Parent=archive end
end
archive.Parent=game.ServerStorage
group.Parent=world
return {parts=#group:GetChildren(),tinted=changed,stored=#archive:GetDescendants()}
