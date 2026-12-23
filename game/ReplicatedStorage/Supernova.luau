-- Local, time-driven show. All instances are children of the disposable flight folder.
local V,F,A,C=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromHex
local pi,sin,cos=math.pi,math.sin,math.cos
local function clamp(x) return math.clamp(x,0,1) end
local function smooth(x) x=clamp(x) return x*x*(3-2*x) end
local function sound(parent,name,volume,speed)
 local s=Instance.new('Sound') s.SoundId='rbxasset://sounds/'..name s.PlaybackSpeed=speed s.Volume=volume
 s.Parent=parent s:Play() return s
end
local function anchor(folder,p)
 local a=Instance.new('Part') a.Name='Firework' a.Anchored=true a.CanCollide=false a.CanTouch=false a.CanQuery=false a.CastShadow=false
 a.Transparency=1 a.Size=V(.1,.1,.1) a.Position=p a.Parent=folder return a
end
local function fountain(point,tint,speed)
 local e=Instance.new('ParticleEmitter') e.Name='Stardust'
 e.Rate=0 e.LightInfluence=0 e.LightEmission=.94 e.Texture='rbxasset://textures/particles/sparkles_main.dds'
 e.Lifetime=NumberRange.new(.58,1.35) e.Speed=NumberRange.new(speed*.47,speed)
 e.Color=ColorSequence.new(C('FFFEEA'),tint) e.SpreadAngle=Vector2.new(180,180)
 e.RotSpeed=NumberRange.new(-95,95) e.Drag=2.1 e.Acceleration=V(0,-9,0)
 local k=NumberSequenceKeypoint.new
 e.Size=NumberSequence.new({k(0,.15),k(.17,1.22),k(.4,.55),k(.66,.93),k(1,0)})
 e.Parent=point return e
end
return function(folder,pivot,tint,level,giant)
 local k=giant and 1.4 or 1
 local white=C('FFFFFF') local gold=C('FFDB54')
 local hub=anchor(folder,pivot-V(0,0,3))
 local nodes={}
 for i=1,level==3 and 18 or 12 do
  local a=anchor(folder,pivot) a.Name='Comet'
  local x,y=Instance.new('Attachment'),Instance.new('Attachment')
  x.Position=V(-.095,0,0) y.Position=V(.095,0,0) x.Parent=a y.Parent=a
  local tr=Instance.new('Trail') tr.Attachment0=x tr.Attachment1=y tr.FaceCamera=true
  tr.WidthScale=NumberSequence.new(1,0) tr.Transparency=NumberSequence.new(.08,1)
  tr.Lifetime=.29 tr.LightEmission=.92 tr.LightInfluence=0
  tr.Color=ColorSequence.new(white,i%2==0 and gold or tint) tr.Parent=a
  nodes[i]=a
 end
 local rings={}
 for i=1,3 do
  local item=anchor(folder,pivot)
  item.Name='Corona' item.Material=Enum.Material.Neon item.Color=i==2 and gold or tint
  item.Transparency=1 rings[i]=item
 end
 local bursts={}
 local palette={tint,gold,tint:Lerp(white,.42),C('72F0FF')}
 for i=1,level==3 and 6 or 3 do
  local a=(i-1)*pi*.78
  local q=pivot+V(cos(a)*5.8*k,(2+sin(a)*2.5)*k,-2)
  bursts[i]=fountain(anchor(folder,q),palette[(i-1)%4+1],12.6*k)
 end
 local nova=fountain(hub,tint,23*k)
 local hum=sound(folder,'action_falling.ogg',0,.47) hum.TimePosition=3.1
 local notes={.85,1.07,1.276,1.7,2.14,2.55}
 local cue=0 local rim,windDone
 local show={}
 function show.charge(t,u,warp)
  hum.Volume=.39*smooth(u)*(1-warp) hum.PlaybackSpeed=.49+.84*u
  local z=1-smooth(warp*1.35)
  for i,node in nodes do
   local a=2*pi*i/#nodes+t*2.7+u*u*5
   local d=(6.3-4.1*smooth(u))*z
   node.CFrame=F(pivot+V(d*cos(a),d*sin(a)*.69+(i%2-.5)*2*z,d*.56*sin(2*a)))*A(0,0,a)
  end
 end
 function show.burst(t,core)
  if not rim then
   hum:Stop()
   rim=Instance.new('Highlight') rim.Name='Incandescent' rim.FillColor=C('0C0824') rim.OutlineColor=white rim.Parent=core
   sound(folder,'impact_explosion_03.mp3',.44,level==3 and .76 or .96)
   nova:Emit(level==3 and 77 or 56)
  end
  if t<1.6 then
   rim.FillTransparency=.04+.96*smooth((t-.18)/.32)
   rim.OutlineColor=white:Lerp(tint,smooth(t/.76))
   rim.OutlineTransparency=.07+.93*smooth((t-.52)/1.08)
  else rim.Enabled=false end
  -- Offset the salvos rather than flashing the whole display repeatedly.
  while cue<#bursts and t>=.24+.14*cue do
   cue+=1 bursts[cue]:Emit(25)
   sound(folder,'volume_slider.ogg',.12,notes[cue])
  end
  if t<1.3 then
   for i,n in nodes do
    local a=i*2*pi/#nodes+1.6*t
    local d=(1-(1-clamp(t/1.26))^3)*(7.8+i%4)*k
    n.CFrame=F(pivot+V(cos(a)*d,sin(a)*d*.84,-1.38))*A(0,0,a)
   end
   for i,r in rings do
    local q=clamp((t-(i-1)*.142)/.88)
    local a=i*pi/3+.69*q
    r.Size=V(.12+q*k*29,.061+.22*(1-q),.11)
    r.CFrame=F(pivot-V(0,0,3.8))*A(0,0,a)
    r.Transparency=1-.78*sin(q*pi)
   end
  elseif not windDone then
   windDone=true
   for _,r in rings do r:Destroy() end
   for _,n in nodes do n:Destroy() end
  end
 end
 return show
end
