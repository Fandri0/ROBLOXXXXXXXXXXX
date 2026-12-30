local style=require(script.Parent.HUDStyle)
local motionSettings=require(game:GetService("ReplicatedStorage"):WaitForChild("MotionSettings"))
-- Byte Run: local monitor and controls. The runner never dies; only the server grants XP.
local Run=game:GetService('RunService')
local compact=require(script.Parent.Protocol).compact
local xpRate=require(script.Parent.Protocol).xpRate
local player=game.Players.LocalPlayer
local C,F,A,V,U,P=Color3.fromHex,CFrame.new,CFrame.Angles,Vector3.new,UDim2.fromOffset,UDim2.new
local sin,pi=math.sin,math.pi
local function obj(cls,par,props)
 local o=Instance.new(cls)
 for k,v in props do o[k]=v end o.Parent=par return o
end
local function rect(par,x,y,w,h,tone,r)
 local o=obj('Frame',par,{BorderSizePixel=0,Position=U(x,y),Size=U(w,h),BackgroundColor3=C(tone or 'FFFFFF'),BackgroundTransparency=tone and 0 or 1})
 if r then obj('UICorner',o,{CornerRadius=UDim.new(0,r)}) end return o
end
local function line(par,color,n)
 return obj('UIStroke',par,{Thickness=n,Color=C(color)})
end
local function label(par,x,y,w,h,str,size,col)
 return obj('TextLabel',par,{BackgroundTransparency=1,Position=U(x,y),Size=U(w,h),Text=str,Font=Enum.Font.GothamBlack,TextColor3=C(col or 'FFFFFF'),TextSize=size})
end
local function key(par,name,x,y,w,h,top,bot)
 local o=obj('TextButton',par,{Name=name,Position=U(x,y),Size=U(w,h),Text='',AutoButtonColor=true,BackgroundColor3=C('FFFFFF')})
 obj('UICorner',o,{CornerRadius=UDim.new(0,4)})
 style.enamel(o,top,bot,3)
 style.lip(o)
 return o
end
local foley=require(script.Parent.GardenSFX)
local function display(gui,screen)
 local panel=obj('SurfaceGui',gui,{Name='ByteRunMonitor',Adornee=screen,Face=Enum.NormalId.Back,LightInfluence=0,CanvasSize=Vector2.new(640,432),SizingMode=Enum.SurfaceGuiSizingMode.FixedSize,MaxDistance=45})
 local sky=rect(panel,0,0,640,432,'FFFFFF') sky.ClipsDescendants=true
 local function paint(a,b) return ColorSequence.new(C(a),C(b)) end
 local bg=obj('UIGradient',sky,{Color=paint('13194A','F85EB2'),Rotation=90})
 local moon=rect(sky,413,97,128,128,'FFEB70',64)
 obj('UIGradient',moon,{Color=paint('FFFFCE','FF8A1D'),Rotation=90})
 for i=1,5 do rect(moon,0,54+i*10,128,i+1,'EA739F') end
 for i=1,22 do rect(sky,(i*193)%640,63+(i*29)%123,3+i%3,3+i%3,'FFF7BB') end
 local skyline={}
 for i=0,16 do
  local h=54+(i*47)%92
  local b=rect(sky,i*44,326-h,45,h,'4F3A91')
  rect(b,4,-10,28,12,'4F3A91')
  for j=1,4 do rect(b,6,j*11,6+(i*j)%24,5,j%2==0 and 'D667CA' or '9583ED') end
  skyline[i+1]=b
 end
 local hills={}
 for i=1,9 do local b=rect(sky,0,0,115,115,'2F2560') b.Rotation=45 hills[i]=b end
 rect(sky,0,321,640,111,'151538') rect(sky,0,320,640,11,'60FFCC') rect(sky,0,331,640,9,'217AC1')
 local road={}
 for i=1,15 do road[i]=rect(sky,0,345,24,7,'4F4683') end
 local traps={}
 for i=1,2 do
  local p=rect(sky,0,320,70,2)
  for j=1,i do
   for h=0,6 do rect(p,16+j*32-h*2,-42+6*h,5+h*4,6,h<=1 and 'FFF395' or h<5 and 'FF4C83' or 'CC246B') end
  end
  traps[i]=p
 end
 local tail={}
 for i=1,6 do tail[i]=rect(sky,0,0,9,9,i%2==1 and 'FFCF2B' or 'FF5C89') end
 local shadow=rect(sky,109,312,84,8,'171B48')
 local pet=rect(sky,0,0,112,96)
 -- Pixel runner with a fin, headphones and animated boots.
 local palette={g='70FF70',b='20BC76',k='142046',y='FFDD54',w='F6FFF7',o='FF5387'}
 local rows={'       yy     ','      yggggg  ','     yggggggg ','     ggggkwggg','     ooggkkggg','  y  ooggwwwww','  gyygggggg   ','g gggggwwwgg  ','gggggggwww g  ',' bggggggww    ','   bbbbbb     '}
 for j,row in rows do
  local i=1
  while i<=#row do
   local x=i local t=row:sub(i,i) i+=1
   while i<=#row and row:sub(i,i)==t do i+=1 end
   if palette[t] then rect(pet,(x-1)*8,(j-1)*8,(i-x)*8,8,palette[t]) end
  end
 end
 local feet={}
 for i=1,2 do local leg=rect(pet,0,0,16,16,'29C572') rect(leg,-1,12,25,9,'FFF48A') feet[i]=leg end
 local header=rect(sky,0,0,640,59,'0C1434')
 label(header,12,3,226,52,'BYTE RUN',34,'6BFAFF')
 local status=label(header,342,3,285,52,'AUTO  > >',28,'ACFF74') status.TextXAlignment=Enum.TextXAlignment.Right
 local score=label(sky,15,362,297,62,'',27,'FFFFFF') score.TextXAlignment=Enum.TextXAlignment.Left
 local xp=label(sky,298,362,322,62,'',30,'FFDA61') xp.TextXAlignment=Enum.TextXAlignment.Right
 local state=false
 return panel,function(t,snap,fast)
  if fast~=state then
   state=fast bg.Color=fast and paint('371056','FF9025') or paint('13194A','F85EB2')
   status.Text=fast and 'TURBO  >>' or 'AUTO  >>' status.TextColor3=C(fast and 'FFDE42' or 'ACFF74')
  end
  local d=t*246
  for i,b in skyline do b.Position=U((i*44-d*.13)%748-54,b.Position.Y.Offset) end
  for i,b in hills do b.Position=U((i*112-d*.36)%1008-174,283+i%3*13) end
  for i,b in road do b.Position=U((i*48-d)%720-32,346) end
  local jump=0
  for i,p in traps do
   local x=(555+(i-1)*379-d)%844-120
   p.Position=U(x-48,320)
   local center=x+2+(i-1)*16
   jump=math.max(jump,1-((center-150)/124)^2)
  end
  local y=214-jump*113+math.abs(sin(t*13))*5
  pet.Position=U(94,y) pet.Rotation=jump>0 and -8*sin(jump*pi) or 0
  shadow.Size=U(84-jump*27,8)
  for i,b in feet do b.Position=U(25+i*18+(1-jump)*sin(t*19+i*pi)*9,81+(i==1 and -5 or 5)*sin(t*19)*(1-jump)-jump*8) end
  for i,b in tail do b.Position=U(91-(i*17+d*.67)%94,y+58+sin(i+t*8)*11) b.Visible=fast or i<4 end
  score.Text=string.format('RUN  %05d',math.floor(d/30)) xp.Text='+'..snap.run.gain..' XP'
 end
end
local function typing(ch)
 local joints={}
 for _,j in ch:GetDescendants() do
  if j:IsA('AnimationConstraint') or j:IsA('Motor6D') then joints[j.Name]=j end
 end
 local function pose(name,angle)
  local j=joints[name] if j and j.Parent then j.Transform=angle end
 end
 local link=Run.PreSimulation:Connect(function()
  local t=if motionSettings.limited() then 0 else time()
  for i,side in {'Right','Left'} do
   local tap=sin(t*13+pi*i)*.062+sin(t*21)*.03
   pose(side..'Shoulder',A(1.09+tap,(i==1 and 1 or -1)*.14,.043*sin(t*4)))
   pose(side..'Elbow',A(.68+tap,0,0)) pose(side..'Wrist',A(-.23-tap*2,0,0))
  end
  pose('Waist',A(-.17+.027*sin(t*2),0,0)) pose('Neck',A(.34+.04*sin(t*3),.05*sin(t*1.6),0))
 end)
 return function()
  link:Disconnect()
  for n,j in joints do if n=='Waist' or n=='Neck' or n:match('Shoulder') or n:match('Elbow') or n:match('Wrist') then pose(n,F()) end end
 end
end
return function(gui,send)
 local root=rect(gui,0,0,1,1) root.Name='PCTraining' root.Size=P(1,0,1,0) root.ZIndex=7 root.Visible=false
 local card=rect(root,0,0,630,117,'080F18',4) card.AnchorPoint=Vector2.new(.5,1) card.Position=P(.5,0,1,-17)
 style.card(card,39,'8BEAFF','1680F5')
 local scale=obj('UIScale',card,{})
 local total=label(card,20,7,320,34,'',21,'FFFFFF') total.TextXAlignment=Enum.TextXAlignment.Left
 local rate=label(card,296,7,151,34,'',21,'76FF9A') rate.TextXAlignment=Enum.TextXAlignment.Right
 style.outline(total,2.4) style.outline(rate,2.4)
 local track=rect(card,18,48,430,23,'263342',4)
 local fill=rect(track,0,0,1,23,'FFFFFF',4)
 obj('UIGradient',fill,{Color=ColorSequence.new(C('1381F7'),C('40FBEB'))})
 local progress=label(track,0,-1,430,24,'',16) line(progress,'122454',2)
 local sub=label(card,19,75,430,32,'',17,'94BAFF')
 local leave=key(card,'Stop',466,21,145,73,'FF5E8B','D30037')
 local stopText=label(leave,0,0,145,73,'STOP',28) line(stopText,'630D2C',2)
 local launch=key(card,'Launch',466,8,145,51,'A9FF52','25BA47')
 line(label(launch,0,0,145,51,'THROW  ›',22),'104B24',2)
 launch.Visible=false
 launch.Activated:Connect(function() send('Launch') end)
 leave.Activated:Connect(function() send('Home') end)
 local chip=key(root,'CatchChip',0,0,182,97,'C563FF','6725F6') chip.AnchorPoint=Vector2.new(.5,.5)
 local cs=obj('UIScale',chip,{})
 local title=label(chip,2,1,178,55,'2x XP',39,'FFE957') line(title,'341555',3)
 style.outline(label(chip,0,50,182,28,'TAP TO BOOST',16),2)
 local timer=rect(chip,14,81,154,6,'FFF390',3)
 local banner=label(root,0,0,520,65,'',37,'FFE546') line(banner,'181335',3)
 banner.AnchorPoint=Vector2.new(.5,.5) local bs=obj('UIScale',banner,{})
 local pc={active=false}
 local snap,screen,draw,resetHands,started,origin,fov,hidden,focused
 local flash,previous,fast,blocked,phase,bar=0,nil,false,0,0,0
 chip.Activated:Connect(function()
  if not pc.active or not chip.Visible or time()<blocked then return end
  blocked=time()+.28 send('CatchChip',snap.run.serial)
 end)
 function pc.stop()
  if not pc.active then return end
  pc.active=false root.Visible=false resetHands() screen:Destroy()
  for part,alpha in hidden do if part.Parent then part.LocalTransparencyModifier=alpha end end
  local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Custom c.FieldOfView=fov c.CFrame=origin c.Focus=focused
  snap=nil previous=nil draw=nil
 end
 function pc.update(p,garden)
  if not (p and p.run and p.seated and garden and player.Character) then pc.stop() return end
  local station=garden:FindFirstChild('PC')
  if not station or not station:FindFirstChild('Screen') then pc.stop() return end
  local now=workspace:GetServerTimeNow()
  if pc.active and screen.Adornee~=station.Screen then pc.stop() end
  if not pc.active then
   local c=workspace.CurrentCamera
   pc.active=true started=time() origin=c.CFrame fov=c.FieldOfView focused=c.Focus
   screen,draw=display(gui.Parent,station.Screen)
   hidden={}
   for _,m in station:GetChildren() do
    if m.Name=='Cursor' or m.Name=='Terminal' then hidden[m]=m.LocalTransparencyModifier m.LocalTransparencyModifier=1 end
   end
   resetHands=typing(player.Character) root.Visible=true chip.Visible=false
   fast=false flash=-10 blocked=0 phase=0 bar=0
  end
  if p.run.boost>now and not fast then
   flash=time() banner.Text='OVERCLOCK!  2x XP' foley.play("Overclock")
  elseif previous and p.xp>previous.xp and (p.zone~=previous.zone or p.xp==p.run.cap or math.floor(p.distance/5)>math.floor(previous.distance/5)) and time()-flash>1 then
   flash=time() banner.Text=p.xp==p.run.cap and 'MAX POWER!' or 'POWER UP!  '..p.distance..'m' foley.play("Power")
  end
  snap=p previous=p fast=p.run.boost>now
 end
 function pc.step(dt)
  if not pc.active then return end
  local limited=motionSettings.limited()
  local t=if limited then 0 else time()-started
  local c=workspace.CurrentCamera local size=gui.AbsoluteSize
  local w,h=size.X,size.Y local narrow=w/h<.96
  local screenPart=screen.Adornee if not screenPart or not screenPart.Parent then return end
  local cf=screenPart.CFrame
  local eye=cf*V(narrow and .48 or 2.71,narrow and .24 or 1.08,narrow and 3.83 or 6.24)
  local point=cf*V(narrow and 0 or .34,narrow and -.13 or -.67,0)
  local target=CFrame.lookAt(eye,point)
  local z=if limited then 1 else math.clamp(t/.67,0,1) z=z*z*(3-2*z)
  local zoom=narrow and math.clamp(math.deg(2*math.atan(.79*c.ViewportSize.Y/c.ViewportSize.X)),80,114) or 49
  c.CameraType=Enum.CameraType.Scriptable c.FieldOfView=fov+(zoom-fov)*z c.CFrame=origin:Lerp(target,z) c.Focus=F(point)
  local now=workspace:GetServerTimeNow() local r=snap.run
  fast=r.boost>now phase+=dt*(fast and 1.46 or 1)
  draw(limited and 0 or phase,snap,fast)
  local max=snap.xp>=r.cap
  local s=math.min(1.32,(w-26)/634,h/455) scale.Scale=s
  card.Position=P(.5,0,1,-math.min(22,s*19))
  total.Text='POWER  '..snap.distance..'m     +'..compact(r.gain)..' XP'
  rate.Text=max and 'MAX' or '+'..xpRate(snap.speed*(fast and 2 or 1))..' XP/s'
  rate.TextColor3=C(fast and 'FFDD52' or '76FF9A')
  local goal=(snap.xp-r.base)/(r.goal-r.base)
  bar+=(math.clamp(goal,0,1)-bar)*math.min(dt*12,1) fill.Size=U(430*bar,23)
  progress.Text=compact(snap.xp)..' / '..compact(r.goal)..' XP'
  local ready=snap.distance>=60 and snap.research and snap.research.farthest<2
  launch.Visible=ready or max
  leave.Position=U(466,launch.Visible and 66 or 21)
  leave.Size=U(145,launch.Visible and 42 or 73)
  stopText.Size=leave.Size stopText.TextSize=launch.Visible and 18 or 28
  sub.Text=ready and snap.distance<140 and 'ZONE 2 READY    AIM FOR PERFECT'
   or (ready or max) and 'READY TO THROW    AIM FOR PERFECT'
   or fast and ('TURBO  x2         '..math.ceil(r.boost-now)..'s') or 'AUTO RUN         TAP THE PURPLE CHIP FOR 2x XP'
  chip.Visible=not max and now>=r.first and now<r.expires
  if chip.Visible then
   local side=r.serial%2==1 and 1 or -1
   local scaleChip=math.min(1.22,math.max(.78,s),w/238,h/200)
   cs.Scale=scaleChip*(1+.045*sin(t*6))
   local offset=math.max(0,math.min(w*.35,w*.5-scaleChip*102-9))
   chip.Position=P(.5,offset*side,0,math.max(63*scaleChip,(narrow and .14 or .24)*h)+5*sin(t*3))
   timer.Size=U(154*math.clamp((r.expires-now)/(r.expires-r.first),0,1),6)
  end
  local age=time()-flash banner.Visible=age<1.38
  if banner.Visible then
   banner.Position=P(.5,0,.135,limited and 0 or -age*13)
   bs.Scale=if limited then s else s*(1+.19*sin(pi*math.min(age/.32,1)))*math.min(1,(1.38-age)*5)
  end
 end
 return pc
end
