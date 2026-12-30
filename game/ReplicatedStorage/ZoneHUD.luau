local motionSettings=require(game:GetService("ReplicatedStorage"):WaitForChild("MotionSettings"))
-- The active district, real distance and upcoming boundary share one map
-- key. Keep the centre of the frame clear for the GPU and the discovery.
local style=require(script.Parent.HUDStyle)
local palette=require(script.Parent.RevealPalette)
local art=require(script.Parent.ZoneArt)
local route=require(script.Parent.ZoneRoute)
local protocol=require(script.Parent.Protocol)
local display=require(script.Parent.DisplayNames)
local P,U,C=UDim2.new,UDim2.fromOffset,Color3.fromHex

return function(fx,box,txt,new,topBar)
 local hud={}
 local function label(parent,name,x,y,w,h,size,left)
  local t=txt(parent,name,x,y,w,h,'',size,'FFFFFF',left)
  style.outline(t,math.clamp(size*.115,1.6,2.7))
  t.TextScaled=true
  new('UITextSizeConstraint',t,{MaxTextSize=size})
  return t
 end
 local function plate(name,w,h)
  local panel=box(fx,name,0,0,w,h,'080F18',4)
  local gradient=style.card(panel,h==84 and 36 or 28)
  local scale=new('UIScale',panel,{})
  panel.Visible=false
  local function paint(theme)
   local accent=C(theme.accent)
   gradient.Color=ColorSequence.new(accent:Lerp(C('FFFFFF'),.42),accent:Lerp(C(theme.shade),.28))
  end
  return panel,scale,paint
 end
 local panel,scale,paint=plate('Route',464,84)
 panel.AnchorPoint=Vector2.new(.5,0)
 local flag=box(panel,'Flag',0,0,44,44)
 flag.AnchorPoint=Vector2.new(.5,.5)
 flag.Position=U(24,18)
 local pattern={{'090D21',10,5,20,5,20,10,94,10,94,64,20,64,20,95,10,95}}
 for row=0,2 do
  for col=0,3 do
   if (row+col)%2==0 then
    local x,y=20+col*17,15+row*15
    table.insert(pattern,{'FFFFFF',x,y,x+17,y,x+17,y+15,x,y+15})
   end
  end
 end
 require(script.Parent.Signet)(flag,pattern,0,0,44,44)
 local counter=label(panel,'Counter',51,2,69,32,18)
 local title=label(panel,'Biome',131,2,217,32,21,true)
 local rail=box(panel,'Progress',12,46,332,9,'364052',3)
 new('UIStroke',rail,{Thickness=1.5,Color=C('080913')})
 local fill=box(rail,'Distance',0,0,1,9,'FFFFFF',3)
 local pin=box(fill,'Marker',0,0,7,15,'FFFFFF',2)
 new('UIStroke',pin,{Thickness=1.6,Color=C('080913')})
 pin.AnchorPoint=Vector2.new(.5,.5) pin.Position=P(1,0,.5,0)
 local distance=label(panel,'Metres',12,58,88,23,17,true)
 local nextZone=label(panel,'Next',102,58,242,23,16)
 nextZone.TextXAlignment=Enum.TextXAlignment.Right
 local bonus=box(panel,'Bonus',355,7,102,70,'FFFFFF',4)
 style.enamel(bonus,'39497A','131C3A')
 style.lip(bonus)
 local luck=label(bonus,'Multiplier',4,3,94,35,26)
 local luckTitle=label(bonus,'Luck',4,36,94,23,16)
 local paintLuck=palette.luckLabel(luck)
 local pulseScale=new('UIScale',flag,{})

 -- For the reveal the main card gives way to a static corner stamp.
 local result,stampScale,paintStamp=plate('ZoneReached',208,59)
 result.Position=U(8,7)
 local stampTitle=label(result,'Zone',9,5,190,23,17)
 local stampLuck=label(result,'Luck',9,29,190,23,18)
 local paintLuckStamp=palette.luckLabel(stampLuck)
 local odds,oddsScale,paintOdds=plate('DropOdds',208,59)
 odds.AnchorPoint=Vector2.new(1,0) odds.Position=P(1,-8,0,7)
 local oddsTitle=label(odds,'Label',8,5,192,23,17)
 local oddsValue=label(odds,'Value',8,29,192,23,18)
 local index,lastMetre,nextName,stampName,stampIndex,stampMetres
 local function fitStamp()
  if not result.Visible then return end
  local size=fx.AbsoluteSize
  local compact=size.X<735
  local w=compact and 114 or 208
  local s=math.min(1.3,math.max(.6,(size.X*.25-10)/w),math.max(.66,size.Y/570))
  result.Size=U(w,59)
  stampScale.Scale=s
  odds.Size=U(w,59)
  oddsScale.Scale=s
  oddsTitle.Size=U(w-16,23) oddsValue.Size=U(w-16,23)
  stampTitle.Size=U(w-18,23) stampLuck.Size=U(w-18,23)
  stampTitle.Text=(compact and 'Z'..stampIndex or stampName)..'    '..stampMetres
 end
 fx:GetPropertyChangedSignal('AbsoluteSize'):Connect(fitStamp)
 function hud.hide()
  result.Visible=false odds.Visible=false panel.Visible=false
  index=nil
 end
 function hud.landed(data,p,chance)
  hud.hide()
  local stage=protocol.stageAt(data.stages,protocol.trackLength(data.d))
  local theme=art.themes[stage]
  stampName=string.upper(display(data.stages[stage][2]))
  stampIndex=string.format('%02d',stage)
  stampMetres=tostring(data.d)..' m'
  paintStamp(theme)
  if data.first then
   paintLuckStamp(1) stampLuck.Text='GUARANTEED'
  else paintLuckStamp(data.category,data.luck) end
  if p and chance then
   paintOdds({accent=p.tint:ToHex(),shade=p.ink:ToHex()})
   oddsTitle.Text=data.first and 'STARTER' or 'CHANCE'
   oddsValue.Text=data.first and 'GIFT' or chance
   oddsValue.TextColor3=p.ice
   odds.Visible=true
  end
  result.Visible=true fitStamp()
 end
 function hud.update(data,stage,studs,age,entered,matte)
  local theme=art.themes[stage]
  if stage~=index then
   index=stage lastMetre=nil
   panel.Visible=true result.Visible=false
   paint(theme)
   local accent=C(theme.accent)
   fill.BackgroundColor3=accent
   nextZone.TextColor3=accent:Lerp(C('FFFFFF'),.32)
   counter.Text=string.format('%02d/%02d',stage,protocol.MaxZone)
   title.Text=string.upper(display(data.stages[stage][2]))
   local nextStage=data.stages[stage+1]
   nextName=if nextStage then display(nextStage[2]) else 'landing'
  end
  local progress,metres,remaining=route.progress(data,stage,studs)
  if data.first then
   paintLuck(1) luck.Text='GIFT' luckTitle.Text='STARTER'
  else luckTitle.Text=paintLuck(data.category,route.luck(data,stage,progress)) end
  fill.Size=P(progress,0,1,0)
  if metres~=lastMetre then
   lastMetre=metres
   distance.Text=tostring(metres)..' m'
   nextZone.Text=if remaining==0 then 'LANDED' else tostring(remaining)..' m to '..nextName
  end
  local p=math.clamp((age-entered)/.34,0,1)
  pulseScale.Scale=if motionSettings.limited() then 1 else 1+.08*math.sin(math.pi*p)
  local size=fx.AbsoluteSize
  local zoom=math.min(1.35,math.max(.1,(size.X-20)/464),math.max(.63,size.Y/680))
  scale.Scale=zoom
  local top=math.max(7,size.Y*.046-16)
  if matte and matte>0 then
   top=math.max(top,topBar.AbsolutePosition.Y+topBar.AbsoluteSize.Y-fx.AbsolutePosition.Y+6)
  end
  panel.Position=P(.5,0,0,top)
 end
 return hud
end
