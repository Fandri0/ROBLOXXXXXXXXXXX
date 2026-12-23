local display=require(script.Parent.DisplayNames)
local Tween=game:GetService('TweenService')
local P,U,C=UDim2.new,UDim2.fromOffset,Color3.fromHex
local K=NumberSequenceKeypoint.new
local function fade(a,b,c) return NumberSequence.new({K(0,a),K(.5,b),K(1,c)}) end
local function sat(x) return math.clamp(x,0,1) end
return function(gui,fx,box,outlined,anchor,txt,button,new)
 local f={}
 -- The matte spans the physical viewport, not the HUD safe inset.
 local matte=new('ScreenGui',gui.Parent,{Name='PitchMatte',ResetOnSpawn=false,Enabled=false,
  ScreenInsets=Enum.ScreenInsets.None,ClipToDeviceSafeArea=false,DisplayOrder=gui.DisplayOrder-1})
 gui.Destroying:Connect(function() matte:Destroy() end)
 local bars={}
 for i,axis in {'Top','Bottom','Left','Right'} do
  local bar=box(matte,axis,0,0,1,1,'03040A')
  local x,y=i==4 and 1 or 0,i==2 and 1 or 0
  bar.AnchorPoint=Vector2.new(x,y) bar.Position=P(x,0,y,0)
  bars[i]=bar
 end
 function f.cut() matte.Enabled=false end
 local veil=box(fx,'Flash',0,-130,1,1,'FFFFFF')
 veil.Size=P(1,0,1,260) veil.BackgroundTransparency=1 f.veil=veil
 local lines=box(fx,'Velocity',0,-120,1,1) lines.Size=P(1,0,1,240)
 local streaks={}
 for i=1,28 do
  local p=box(lines,'Spark',0,0,10,i%3+1,'EDFFFF') p.AnchorPoint=Vector2.new(.5,.5)
  new('UIGradient',p,{Transparency=fade(1,.1,.56)}) streaks[i]=p
 end
 function f.speed(amount,t)
  local v=gui.AbsoluteSize
  for i,s in streaks do
   local q=(i*.618+t*1.83)%1
   local angle=i*2.4
   local x,y=math.cos(angle)*v.X,math.sin(angle)*v.Y
   local r=.35+q*.34
   s.Position=P(.5,x*r,.5,y*r-24)
   s.Rotation=math.deg(math.atan2(y,x))
   s.Size=U((.045+q*.21)*v.Y*(.52+amount),i%3+1)
   s.BackgroundTransparency=1-sat(amount*.78)*math.sin(q*math.pi)
  end
 end
 local tunnel=box(fx,'Overdrive',0,0,1,1)
 tunnel.Size=P(1,0,1,0)
 local orbits,beams={},{}
 for i=1,4 do
  local p=box(tunnel,'Orbit',0,0,40,40)
  p.AnchorPoint=Vector2.new(.5,.5) p.Position=P(.5,0,.5,-20)
  new('UICorner',p,{CornerRadius=UDim.new(.5,0)})
  orbits[i]=new('UIStroke',p,{Color=C('ACEEFF')})
 end
 for i=1,18 do
  local p=box(tunnel,'Starlight',0,0,1,1,'6AB6FF') p.AnchorPoint=Vector2.new(.5,.5)
  new('UIGradient',p,{Transparency=fade(1,0,1)})
  beams[i]=p
 end
 function f.warp(p,color)
  tunnel.Visible=p>0 and p<1
  if not tunnel.Visible then return end
  local h=gui.AbsoluteSize.Y
  for i,s in orbits do
   local q=(i*.25+p*1.36)%1 local d=math.max(1,h*q*q*1.59)
   s.Parent.Size=U(d,d) s.Thickness=1+6*(1-q) s.Transparency=q s.Color=color
  end
  for i,b in beams do
   local thin=i%3==0
   b.Rotation=10*i-70*p^.65+(thin and 32 or 0)
   b.Position=P(.5,0,.5,-20+(thin and 42*math.sin(i*3+p*6) or 0))
   b.Size=U(h*2.7,thin and 2 or h*.052)
   b.BackgroundColor3=thin and C('DEFFFF') or color
   b.BackgroundTransparency=thin and .17 or .87
  end
 end
 local sky=box(fx,'Constellation',0,0,1,1) sky.Size=P(1,0,1,0)
 local stars={}
 for i=1,30 do
  local p=box(sky,'Gleam',0,0,4,4,'FFFFFF') p.AnchorPoint=Vector2.new(.5,.5)
  for _,angle in {0,90} do
   local beam=box(p,'Spike',0,0,1,1,'FFFFFF') beam.AnchorPoint=Vector2.new(.5,.5)
   beam.Position=P(.5,0,.5,0) beam.Size=P(angle==0 and 5 or 3,0,.44,0) beam.Rotation=angle
   new('UIGradient',beam,{Transparency=fade(1,0,1)})
  end
  stars[i]=p
 end
 function f.starfall(t,tint,level)
  sky.Visible=t<2.22
  if not sky.Visible then return end
  local v=gui.AbsoluteSize
  local d=math.min(v.X,v.Y)
  for i,s in stars do
   local delay=(i%3)*.32+.13
   local q=sat((t-delay)/1.4)
   local a=i*2.399+.29*q
   local r=(.38+.34*((i*.427)%1))*(1-(1-sat(q*2.8))^3)
   local w=math.sin(q*math.pi)^1.55*(i%4==0 and 11 or 6)*d/695
   s.Visible=w>.18 and (level==3 or i<=19)
   if s.Visible then
    s.Size=U(w,w) s.Rotation=i*37+q*109
    s.Position=P(.5,d*r*math.cos(a),.44,d*r*.68*math.sin(a)+d*(q-.52)^2*.43)
    s.BackgroundColor3=i%2==0 and C('FFF3AF') or tint
   end
  end
 end
 local panel=box(fx,'Luck',0,0,208,88,'9DD9FF',19)
 panel.BackgroundTransparency=.32
 new('UIStroke',panel,{Color=C('F1FFFF'),Thickness=2,Transparency=.47})
 new('UIGradient',panel,{Color=ColorSequence.new(C('FFFFFF'),C('80C4FF')),Rotation=90})
 local ps=anchor(panel,.5,0)
 outlined(txt(panel,'Label',0,55,208,30,'LUCK',17,'FFFFFF'),2.8)
 local band=box(fx,'Band',0,0,460,37,'08121C')
 local zs=anchor(band,.5,0)
 new('UIGradient',band,{Transparency=fade(1,.1,1)})
 f.zone=outlined(txt(band,'Biome',0,0,460,37,'',19,'D0FF76'),2.7)
 local function label(id,w,h,size,color,border)
  local p=outlined(txt(fx,id,0,0,w,h,'',size,color),border)
  return p,anchor(p,.5,.5)
 end
 f.luck,f.ls=label('Chance',510,59,43,'FFE268',4)
 f.name,f.ns=label('Title',547,65,49,'FFFFFF',4.5)
 f.name.TextScaled=true new('UITextSizeConstraint',f.name,{MaxTextSize=49})
 local shine=new('UIGradient',f.name,{Rotation=12})
 local desc,ds=label('Rate',455,38,26,'94FF69',3)
 local rarity,rs=label('Rarity',520,36,24,'AFFBFF',3)
 local badge,bs=label('New',410,30,19,'FFDD44',2.8)
 local power,ws=label('Timing',459,66,47,'FFE028',4.2)
 f.desc=desc f.rarity=rarity f.badge=badge
 f.skip=button(fx,'Skip',-14,-10,132,39,'SKIP','495161','232532')
 local ks=anchor(f.skip,1,1)
 local buttons=box(fx,'Choices',0,-24,502,63)
 local bs2=anchor(buttons,.5,1)
 local repeatBtn=button(buttons,'Again',0,0,242,60,'THROW AGAIN','DCFF6A','58C708')
 local homeBtn=button(buttons,'Home',260,0,242,60,'GO BACK','7CDCFF','1987EC')
 repeatBtn.Caption.TextSize=24 homeBtn.Caption.TextSize=24
 local choice,scale,btnScale
 repeatBtn.Activated:Connect(function() choice='Again' end)
 homeBtn.Activated:Connect(function() choice='Home' end)
 function f.choice() return choice end
 function f.ready(still)
  if still then buttons.Visible=true bs2.Scale=btnScale return end
  buttons.Visible=true bs2.Scale=.6*btnScale
  Tween:Create(bs2,TweenInfo.new(.3,Enum.EasingStyle.Back),{Scale=btnScale}):Play()
 end
 local baseY
 function f.frame(q,showPanel)
  q=sat(q)
  matte.Enabled=q>0
  local v=workspace.CurrentCamera.ViewportSize
  local w,h=v.X,v.Y
  local target=math.min(w*9/16,h)
  -- On native 16:9 screens still push in slightly while retaining the ratio.
  local inset=1-.052*sat(1-math.abs(w/h-16/9)*3)
  local dy=(h-target*inset)*.5*q
  local dx=(w-target*inset*16/9)*.5*q
  bars[1].Size=P(1,0,0,dy) bars[2].Size=bars[1].Size
  bars[3].Size=P(0,dx,1,0) bars[4].Size=bars[3].Size
  local margin=h-gui.AbsoluteSize.Y
  if showPanel then
   local y=math.max(baseY,dy+5-margin)
   local s=math.min(scale,(h-2*dy)/530)
   ps.Scale=s zs.Scale=s
   panel.Position=P(.5,0,0,y) band.Position=P(.5,0,0,y+89*s)
   f.luck.Position=P(.5,0,0,y+32*s)
   return s
  else
   local height=h-2*dy
   power.Position=P(.5,0,0,h*.5+height*.31-margin)
   return math.min(scale,height/500)
  end
 end
 function f.start(data)
  f.strong=(data.power or (data.perfect and 1 or 0))>.8
  f.cut()
  local v=gui.AbsoluteSize
  choice=nil buttons.Visible=false panel.Visible=false band.Visible=false f.luck.Visible=false
  scale=math.min(1.46,v.X/580,v.Y/750)
  btnScale=math.min(1.4,(v.X-18)/510,v.Y/700)
  buttons.Position=P(.5,0,1,-math.max(8,19*scale))
  local y=math.max(6,v.Y*.065-24) baseY=y
  panel.Position=P(.5,0,0,y) band.Position=P(.5,0,0,y+89*scale)
  f.luck.Position=P(.5,0,0,y+32*scale)
  ps.Scale=scale zs.Scale=scale ks.Scale=math.max(.69,scale*.79)
  f.name.Text='' desc.Text='' rarity.Text='' badge.Text='' f.luck.Text=''
  power.Position=P(.5,0,.748,0) power.Text='' power.Visible=true
  f.luck.TextSize=43 f.luck.UIStroke.Thickness=4
  sky.Visible=false lines.Visible=false tunnel.Visible=false veil.BackgroundTransparency=1
  return scale
 end
 function f.wind(data,t,scale,framing)
  if f.strong then scale=f.frame(framing,false) end
  power.Text=data.perfect and 'PERFECT!' or f.strong and ('POWER  '..math.floor(data.power*100+.5)..'%') or 'LAUNCH!'
  power.TextColor3=C(data.perfect and 'FFE532' or f.strong and 'FFB650' or '77F9FF')
  ws.Scale=scale*(.53+.47*sat(t/.15)+.25*math.sin(math.pi*sat(t/.33)))*(1-sat((t-.97)/.28))
  power.Rotation=-5+5*sat(t/.5)
  if t>.93 then
   lines.Visible=true f.speed(sat((t-.93)/.26),t)
   veil.BackgroundColor3=C('DCFFFF') veil.BackgroundTransparency=1-.78*sat((t-1.11)/.09)
  end
 end
 function f.flight()
  power.Visible=false lines.Visible=true panel.Visible=true band.Visible=true f.luck.Visible=true
 end
 function f.impact()
  f.cut()
  lines.Visible=false panel.Visible=false band.Visible=false f.luck.Visible=true power.Visible=false
  rarity.Position=P(.5,0,.072,0) f.luck.Position=P(.5,0,.135,0)
  f.name.Position=P(.5,0,.702,0) badge.Position=P(.5,0,.761,0) desc.Position=P(.5,0,.81,0)
  ds.Scale=scale rs.Scale=scale bs.Scale=scale
  f.luck.TextSize=39
 end
 function f.show(data,fresh,tint)
  f.skip.Visible=false
  rarity.Text=string.upper(display(data.rarity))..'!'
  rarity.TextColor3=tint
  local attributes={}
  if fresh then table.insert(attributes,'NEW!') end
  table.insert(attributes,string.upper(display(data.skin)))
  table.insert(attributes,data.row.giant and 'GIANT' or 'NORMAL')
  badge.TextColor3=tint
  badge.Text=table.concat(attributes,'   •   ')
  desc.Position=P(.5,0,#attributes>0 and .815 or .777,0)
  local k=ColorSequenceKeypoint.new
  shine.Color=ColorSequence.new({k(0,tint),k(.35,tint),k(.5,C('FFFFFF')),k(.65,tint),k(1,tint)})
 end
 function f.shine(t) shine.Offset=Vector2.new((t*.84)%2.4-1.2,0) end
 return f
end
