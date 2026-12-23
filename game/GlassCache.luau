-- One-time Edit build after CopperForge. Keep the 16-stud runout beyond
-- the final landing so the reveal camera can still turn around the prize.
local world=workspace.NeuroGarden
local terminal=world.SkyCircuit.Terminus
local wall=world.Grid.Sunset
local wheel=terminal.Flywheel
local P=require(game.ReplicatedStorage.Protocol:Clone())
local zone=require(game.ServerStorage.Balance).zones[6]
local first,last=P.trackLength(zone.start),P.trackLength(zone.stop)
local length=last-first
assert(world:FindFirstChild('CopperForge') and not world:FindFirstChild('GlassCache'))
assert(first==568 and length==144 and math.abs(terminal:GetPivot().Z+627.7)<.1 and wall.Position.Z==-586)
local F,A,V,C=CFrame.new,CFrame.Angles,Vector3.new,Color3.fromHex
local pi=math.pi
local cache=Instance.new('Model') cache.Name='GlassCache' cache.WorldPivot=F(0,-22,-first-length/2)
local lens=Instance.new('Model') lens.Name='PrismLens' lens.WorldPivot=F(0,12,-last-39)
local archive=Instance.new('Folder') archive.Name='PreCacheFinish'
local midnight,indigo,azure,ice,white='172554','423797','148AF7','49EAFF','DBFFFF'
local colors={e4823c='569DEE',eb904d='67B1F8',['224456']='2453A1',['315d69']='2F63AE',
 ['2c374b']='4065CA',['27485a']='3055AA',['108885']='2DADFF',['42c6b3']='82F9FF',
 ff8f26='AA66FF',['0b908d']=azure,ffbf4d=ice,['174752']=indigo,ffdb58=white,ff982b=ice,['252539']=midnight}
local function part(n,f,x,y,z,c,style)
 local p=Instance.new('Part') p.Name=n p.CFrame=f p.Size=V(x,y,z) p.Color=C(c)
 p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false p.CastShadow=false
 p.Material=style or Enum.Material.SmoothPlastic
 if style==Enum.Material.Glass then p.Transparency=.23 p.Reflectance=.1 end
 p.Parent=cache return p
end
local neon,glass=Enum.Material.Neon,Enum.Material.Glass
-- Copy the last complete tile, including both banks and their collision.
local tail={}
for _,p in world.Valley_5:GetChildren() do
 if p:IsA('BasePart') and -p.Position.Z>=first then table.insert(tail,p) end
end
assert(#tail==63,'Review Valley_5 tail')
for j=1,length/16 do
 for _,p in tail do
  if p.Name=='Measure' and j%2==1 then continue end
  local tile=p:Clone() tile.Position-=V(0,0,16*j)
  local color=colors[p.Color:ToHex():lower()]
  if color then tile.Color=C(color) end
  tile.Parent=cache
 end
end
-- Slender glass ribs grow in mirrored fans. Faceted crowns point towards
-- the lane but leave the centre open even on the longest throw.
local function rib(base,h,w,tone)
 part('Rib',base*F(0,h/2,0),w,h,5.6,tone,glass)
 part('Spine',base*F(0,h*.5,-2.83),w*.74,h,.34,azure)
 for _,s in {-1,1} do
  part('Edge',base*F(s*w*.49,h/2,2.77),.44,h,.46,ice,neon)
  local face=base*F(s*w/4,h+w/2,0)*A(0,-s*pi/2,0)
  part('Facet',face,5.6,w,w/2,s==1 and tone or white).Shape=Enum.PartType.Wedge
 end
 part('Refraction',base*F(0,h*.64,2.88)*A(0,0,.49),w*.97,2.3,.27,white,neon)
 part('Reflection',base*F(0,h*.64-2.67,2.89)*A(0,0,.49),w*.96,.79,.26,ice)
end
for _,s in {-1,1} do
 for j,h in {34,43,35,48,38,44} do
  local foot=F(s*31,-22,-first-12-24*(j-1))
  part('Socket',foot*F(0,1.66,0),27,3.54,16,midnight)
  part('Band',foot*F(0,3.56,0),26,1.54,15.2,azure)
  part('Lip',foot*F(0,4.52,0),25,.67,14.4,ice,neon)
  rib(foot*F(0,4,-3.6)*A(0,0,s*.22),h,9,j%2==0 and '7687FF' or '25CCFF')
  rib(foot*F(s*5,4,3.5)*A(0,0,-s*.2),h*.67,8,'60FAFF')
  rib(foot*F(-s*6,4,3.4)*A(0,0,s*.34),h*.46,6,'84ABFF')
 end
 for i=0,length/P.CacheStep-1 do
  local f=F(s*P.CacheRailX,-21.7,-first-(i+.5)*P.CacheStep)
  part('Cell',f,6,.68,10.8,indigo)
  part('Pane',f*F(0,.52,0),5.24,.58,10.02,ice,glass)
  part('Glint',f*F(0,.86,0)*A(0,-s*.5,0),5,.18,1.54,white,neon)
  part('Bit',f*F(0,.88,2)*A(0,-s*.5,0),4.95,.15,.65,ice)
 end
end
-- The deep blue finish ring frames a floating, split diamond.
local hub=lens.WorldPivot
local function finish(...) local p=part(...) p.Parent=lens return p end
finish('Apron',F(0,-24.3,-last-38),156,4.2,43.9,indigo)
for i,tone in {midnight,azure,ice,indigo} do
 local d=({46,41,38,35})[i]
 local p=finish('Lens',hub*F(0,0,-5+i*.67)*A(0,pi/2,0),4,d,d,tone,i==3 and neon or nil)
 p.Shape=Enum.PartType.Cylinder
end
for j=1,4 do
 local a=hub*A(0,0,j*pi/2+pi/4)
 finish('Diamond',a*F(0,10,2.4),20,1.76,1.2,white,neon)
 finish('Bevel',a*F(0,6.45,2),13.1,3.3,1.4,j%2==1 and ice or azure)
 finish('Ray',a*F(0,30,0),3.7,11,3.9,ice,neon)
end
finish('Gem',hub*F(0,0,3)*A(.21,.32,pi/4),8,8,7,'A585FF',glass)
for _,s in {-1,1} do
 for i,color in {'785CFF','2498FF','34ECFF','FDFBFF'} do
  finish('Spectrum',hub*F(s*47,8-i*5,-3)*A(0,0,s*.25),43,2.87,2,color,neon)
 end
end
-- Commit only after the new geometry is ready. Keep the old flywheel intact.
for _,p in tail do
 local color=colors[p.Color:ToHex():lower()]
 if color then p.Color=C(color) end
end
for _,p in terminal:GetChildren() do
 if p:IsA('BasePart') then
  local color=colors[p.Color:ToHex():lower()]
  if color then p.Color=C(color) end
 end
end
wheel.Parent=archive archive.Parent=game.ServerStorage
local shift=V(0,0,length)
terminal:PivotTo(terminal:GetPivot()-shift)
world.Grid:PivotTo(world.Grid:GetPivot()-shift)
lens.Parent=terminal cache.Parent=world
return {objects=#cache:GetChildren(),finish=#lens:GetChildren(),wall=wall.Position.Z}
