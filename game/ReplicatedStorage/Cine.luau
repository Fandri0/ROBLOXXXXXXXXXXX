local style=require(script.Parent.HUDStyle)
local display=require(script.Parent.DisplayNames)
local Tween=game:GetService('TweenService')
local P,U,C=UDim2.new,UDim2.fromOffset,Color3.fromHex
local K=NumberSequenceKeypoint.new
local function fade(a,b,c) return NumberSequence.new({K(0,a),K(.5,b),K(1,c)}) end
local function sat(x) return math.clamp(x,0,1) end
return function(gui,fx,box,outlined,anchor,txt,button,new)
 local f={aperture=require(script.Parent.RevealScreen)(gui),barFraction=.12}
 -- The matte spans the physical viewport, not the HUD safe inset.
 local matte=new('ScreenGui',gui.Parent,{Name='PitchMatte',ResetOnSpawn=false,Enabled=false,
  ScreenInsets=Enum.ScreenInsets.None,ClipToDeviceSafeArea=false,DisplayOrder=gui.DisplayOrder+1})
 gui.Destroying:Connect(function() matte:Destroy() end)
 local topBar=box(matte,'Top',0,0,0,0,'000000')
 local bottomBar=box(matte,'Bottom',0,0,0,0,'000000')
 bottomBar.AnchorPoint=Vector2.new(0,1)
 bottomBar.Position=P(0,0,1,0)
 local opening
 local function stopOpen()
  if opening then opening:Cancel() opening=nil end
 end
 function f.cut()
  stopOpen() matte.Enabled=false f.route.hide() f.aperture.stop()
  f.skip.Position=P(1,-14,1,-10)
  fx:SetAttribute('Showcase',false)
 end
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
   s.Visible=w>.18 and (level==3 or i<=(level==2 and 17 or 11))
   if s.Visible then
    s.Size=U(w,w) s.Rotation=i*37+q*109
    s.Position=P(.5,d*r*math.cos(a),.44,d*r*.68*math.sin(a)+d*(q-.52)^2*.43)
    s.BackgroundColor3=i%2==0 and C('FFF3AF') or tint
   end
  end
 end
 local panel=box(fx,'Luck',0,0,208,88,'080F18',4)
 style.card(panel,51)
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
 f.paintLuck=require(script.Parent.RevealPalette).luckLabel(f.luck)
 f.route=require(script.Parent.ZoneHUD)(fx,box,txt,new,topBar)
 f.name,f.ns=label('Title',547,65,49,'FFFFFF',4.5)
 f.name.TextScaled=true new('UITextSizeConstraint',f.name,{MaxTextSize=49})
 local shine=new('UIGradient',f.name,{Rotation=12})
 local desc,ds=label('Rate',455,38,26,'94FF69',3)
 desc.TextScaled=true new('UITextSizeConstraint',desc,{MaxTextSize=26})
 local rarity,rs=label('Rarity',520,48,35,'AFFBFF',3.2)
 local wings={}
 for _,s in {-1,1} do
  local wing=box(rarity,'Trim',0,0,1,1)
  wing.Visible=false
  local line=box(wing,'Line',s==1 and 9 or -83,-1,74,3,'FFFFFF')
  new('UIGradient',line,{Transparency=NumberSequence.new(.01,1),Rotation=s==1 and 0 or 180})
  local gem=box(wing,'Diamond',-6,-6,12,12,'FFFFFF')
  gem.Rotation=45
  box(gem,'Cut',3,3,6,6,'FFFFFF')
  local dot=box(wing,'Star',s*32-2,-2,5,5,'FFFFFF')
  dot.Rotation=45
  table.insert(wings,{root=wing,side=s,line=line,gem=gem})
 end
 local badge,bs=label('New',410,30,19,'FFDD44',2.8)
 local power,ws=label('Timing',459,66,47,'FFE028',4.2)
 f.desc=desc f.rarity=rarity f.badge=badge
 f.skip=button(fx,'Skip',-14,-10,132,39,'SKIP','716884','4B4163')
 local ks=anchor(f.skip,1,1)
 local buttons=box(fx,'Choices',0,-24,502,63)
 local bs2=anchor(buttons,.5,1)
 local repeatBtn=button(buttons,'Again',0,0,242,60,'THROW AGAIN','9BFA52','25BA47')
 local homeBtn=button(buttons,'Home',260,0,242,60,'GO BACK','55C4FF','2076E5')
 repeatBtn.Caption.TextSize=24 homeBtn.Caption.TextSize=24
 local placeBtn=button(buttons,'Place',0,0,191,60,'PLACE IN GARDEN','FFE994','FA8F22')
 local choice,scale,btnScale,headerWidth,settled,shown,starter
 local function fitCard()
  local v=gui.AbsoluteSize
  if v.X<1 or v.Y<1 then return end
  scale=math.min(1.46,v.X/580,v.Y/750)
  btnScale=math.min(1.4,(v.X-18)/510,math.max(.65,v.Y/700))
  local pad=math.max(8,19*scale)
  buttons.Position=P(.5,0,1,-pad)
  bs2.Scale=btnScale
  ks.Scale=math.max(.69,scale*.79)
  ds.Scale=scale rs.Scale=scale bs.Scale=scale
  local bottom=math.min(v.Y*.826,v.Y-pad-63*btnScale-21*scale-6)
  if shown then
   local y=math.min(v.Y*.083,math.max(v.Y*.05,scale*30))
   rarity.Position=P(.5,0,0,y)
   f.luck.Position=P(.5,0,0,math.max(v.Y*.137,y+40*scale))
   for _,w in wings do
    w.root.Visible=v.X*.5-(headerWidth+66)*scale>(v.X>=735 and 238 or math.min(v.X*.25+4,111))
    w.root.Position=P(.5,w.side*headerWidth,.5,0)
   end
  end
  desc.Position=P(.5,0,0,bottom)
  badge.Position=P(.5,0,0,bottom-40*scale)
  f.name.Position=P(.5,0,0,bottom-88*scale)
  f.ns.Scale=scale f.ls.Scale=scale
 end
 gui:GetPropertyChangedSignal('AbsoluteSize'):Connect(function()
  if shown and fx.Visible then stopOpen() fitCard() end
 end)
 local function choose(key)
  if buttons.Visible and not choice and not (f.pending and f.pending()) then choice=key end
 end
 placeBtn.Activated:Connect(function() choose('Place') end)
 local function sizeButton(btn,x,width,font)
  btn.Position=U(x,0) btn.Size=U(width,60)
  btn.Caption.Size=U(width-8,60) btn.Caption.Position=U(4,0)
  btn.Edge.Size=U(width-4,3)
  btn.Caption.TextScaled=true
  local limit=btn.Caption:FindFirstChildOfClass('UITextSizeConstraint') or new('UITextSizeConstraint',btn.Caption,{})
  limit.Parent=btn.Caption limit.MaxTextSize=font
 end
 repeatBtn.Activated:Connect(function() choose(starter and 'Auto' or 'Again') end)
 homeBtn.Activated:Connect(function() choose('Home') end)
 function f.choice()
  if not buttons.Visible and not (f.pending and f.pending()) then
   buttons.Visible=true bs2.Scale=btnScale
  end
  return choice
 end
 function f.ready(still)
  f.skip.Visible=false
  stopOpen() fitCard()
  if f.pending and f.pending() then buttons.Visible=false return end
  if still then buttons.Visible=true bs2.Scale=btnScale return end
  buttons.Visible=true bs2.Scale=.6*btnScale
  opening=Tween:Create(bs2,TweenInfo.new(.3,Enum.EasingStyle.Back),{Scale=btnScale})
  opening:Play()
 end
 local baseY
 function f.frame(q,showPanel)
  -- Enable before measuring: a disabled ScreenGui can retain the previous orientation.
  matte.Enabled=q>0
  -- The pitch and release already ease q. Crop only vertically (about 2.35:1 on 16:9).
  local h=matte.AbsoluteSize.Y
  local dy=math.round(h*f.barFraction*sat(q))
  topBar.Size=P(1,0,0,dy)
  bottomBar.Size=topBar.Size
  local margin=fx.AbsolutePosition.Y-matte.AbsolutePosition.Y
  local bottomMargin=h-margin-fx.AbsoluteSize.Y
  f.skip.Position=P(1,-14,1,-10-math.max(0,dy-bottomMargin))
  if showPanel then
   local y=math.max(baseY,dy+5-margin)
   local s=math.min(scale,(h-2*dy)/530)
   ps.Scale=s zs.Scale=s
   panel.Position=P(.5,0,0,y) band.Position=P(.5,0,0,y+89*s)
   f.luck.Position=P(.5,0,0,y+32*s)
   return s
  else
   local height=h-2*dy
   power.Position=P(.5,0,0,h*.5+height*.37-margin)
   return math.min(scale,height/500)
  end
 end
 function f.start(data)
  f.strong=(data.power or (data.perfect and 1 or 0))>.8
  f.cut()
  local v=gui.AbsoluteSize
  shown=false settled=false
  for _,w in wings do w.root.Visible=false end
  local placeable=data.preview or (data.row.uid~=nil and not data.sale and not data.autoPlaced)
  starter=data.first and placeable and not data.preview and not data.fullGarden
  repeatBtn.Caption.Text=data.preview and 'NEXT  ›' or 'THROW AGAIN'
  homeBtn.Caption.Text=data.preview and 'CLOSE' or 'GO BACK'
  placeBtn.Visible=placeable
  placeBtn.Caption.Text=data.preview and 'REPLAY' or data.fullGarden and 'MANAGE AIs' or 'PLACE IN GARDEN'
  sizeButton(placeBtn,0,191,19)
  sizeButton(repeatBtn,placeable and 201 or 0,placeable and 166 or 242,placeable and 18 or 24)
  sizeButton(homeBtn,placeable and 377 or 260,placeable and 125 or 242,placeable and 18 or 24)
  if starter then
   placeBtn.Caption.Text='MANUAL'
   repeatBtn.Caption.Text='PLACE IN GARDEN  +$'..require(script.Parent.Protocol).compact(data.row.rate)..'/s'
   sizeButton(placeBtn,0,108,17)
   sizeButton(repeatBtn,118,266,18)
   sizeButton(homeBtn,394,108,17)
  end
  choice=nil buttons.Visible=false panel.Visible=false band.Visible=false f.luck.Visible=false
  scale=math.min(1.46,v.X/580,v.Y/750)
  btnScale=math.min(1.4,(v.X-18)/510,math.max(.65,v.Y/700))
  buttons.Position=P(.5,0,1,-math.max(8,19*scale))
  local y=math.max(6,v.Y*.065-24) baseY=y
  panel.Position=P(.5,0,0,y) band.Position=P(.5,0,0,y+89*scale)
  f.luck.Position=P(.5,0,0,y+32*scale)
  ps.Scale=scale zs.Scale=scale ks.Scale=math.max(.69,scale*.79)
  f.name.Visible=false desc.Visible=false badge.Visible=false rarity.Visible=false
  f.name.Text='' desc.Text='' rarity.Text='' badge.Text='' f.luck.Text=''
  f.name.Rotation=0 rarity.Rotation=0
  rarity.TextSize=25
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
  power.Visible=false lines.Visible=true panel.Visible=false band.Visible=false f.luck.Visible=false
 end
 function f.impact()
  f.cut()
  fx:SetAttribute('Showcase',true)
  veil.BackgroundTransparency=1
  lines.Visible=false panel.Visible=false band.Visible=false f.luck.Visible=false power.Visible=false
  rarity.Position=P(.5,0,.072,0) f.luck.Position=P(.5,0,.135,0)
  f.name.Position=P(.5,0,.702,0) badge.Position=P(.5,0,.761,0) desc.Position=P(.5,0,.81,0)
  ds.Scale=scale rs.Scale=scale bs.Scale=scale
  f.luck.TextSize=36
 end
 function f.show(data,fresh,tint,p,chance)
  shown=true
  f.luck.Visible=false
  rarity.Visible=true
  local clear=not (fx:FindFirstChild("Comet") and fx.Comet.Visible)
  f.name.Visible=clear desc.Visible=clear badge.Visible=clear
  if data.preview then f.route.hide() else f.route.landed(data,p,chance) end
  rarity.Text=string.upper(display(data.rarity))
  rarity.TextColor3=tint
  rarity.TextSize=35
  headerWidth=math.max(86,#rarity.Text*13+22)
  for _,wing in wings do
   wing.line.BackgroundColor3=p.tint
   wing.gem.BackgroundColor3=wing.side>0 and p.tint or p.accent
   wing.gem.Cut.BackgroundColor3=p.ice
  end
  local attributes={}
  if fresh and not data.preview then table.insert(attributes,'NEW DISCOVERY') end
  if data.row.skin>1 or #attributes==0 then table.insert(attributes,string.upper(display(data.skin))) end
  if data.row.giant then table.insert(attributes,'GIANT')
  elseif not fresh and data.row.skin==1 then table.insert(attributes,'NORMAL') end
  badge.TextColor3=if fresh and not data.preview then C('FFE76C') else p.ice
  badge.Text=if data.first then 'STARTER GIFT' else table.concat(attributes,'    ')
  desc.TextColor3=data.preview and C('C7D6EE') or C('94FF69')
  local k=ColorSequenceKeypoint.new
  shine.Color=ColorSequence.new({k(0,tint),k(.34,tint),k(.48,C('FFFFFF')),k(.66,p.ice),k(1,tint)})
  fitCard()
 end
 local function enter(t)
  local q=sat(t)
  return .52+.48*(1-(1-q)^3)+.121*math.sin(math.pi*q)^2
 end
 function f.arrive(t,still)
  if settled and not still then return end
  if still or t>=.8 then
   rs.Scale=scale f.ls.Scale=scale f.ns.Scale=scale bs.Scale=scale ds.Scale=scale
   f.name.Rotation=0 rarity.Rotation=0
   settled=true
   return
  end
  local function pop(o,from,duration)
   o.Scale=if t<from then .001 else scale*enter((t-from)/duration)
  end
  pop(rs,.31,.26)
  pop(f.ns,.464,.32) pop(bs,.554,.216) pop(ds,.608,.192)
  rarity.Rotation=-5*(1-sat((t-.31)/.272))
  f.name.Rotation=4*(1-sat((t-.464)/.31))
 end
 function f.shine(t) shine.Offset=Vector2.new((t*.84)%2.4-1.2,0) end
 return f
end
