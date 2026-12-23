local Run=game:GetService('RunService')
local display=require(script.Parent.DisplayNames)
local protocol=require(script.Parent.Protocol)
local traceColors={'86FF8F','52F5FF','FF6CFF','FF9145','FFD145','80FBFF','FFE45C'}
local hudColors={'FFEC75','79FFFC','FFA5FC','FFB477','FFDF68','9CFFFF','FFF38A'}
local motion=require(script.Parent.ThrowMotion)
local V,F,A,C=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromHex
local sin,cos,pi=math.sin,math.cos,math.pi
local function unit(x) return math.clamp(x,0,1) end
local function out(x) return 1-(1-unit(x))^3 end
local function trail(base,width,life,shade,y,alpha)
 local a,b=Instance.new('Attachment'),Instance.new('Attachment')
 a.Position=V(-width,y,0) b.Position=V(width,y,0) a.Parent=base b.Parent=base
 local tr=Instance.new('Trail') tr.Attachment0=a tr.Attachment1=b tr.FaceCamera=true
 tr.Lifetime=life tr.LightEmission=.88 tr.Color=ColorSequence.new(C('F5FFFF'),C(shade))
 tr.Transparency=NumberSequence.new(alpha,1) tr.WidthScale=NumberSequence.new(1,.08) tr.Parent=base
end
-- Fixed trace segments switch on just ahead of the card. They belong to the
-- flight folder, not the spinning GPU, and are discarded even on Skip/respawn.
local function traces(folder,target,stages)
 local pieces={}
 for i=1,math.ceil(-target.Z/8) do
  for _,side in {-1,1} do
   local p=Instance.new('Part') p.Name='CircuitTrace'
   p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false p.CastShadow=false
   p.Size=V(.23,.08,7.72) p.Position=V(side*3.25,target.Y-1.34,4-8*i)
   p.Material=Enum.Material.Neon p.Transparency=1
   p.Color=C(traceColors[protocol.stageAt(stages,-p.Position.Z)])
   p.Parent=folder pieces[p]=p.Position.Z
  end
 end
 return function(z)
  for p,at in pieces do
   local alpha=1-unit((20-math.abs(z-at-5))/14)
   if alpha~=p.Transparency then p.Transparency=alpha end
  end
 end
end
-- One red pulse with a white head chases the GPU down each rail. Clip both
-- ends to the laser sector, including throws that land exactly on its border.
local function railPulse(folder,stages,target)
 local entry=stages[4]
 if not entry or -target.Z<=entry[1] then return end
 local finish=math.min(-target.Z,stages[5] and stages[5][1] or math.huge)
 local beams={}
 for _,side in {-1,1} do
  for i,tone in {'FF351C','FFF4A2'} do
   local p=Instance.new('Part') p.Name='LaserPulse'
   p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false p.CastShadow=false
   p.Material=Enum.Material.Neon p.Color=C(tone) p.Transparency=1 p.Parent=folder
   table.insert(beams,{p,side,i})
  end
 end
 return function(z)
  local head=math.min(-z,finish)
  for _,beam in beams do
   local p,side,layer=table.unpack(beam)
   local length=math.min(layer==1 and 18 or 6,head-entry[1])
   if length<=0 then continue end
   p.Size=V(layer==1 and .45 or .64,.23,length)
   p.Position=V(side*protocol.LaserRailX,-21.55+layer*.15,-head+length*.5)
   p.Transparency=0
  end
 end
end
-- Each pair of nozzles fires once as the card approaches its winding.
-- These are local to the throw folder and disappear on skip or respawn.
local function forgePulse(folder,stages,target)
 local entry=stages[5]
 if not entry or -target.Z<entry[1] then return end
 local finish=math.min(-target.Z,stages[6] and stages[6][1] or math.huge)
 local rows={}
 for i=0,3 do
  local at=entry[1]+16+i*32
  if at-10>finish then break end
  local row={at=at,lights={},jets={}}
  table.insert(rows,row)
  for _,side in {-1,1} do
   local function point(x,y,z)
    local p=Instance.new('Part') p.Name='ForgeSpark'
    p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false p.CastShadow=false
    p.Position=V(x*side,y,-at+z) p.Transparency=1 p.Size=V(.25,.25,.25)
    p.Parent=folder return p
   end
   for _,offset in {-6,6} do
    local p=point(7,-20.97,offset)
    p.Shape=Enum.PartType.Cylinder p.Orientation=V(0,0,90) p.Size=V(.21,2.52,2.52)
    p.Material=Enum.Material.Neon p.Color=C('FFF9B2')
    table.insert(row.lights,{p,at-offset})
   end
   local jet=Instance.new('ParticleEmitter')
   jet.Texture='rbxasset://textures/particles/sparkles_main.dds'
   jet.Color=ColorSequence.new(C('FFFCA7'),C('FF731A')) jet.LightEmission=1
   jet.Size=NumberSequence.new(.96,.12) jet.Lifetime=NumberRange.new(.34,.66)
   jet.Speed=NumberRange.new(23,39) jet.Acceleration=V(-side*13,-56,0)
   jet.SpreadAngle=Vector2.new(24,22) jet.Rate=0
   jet.Parent=point(16,-18.82,0)
   jet.Parent.CFrame=CFrame.lookAlong(jet.Parent.Position,V(-side,2,0))
   jet.EmissionDirection=Enum.NormalId.Front
   table.insert(row.jets,jet)
  end
 end
 return function(z)
  for _,row in rows do
   if not row.fired and -z>=row.at-10 then
    row.fired=true
    for _,jet in row.jets do jet:Emit(25) end
   end
   for _,pair in row.lights do pair[1].Transparency=unit(math.abs(z+pair[2])/7) end
  end
 end
end
-- A pair of glints hops one pane ahead, leaving a short spectral echo.
-- Reuse the same four pieces for the whole run, even on a partial throw.
local function cachePulse(folder,stages,target)
 local entry=stages[6]
 if not entry or -target.Z<entry[1] then return end
 local step=protocol.CacheStep
 local finish=math.min(-target.Z,stages[7] and stages[7][1] or math.huge)
 local stars={}
 for _,side in {-1,1} do
  for layer,tone in {'FFFFFF','AA85FF'} do
   local p=Instance.new('Part') p.Name='CacheGlint'
   p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false p.CastShadow=false
   p.Material=Enum.Material.Neon p.Color=C(tone) p.Transparency=1 p.Parent=folder
   table.insert(stars,{p,side,layer-1})
  end
 end
 return function(z)
  local x=(-z-entry[1])/step+1
  local cell=math.floor(x)
  local t=x-cell
  for _,item in stars do
   local p,side,echo=table.unpack(item)
   local at=entry[1]+(cell-echo+.5)*step
   if at<entry[1] or at>finish+step*.5 then
    p.Transparency=1
   else
    local strength=echo==0 and math.sin(pi*t) or (1-t)*.72
    p.Size=V(5.5,.25,1.1+4*strength)
    p.CFrame=F(side*protocol.CacheRailX,-20.47+strength*1.35,-at+1.6-3.2*t)*A(0,-side*.5,0)
    p.Transparency=1-strength
   end
  end
 end
end
-- Yellow fan-rim blades skip ahead along both edges of the turbine hall.
local function turbinePulse(folder,stages,target)
 local entry=stages[7]
 if not entry or -target.Z<entry[1] then return end
 local step=protocol.TurbineStep
 local finish=math.min(-target.Z,stages[8] and stages[8][1] or math.huge)
 local blades={}
 for _,side in {-1,1} do
  for layer,tone in {'FFD22E','FFF7C2'} do
   local p=Instance.new('Part') p.Name='TurbineGlint'
   p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false p.CastShadow=false
   p.Material=Enum.Material.Neon p.Color=C(tone) p.Transparency=1 p.Parent=folder
   table.insert(blades,{p,side,layer-1})
  end
 end
 return function(z)
  local x=(-z-entry[1])/step+1
  local cell=math.floor(x)
  local t=x-cell
  for _,item in blades do
   local p,side,echo=item[1],item[2],item[3]
   local at=entry[1]+(cell-echo+.5)*step
   if at<entry[1] or at>finish+step*.5 then
    p.Transparency=1
   else
    local strength=echo==0 and math.sin(pi*t) or (1-t)*.66
    p.Size=V(.55+1.9*strength,.26,5.4)
    p.CFrame=F(side*protocol.TurbineRailX,-20.3+echo*.24,-at+1.6-4.2*t)*A(0,-side*.42+.55*math.sin(pi*t)*echo,-.35*strength*side)
    p.Transparency=1-strength
   end
  end
 end
end
return function(data,gpu,from,target,scale,active,hud)
 local cam=workspace.CurrentCamera
 local d=data.d
 local duration=2.05+d/113
 gpu:ScaleTo(.58)
 local lightTrack=traces(gpu.Parent,target,data.stages)
 local pulseRails=railPulse(gpu.Parent,data.stages,target)
 local forge=forgePulse(gpu.Parent,data.stages,target)
 local cache=cachePulse(gpu.Parent,data.stages,target)
 local turbine=turbinePulse(gpu.Parent,data.stages,target)
 local wake,wakePivot,wakeOffsets,wakeStart
 local garden=workspace:FindFirstChild('NeuroGarden')
 local hall=garden and garden:FindFirstChild('TurbineHall')
 wake=hall and hall:FindFirstChild('WakeRotor',true)
 if wake and wake:IsA('Model') then
  wakePivot=wake:GetPivot()
  wakeOffsets={}
  for _,p in wake:GetDescendants() do
   if p:IsA('BasePart') then
    p.Anchored=true
    table.insert(wakeOffsets,{p,wakePivot:ToObjectSpace(p.CFrame)})
   end
  end
 end
 local spin=motion.rotor(gpu)
 trail(gpu.PCB,.24,.46,'2FDCFF',0,0)
 trail(gpu.PCB,1.05,.34,'309AFF',0,.42)
 trail(gpu.PCB,.06,.22,'58FFFF',.48,.13)
 -- Spark trail breaks into pixels as it falls behind the card.
 local sparks=Instance.new('ParticleEmitter')
 sparks.Name='IonWake' sparks.Texture='rbxasset://textures/particles/sparkles_main.dds'
 sparks.LightEmission=1 sparks.LightInfluence=0 sparks.Lifetime=NumberRange.new(.28,.65)
 sparks.Speed=NumberRange.new(3,10) sparks.Rate=48 sparks.SpreadAngle=Vector2.new(180,180)
 sparks.Rotation=NumberRange.new(0,180) sparks.RotSpeed=NumberRange.new(-95,95)
 sparks.Color=ColorSequence.new(C('FFFDEB'),C('68E9FF'))
 sparks.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.12),NumberSequenceKeypoint.new(.24,.57),NumberSequenceKeypoint.new(1,0)})
 sparks.Parent=gpu.PCB sparks:Emit(21)
 local lamp=Instance.new('PointLight') lamp.Color=C('8AF9FF') lamp.Range=12 lamp.Brightness=2 lamp.Parent=gpu.PCB
 local blast
 if hud.strong then
  blast=Instance.new('Sound') blast.SoundId='rbxasset://sounds/impact_explosion_03.mp3'
  blast.Volume=.29 blast.PlaybackSpeed=1.53 blast.Parent=gpu blast:Play()
 end
 local stage,pulse=0,0
 local init=time()
 local launch=gpu:GetPivot().Rotation
 local aspect=math.max(1,.74*cam.ViewportSize.Y/cam.ViewportSize.X)
 hud.flight()
 while active() do
  local age=time()-init local t=unit(age/duration)
  local open=unit((age-.06)/.64)
  local matte=hud.strong and (1-open*open*(3-2*open)) or 0
  local panelScale=scale
  if hud.strong then panelScale=hud.frame(matte,true) end
  local fly=out(age/.63) local endShot=out((t-.74)/.26)
  local f=t+.23*t*(1-t)
  local pos=from:Lerp(target,f)+V(.84*sin(pi*f*2),4*f*(1-f)*(14+d*.046),0)
  lightTrack(pos.Z)
  if pulseRails then pulseRails(pos.Z) end
  if forge then forge(pos.Z) end
  if cache then cache(pos.Z) end
  if turbine then turbine(pos.Z) end
  if wake then
   if stage==7 and -pos.Z>=-wakePivot.Position.Z-8 then wakeStart=wakeStart or age end
   if wakeStart then
    local dt=age-wakeStart
    local turn=wakePivot*A(0,0,10*(dt-(1-math.exp(-2*dt))/2))
    for _,item in wakeOffsets do
     if item[1].Parent then item[1].CFrame=turn*item[2] end
    end
   end
  end
  local nextStage=protocol.stageAt(data.stages,t==1 and -target.Z or -pos.Z)
  if stage~=nextStage then
   stage=nextStage pulse=age
   if stage>1 then
    sparks.Color=ColorSequence.new(C('FFFFFF'),C(traceColors[stage]))
    sparks:Emit(36)
   end
   hud.zone.Text=string.upper(display(data.stages[stage][2]))
   hud.luck.TextColor3=C(hudColors[stage])
  end
  local p=unit((age-pulse)/.41)
  local a=stage==1 and 0 or data.stages[stage-1][3]*data.baseLuck
  local b=data.stages[stage][3]*data.baseLuck
  hud.luck.Text=string.format('%.2fX',t==1 and b or a+(b-a)*out(p))
  hud.ls.Scale=panelScale*(1+.18*sin(pi*p))
  hud.veil.BackgroundColor3=C('DDFFFF') hud.veil.BackgroundTransparency=1-.78*(1-unit(age/.23))^2
  hud.speed(1-.8*fly+.38*endShot,age)
  local roll=.28*sin(t*9)-.23+2*pi*out((t-.19)/.56)
  gpu:PivotTo(F(pos)*launch:Lerp(A(-.34+.23*sin(t*8),.44*cos(9*t),roll),out(age/.18)))
  spin(age*22)
  local chase=V(2.6*(1-fly)+1.55*sin(6.28*t),2+4*fly+4*endShot,6+10.5*fly-2*endShot)*aspect
  local aim=pos+V(0,.49+1.27*fly-.85*endShot,-1.7*fly)
  cam.FieldOfView=68+11*sin(fly*pi)-10*endShot+matte*6
  if hud.strong then
   chase*=1+matte*(math.max(1,1.34*cam.ViewportSize.Y/cam.ViewportSize.X)/aspect-.94)
   local kick=math.exp(-age*8)
   chase+=V(.29*sin(age*52),.19*cos(age*41),-.56)*kick
  end
  cam.CFrame=CFrame.lookAt(pos+chase,aim)*A(0,0,.055*sin(t*pi*2)-.08*(1-fly))
  cam.Focus=F(pos)
  if t==1 then sparks.Enabled=false lightTrack(target.Z-30) break end
  Run.RenderStepped:Wait()
 end
end
