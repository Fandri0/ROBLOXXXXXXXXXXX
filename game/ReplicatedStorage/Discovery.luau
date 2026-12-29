-- A GPU charges on impact. The server has already chosen the only model shown here.
local display=require(script.Parent.DisplayNames)
local feedback=require(script.Parent.GardenFeedback)
local foley=require(script.Parent.GardenSFX)
local Run=game:GetService('RunService')
local art=require(script.Parent.Sculpture)
local compact=require(script.Parent.Protocol).compact
local V,F,A,C=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromHex
local sin,cos,pi=math.sin,math.cos,math.pi
local white=C('FFFFFF')
local function unit(x) return math.clamp(x,0,1) end
local function out(x) return 1-(1-unit(x))^3 end
local function smooth(x) x=unit(x) return x*x*(3-2*x) end
local colors={Common='60DFFF',Uncommon='5DFF92',Rare='4486FF',Epic='AC66FF',Legendary='FFB20E',Mythic='FF3663',Secret='FF48DF'}
local skins={'','FFD437','31F4FF','20FF9F','FF5FBF'}
local function effects(folder,ground,tint,ice,level)
 local e={}
 local function part(name,size,color)
  local p=Instance.new('Part') p.Name=name
  p.Anchored=true p.CanCollide=false p.CanQuery=false p.CanTouch=false p.CastShadow=false
  p.Size=size p.Material=Enum.Material.Neon p.Color=color p.Transparency=1 p.CFrame=F(ground)
  p.Parent=folder return p
 end
 local source=part('Pulse',V(.12,.12,.12),tint)
 local light=Instance.new('PointLight') light.Color=tint light.Range=17 light.Brightness=0 light.Parent=source
 function e.lamp(pos,amount) source.CFrame=F(pos) light.Brightness=amount end
 -- Soft angled spokes behind the reward, tapered to a point at its center.
 local rays={}
 local hub=Instance.new('Attachment',source) hub.Position=V(0,0,-3.3)
 local k=NumberSequenceKeypoint.new
 for i=1,18 do
  local tip=Instance.new('Attachment',source)
  local b=Instance.new('Beam') b.Name='Sunburst' b.Attachment0=hub b.Attachment1=tip b.FaceCamera=true
  b.Width0=.01 b.Width1=i%3==0 and 1.15 or 3.2 b.LightEmission=.7 b.LightInfluence=0
  b.Transparency=NumberSequence.new({k(0,.1),k(.37,i%2==1 and .39 or .58),k(1,1)})
  b.Color=ColorSequence.new(ice,tint) b.Enabled=false b.Parent=source rays[i]=tip
 end
 local enabled=false
 function e.rays(t,radius)
  if not enabled then
   enabled=true
   for _,b in source:GetChildren() do if b:IsA('Beam') then b.Enabled=true end end
  end
  for i,tip in rays do
   local a=i*pi/9+t*.17 local d=radius*(.94+.08*sin(i+t*2))
   tip.Position=V(cos(a)*d,sin(a)*d,-3.3)
  end
 end
 local bolts,ring,dust={},{},{}
 for i=1,36 do ring[i]=part('Wave',V(1,.08,.23),ice) end
 local lastRadius
 function e.wave(q,big)
  local radius=.5+out(q)*(big and 12 or 5.3)
  if radius==lastRadius then return end lastRadius=radius
  for i,p in ring do
   p.Size=V(radius*.178,.085,.045+.28*(1-q))
   p.CFrame=F(ground)*A(0,i*pi/18,0)*F(0,0,radius) p.Transparency=q
  end
 end
 for i=1,32 do bolts[i]=part('Arc',V(.08,.08,1),i<=12 and white or ice) end
 local last=-1
 local random=Random.new(94)
 function e.arc(t,point,strength)
  local step=strength<=0 and -1 or math.floor(t*16)
  if last==step then return end last=step
  if step==-1 then for _,p in bolts do p.Transparency=1 end return end
  local n=0
  local function strike(tail,count,width,spread)
   local head=point
   for j=1,count do
    n+=1 local q=j/count
    local endPt=point:Lerp(tail,q)+V(random:NextNumber(-1,1),random:NextNumber(-.4,.4),random:NextNumber(-.56,.56))*spread*sin(pi*q)
    local p=bolts[n] local w=width*(1-.48*q)
    p.Size=V(w,w,(endPt-head).Magnitude+.05)
    p.CFrame=CFrame.lookAt((head+endPt)/2,endPt) p.Transparency=1-strength
    head=endPt
   end
  end
  strike(point+V(3.2*sin(step*.47),15,-2),12,.19,1.08)
  for _,s in {-1,1} do strike(ground+V(s*random:NextNumber(2.5,6),0,random:NextNumber(-2,3)),10,.09,.63) end
 end
 for i=1,32+level*5 do
  local color=i%4==0 and C('FFF49F') or i%2==0 and tint or ice
  dust[i]=part('Pixel',V(.2,.2,.2),color)
 end
 function e.pixels(t,pivot,elapsed)
  local burst=out(elapsed/.94)
  for i,p in dust do
   local a=i*2.4+t*.28
   local q=(i*.417+t*.54)%1
   local r,y,size,depth
   if elapsed<=0 then
    r=1+(1-q)*(4+i%4) y=(q-.5)*5 depth=.75
    size=(.07+.06*(i%3))*sin(q*pi)
   elseif elapsed<1.17 then
    r=burst*(3+(i%8)*.83) y=sin(i*4.77)*r+burst*3-5*elapsed^2 depth=.54
    size=(.21+.11*(i%4))*(1-unit(elapsed/1.17))
   else
    r=3+(i%6)*.8 y=q*10-5 depth=.46
    size=(.09+.057*(i%3))*sin(q*pi)*unit((elapsed-1.17)*3)
   end
   if size>.025 then
    p.Size=V(size,size*(i%3==0 and 1.9 or 1),size*.52)
    p.CFrame=F(pivot+V(cos(a)*r,y,sin(a)*r*depth))*A(a,t*1.6,i+t*.91)
    p.Transparency=0
   else p.Transparency=1 end
  end
 end
 -- Faceted prisms erupt in a semicircle, then sink back into the track.
 local prisms,shards={},{}
 function e.erupt(seconds)
  if seconds>=1.55 then
   if prisms then
    for _,q in prisms do q[1]:Destroy() q[2]:Destroy() end
    for _,p in shards do p:Destroy() end
    prisms=nil shards=nil
   end
   return
  end
  if not prisms[1] then
   local count=8+2*level
   for i=1,count do
    local angle=pi*(i-.5)/count
    local width=.48+(i%3)*.17
    local frame=F(ground)*A(0,angle-pi/2,0)*F(0,0,-5.7-i%3*.45)*A(-.28,0,.13*cos(i))
    local h=(2.41+1.91*(i%2)+.39*level)*(1-.43*sin(angle))
    local body=part('Prism',V(width,h,width),i%2==0 and tint or ice)
    body.Material=Enum.Material.SmoothPlastic
    local tip=part('PrismCap',V(width+.04,.41,width+.04),ice)
    prisms[i]={body,tip,frame,h}
   end
   for i=1,20+6*level do
    shards[i]=part('Confetti',V(.105+i%3*.065,.29+i%4*.074,.081),i%4==0 and C('FFDA52') or i%3==0 and white or tint)
   end
  end
  for i,q in prisms do
   local k=out((seconds-(i%3)*.036)/.38)*(1-smooth((seconds-.68)/.81))
   local body,cap,cf,h=q[1],q[2],q[3],q[4]
   body.CFrame=cf*F(0,h*(k-.5),0) cap.CFrame=cf*F(0,h*k,0)
   body.Transparency=1-.93*k cap.Transparency=1-k
  end
  local u=out(seconds/.94)
  for i,p in shards do
   local side=i%2==0 and 1 or -1
   local dx=side*u*(3.28+3.68*math.abs(sin(i*11.4)))
   local y=2.9+seconds*(7.2+i%8)-seconds^2*10.8
   p.CFrame=F(ground+V(dx,y,cos(i*17)*3.2*u))*A(seconds*7,i+seconds*4,i*.71+side*seconds*7)
   p.Transparency=smooth((seconds-.67)/.79)
  end
 end
 return e
end
return function(data,folder,target,scale,fresh,active,hud,gpu,grade,still)
 local row=data.row
 local cam=workspace.CurrentCamera local initial=cam.CFrame
 local ground=target-V(0,1.34,0)
 local pivot=ground+V(0,row.giant and 5 or 3.88,0)
 local rarity=display(data.rarity)
 local tint=C(row.skin>1 and skins[row.skin] or colors[rarity] or '66D9FF')
 local ice=tint:Lerp(white,.51)
 local odds=data.first and 1 or 1/math.max(1e-12,row.pExact)
 local top=rarity~='Common' and rarity~='Uncommon' and rarity~='Rare' and rarity~='Epic'
 local level=(top or odds>=1000 or row.giant or row.skin>=3) and 3
  or (rarity=='Rare' or rarity=='Epic' or odds>=12 or data.first or row.skin>1) and 2 or 1
 local nova=not still and level>1 and require(script.Parent.Supernova)(folder,pivot,tint,level,row.giant)
 local aspect=cam.ViewportSize.X/cam.ViewportSize.Y
 local camDistance=math.max(1,.92/aspect)
 local aimOffset=.54*(1-hud.name.Parent.AbsoluteSize.Y/cam.ViewportSize.Y)-.045
 local core,animate,finalDist,ready,exit,exitTime
 local veil=hud.veil
 local function view(pos,look)
  cam.CFrame=CFrame.lookAt(pos,look) cam.Focus=F(look)
 end
 local function revealCore()
  gpu:Destroy()
  feedback.result(data,level)
  core,animate=art(row,F(pivot)) core.Parent=folder
  local bounds,extent=core:GetBoundingBox()
  local halfHeight=math.abs(bounds.Position.Y-pivot.Y)+extent.Y*.5
  finalDist=math.max(halfHeight*5.44,(row.giant and 17.7 or 13.25),extent.X*1.48/aspect)
 end
 local function card()
  hud.show(data,fresh,tint:Lerp(white,.23))
  hud.luck.Text=data.first and 'FIRST THROW' or odds<10 and string.format('%.1f%%',100*row.pExact) or '1 IN '..compact(math.floor(odds+.5))
  hud.luck.TextColor3=ice hud.ls.Scale=scale
  hud.name.Text=string.upper(display(data.title)) hud.ns.Scale=scale
  hud.desc.Text='$'..compact(row.rate10/10)..'/s'..(data.sale10 and '   ·   SOLD +$'..compact(data.sale10/10) or '')
  ready=true hud.ready(still)
 end
 if still then
  revealCore()
  cam.FieldOfView=55
  view(pivot+V(0,.53,finalDist),pivot+V(0,aimOffset*finalDist,0))
  card()
  while active() and not hud.choice() do Run.RenderStepped:Wait() end
  return hud.choice()
 end
 local e=effects(folder,ground,tint,ice,level)
 local highlight=Instance.new('Highlight') highlight.Adornee=gpu highlight.OutlineColor=ice highlight.FillColor=tint highlight.Parent=gpu
 for _,p in gpu.PCB:GetChildren() do if p:IsA('Trail') or p:IsA('PointLight') then p.Enabled=false end end
 local charge,blackout,release=1.02,.18,1.2
 local spin=require(script.Parent.ThrowMotion).rotor(gpu)
 local cue=require(script.Parent.LandingCue)(folder,ground,row.id,tint)
 if not data.preview then foley.play(if row.giant or data.perfect then "Heavy" else "Land") end
 local start=time()
 while active() do
  local t=time()-start local elapsed=t-release
  local u=unit(t/charge) local warp=unit((t-charge)/blackout)
  if cue then cue(t) if elapsed>=0 then cue=nil end end
  if elapsed<0 then
   if nova then nova.charge(t,u,warp) end
   local power=smooth(u) local beat=(t*(1.12+.17*level)+u*u*1.26)%1
   local bob=.96*math.abs(sin(t*6.8))*(1-power)
   local at=target+V(0,bob+2.17*power,0)
   local size=.58+.34*power+.057*sin(beat*pi)
   gpu:ScaleTo(size)
   gpu:PivotTo(F(at)*A(-.23+.14*sin(t*5),.47*sin(t*5)*(1-power)+power*2*pi,.16*sin(8*t)+.06*power*sin(t*42)))
   spin(22*t+t*t*5)
   highlight.FillTransparency=.97-.67*power+.056*sin(t*19)
   highlight.OutlineTransparency=.48-.4*power
   grade.TintColor=white:Lerp(C('6E80CA'),smooth(t/.68))
   grade.Brightness=-.16*smooth(t/.65)+.035*power*cos(t*16)
   grade.Contrast=.16*power
   if t>=.3 then e.wave(unit((t-.3)/.72),false) end
   e.lamp(at,3+power*7+1.6*sin(t*15))
   if t>=.7 then e.pixels(t,at,0) end
   e.arc(t,at,unit((u-.24)*2.6)*(1-warp))
   local a=cue and .08 or .92*sin(pi*u)-.21
   local pull=1-out(t/.94)
   local distance=(cue and 11.4 or 9.4+5*pull-2.7*power-1.8*warp)*camDistance
   local position=at+V(sin(a)*distance,1.18+6*pull-1.82*power,cos(a)*distance)
   local look=at+V(0,.63+pull,0)
   cam.CFrame=initial:Lerp(CFrame.lookAt(position,look),out(t/.62))*A(0,0,.022*power*sin(t*21)) cam.Focus=F(at)
   cam.FieldOfView=58-9*power
   hud.rarity.Text=nova and '???' or string.upper(rarity)..'!' hud.rarity.TextColor3=tint
   hud.luck.Text=string.format('×%.2f',data.luck) hud.luck.TextColor3=ice hud.ls.Scale=scale*(1+.11*sin(pi*beat))
   veil.BackgroundColor3=warp>0 and C('020419') or ice
   veil.BackgroundTransparency=warp>0 and 1-smooth(warp*2.65) or 1-.56*(1-unit(t/.29))
   if warp>0 then
    if level>=2 then hud.warp(unit((warp-.14)/.86),tint) end
    if warp>.32 then hud.rarity.Text='' hud.luck.Text='' end
   end
  else
   if not core then
    hud.warp(0,tint) e.arc(0,pivot,0)
    hud.rarity.Text='' hud.luck.Text=''
    revealCore()
   end
   if nova then nova.burst(elapsed,core) end
   local burst=out(elapsed/.86)
   local bounce=sin(unit(elapsed/.62)*pi)
   local land=smooth(elapsed/.73)
   grade.TintColor=ice:Lerp(white,burst) grade.Brightness=.074*(1-burst) grade.Contrast=.075*(1-burst)
   local hit=nova and sin(pi*unit((elapsed-.19)/.51)) or 0
   local impulse=nova and math.exp(-math.max(0,elapsed-.29)*7)*hit or 0
   cam.FieldOfView=49+6*burst+hit*(level==3 and 8 or 5)
   if nova then
    grade.Brightness=-.08-.14*(1-smooth(elapsed/.49))+.025*hit
    grade.Saturation=.21*hit
   end
   local p=pivot+V(0,.5*bounce+.145*sin(elapsed*3),0)
   local angle=.11*sin(elapsed*1.48)-.32*(1-land)
   view(pivot+V(sin(angle)*finalDist,.53+.26*sin(elapsed),cos(angle)*finalDist*(.76+.24*burst)),pivot+V(0,aimOffset*finalDist,0))
   if nova then
    cam.CFrame*=A(.021*impulse*sin(elapsed*57),.015*impulse*cos(elapsed*42),.038*impulse*cos(elapsed*23))
   end
   if not ready then core:ScaleTo((row.giant and 1.43 or 1)*(.18+.82*out(elapsed/.51)+.14*bounce)) end
   core:PivotTo(F(p)*A(.055*cos(elapsed*2),.27*sin(elapsed*1.48)-.68*(1-out(elapsed/.51)),.11*(1-land)))
   e.lamp(p,4.1*(1-burst)+.58) e.wave(unit(elapsed/.8),true)
   e.erupt(elapsed)
   e.rays(elapsed,(row.giant and 21 or 15)*burst) e.pixels(t,p,elapsed)
   veil.BackgroundColor3=C('F1FFFF') veil.BackgroundTransparency=.05+.95*out(elapsed/(nova and .21 or .55))
   if nova then hud.starfall(elapsed,tint,level) end
   if elapsed>=.52 then animate(elapsed-.52) end
   if not ready and t>=2 then card() end
   if ready then hud.shine(elapsed) end
   if hud.choice() and not exit then exit=hud.choice() exitTime=t end
   if exit then
    veil.BackgroundTransparency=1-unit((t-exitTime)/.17)
    if t-exitTime>.18 then return exit end
   end
  end
  Run.RenderStepped:Wait()
 end
end
