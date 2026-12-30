-- Fixed miniatures for the flight lane and its matching map key. Each
-- sculpture faces +Z, with the origin at its centre. No asset fetches.
local V,F,A,C=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromHex
local pi,sin,cos=math.pi,math.sin,math.cos
local white,ink='FFFCEB','131C42'
local art={}
local function palette(name,accent,secondary,shade)
 return {name=name,accent=accent,secondary=secondary,shade=shade}
end

art.themes={
 palette('SproutTerminal','A7FF73','46DF91','15545E'),
 palette('CoolantDrop','7DFBFF','1988FF','183E94'),
 palette('BrokenPacket','FF8FE2','63FFFF','542476'),
 palette('LaserFocus','FF966A','FF3944','67264C'),
 palette('InductionCoil','FFCE6D','F96F32','752833'),
 palette('CachePrism','95FFFF','9491FF','403995'),
 palette('TurboRotor','FFF271','FF9F31','713C30'),
 palette('BassStack','64FFEC','FF4DAA','50257C'),
 palette('FusionAtom','FFDE5E','FF643B','94234E'),
 palette('ThunderCell','90F5FF','FFE456','3455B6'),
 palette('StellarCodex','FFE87F','CB8AFF','5B34A2'),
 palette('RelaySatellite','BBFF8C','36EFD3','1B4874'),
 palette('Hourglass','FFDE87','FF789C','6F304D'),
 palette('GravityWell','FFB361','BE81FF','521CA2'),
 palette('PulseHeart','82FFF2','FF5085','3841B2'),
 palette('ReefDrifter','FFAF97','56FFE9','185393'),
 palette('CloudLiner','FFF3AC','FFA342','384CB3'),
 palette('SolarBloom','B5FF6D','FF77C5','126248'),
 palette('IceLattice','B0FFFF','75B4FF','194A9F'),
 palette('SpectrumWheel','FFEC78','FF63B8','50258F'),
}

function art.make(stage)
 local theme=art.themes[stage]
 local a,b,d=theme.accent,theme.secondary,theme.shade
 local model=Instance.new('Model')
 model.Name=theme.name
 local function solid(shade,size,frame,shape,glow)
  local p=Instance.new('Part')
  p.Name=glow and 'Lumen' or 'Enamel'
  p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false p.CastShadow=false
  if shape then p.Shape=shape end
  p.Material=glow and Enum.Material.Neon or Enum.Material.SmoothPlastic
  p.Color=C(shade) p.Size=size p.CFrame=frame
  p.Parent=model
  return p
 end
 local function box(color,x,y,z,w,h,depth,tilt,lit)
  solid(color,V(w,h,depth),F(x,y,z)*A(0,0,tilt or 0),nil,lit)
 end
 local function orb(color,x,y,z,r,lit)
  solid(color,V(r,r,r)*2,F(x,y,z),Enum.PartType.Ball,lit)
 end
 local function disk(color,x,y,z,r,h,lit)
  solid(color,V(h,r*2,r*2),F(x,y,z)*A(0,pi/2,0),Enum.PartType.Cylinder,lit)
 end
 local function bar(color,from,to,w,lit)
  local dir=to-from
  local up=if math.abs(dir.Unit.Y)>.95 then V(1,0,0) else V(0,1,0)
  solid(color,V(w,w,dir.Magnitude+.06),CFrame.lookAt((from+to)/2,to,up),nil,lit)
 end
 local function orbit(color,frame,rx,ry,w,segments)
  local last=frame*V(rx,0,0)
  for i=1,segments do
   local angle=i*2*pi/segments
   local point=frame*V(rx*cos(angle),ry*sin(angle),0)
   bar(color,last,point,w,true)
   last=point
  end
 end

 if stage==1 then -- A garden terminal with a sprout and a smiling CRT.
  box(d,0,-.4,0,7.2,4.9,3)
  box(b,0,-.4,1.3,6.9,4.6,.8)
  box(ink,0,-.4,1.73,6,3.8,.22)
  for _,s in {-1,1} do
   box(a,s*1.35,.03,1.9,.55,1.28,.25,0,true)
   box(a,s*.9,-1.05,1.9,.4,.4,.23,0,true)
   box(s<0 and b or a,s*1.03,3.1,0,2.4,1.14,1.4,s*.5)
  end
  box(a,0,-1.43,1.9,1.52,.38,.21,0,true)
  box(d,0,2.45,0,.49,1.3,.52)
  box(d,0,-3.04,0,2,.8,1.68)
  box(b,0,-3.64,0,4,.46,2)
 elseif stage==2 then -- A drop inside an open cooling collar.
  orb(b,0,-.45,0,2.34)
  box(b,0,1.25,0,2.92,2.92,2,pi/4)
  orb(a,-.52,-.58,1,1.54)
  orb(white,-.96,.21,2.16,.46,true)
  orbit(a,F(0,-1.8,0)*A(.96,0,.11),4,3.3,.27,12)
  orb(a,3.1,1.51,-.5,.6)
  orb(white,2.29,2.93,0,.35,true)
  orb(b,-3,2.06,0,.43)
 elseif stage==3 then -- Three displaced RGB plates make a broken packet.
  for i=-1,1 do
   local shift=if i==0 then .77 else -.44
   box(b,shift-.58,i*2,.06,6.33,1.86,2.3)
   box('ED269E',shift+.55,i*2,.24,6.33,1.86,2.45)
   box(d,shift,i*2,.59,6.24,1.85,2.38)
   box(white,shift,i*2+(i==0 and .36 or 0),1.85,1.15,i<0 and 1 or 1.53,.22,0,true)
  end
  box(a,-2.62,3.56,0,2,.5,.75)
  box(b,2.55,-3.62,.2,2.85,.38,.76,0,true)
 elseif stage==4 then -- Aperture, four open reticle jaws, hot central diode.
  disk(d,0,0,0,2.74,2.78)
  disk(b,0,0,1.42,2.21,.36)
  disk(ink,0,0,1.68,1.7,.3)
  disk(a,0,0,1.91,1.12,.33,true)
  orb(white,0,0,2,.61,true)
  for i=0,3 do
   local cf=A(0,0,pi*i/2+pi/4)
   solid(b,V(2.8,.68,1.04),cf*F(0,3.55,0))
   solid(a,V(.49,1.35,1.2),cf*F(0,2.84,.5),nil,true)
  end
 elseif stage==5 then -- Copper windings and alternating hot bands.
  for _,s in {-1,1} do
   solid(d,V(.89,6.72,6.72),F(0,s*3,0)*A(0,0,pi/2),Enum.PartType.Cylinder)
   solid(a,V(.46,4.4,4.4),F(0,s*3.59,0)*A(0,0,pi/2),Enum.PartType.Cylinder,true)
   box('FFC361',s*2.88,-1,1.1,.42,3.83,.48)
  end
  for i=-3,3 do
   local lit=i%2==0
   local size=if lit then 5.41 else 4.77
   solid(if lit then b else a,V(.75,size,size),F(0,i*.75,0)*A(0,0,pi/2),Enum.PartType.Cylinder,not lit)
  end
 elseif stage==6 then -- A suspended cache shard between two facets.
  for i=-1,1 do
   local cf=F(i*2.73,-math.abs(i)*.78,0)*A(0,0,-i*.34)
   local h=if i==0 then 3.78 else 2.3
   local r=if i==0 then 1.11 else .72
   solid(d,V(r*2,h,r*2),cf*A(0,pi/4,0))
   solid(i==0 and a or b,V(r*.92,h,.28),cf*F(-r*.59,0,r*.91)*A(0,-pi/4,0))
   for _,s in {-1,1} do
    solid(s==1 and a or b,V(r*1.64,r*1.64,r*1.64),cf*F(0,s*h/2,0)*A(0,0,pi/4))
   end
  end
  box(white,1.5,2.73,0,.32,1.26,.34,0,true)
  box(white,1.5,2.73,0,1.27,.33,.32,0,true)
 elseif stage==7 then -- Angled scoop blades cast against a charcoal housing.
  disk(d,0,0,0,3.92,1.83)
  disk(ink,0,0,.94,3.46,.32)
  for i=0,6 do
   local frame=A(0,0,2*pi*i/7)*F(0,2.09,1.48)*A(0,.29,-.39)
   solid(i%2==0 and a or b,V(1.03,2.23,.54),frame)
   solid(white,V(1.03,.22,.59),frame*F(0,.88,0),nil,true)
  end
  disk(d,0,0,1.58,1.31,1.02)
  disk(a,0,0,2.12,.79,.24,true)
 elseif stage==8 then -- Two speaker cones with a stereo meter on each edge.
  box(d,0,0,0,5.28,7.57,2.4)
  box(ink,0,0,1.2,4.8,7.04,.39)
  for _,spec in {{-1.11,2.12,b},{2.04,1.14,a}} do
   local y,r,color=table.unpack(spec)
   disk(color,0,y,1.5,r,.38)
   disk(d,0,y,1.76,r*.78,.21)
   disk(color,0,y,1.97,r*.49,.3,true)
  end
  for _,s in {-1,1} do
   for i=1,5 do box(i>=4 and b or a,s*3.4,i*1.02-3.54,0,.8,.67,.91,0,i==5) end
  end
 elseif stage==9 then -- Interlocked magnetic fields enclosing a hot plasma.
  orb(b,0,0,0,2.32)
  orb(a,-.37,.19,.96,1.59,true)
  orb(white,-.7,.56,2.21,.56,true)
  for _,s in {-1,1} do
   local cf=A(0,0,s*.78)*A(.48,0,0)
   orbit(s<0 and b or a,cf,4.62,2.04,.28,12)
   local v=cf*V(s*4.62,0,0)
   orb(white,v.X,v.Y,v.Z,.57,true)
  end
 elseif stage==10 then -- Lightning fork breaking out of a storm cloud.
  for i=-1,1 do
   orb(d,i*2.11,1.27,0,1.82)
   orb(i==0 and white or a,i*2.11,1.85+1.06*(1-math.abs(i)),.54,1.63)
  end
  for _,s in {-1,1} do
   box(a,s*2.86,-1.59,0,.39,1.79,.52,-.46,true)
   box(a,s*2.07,-3.02,0,.33,.8,.47,-.46)
  end
  box(b,-.12,.54,2.02,1.3,3.47,.85,-.56,true)
  box(b,.06,-.66,2.05,3,1.01,.92,.19,true)
  box(b,.24,-2.15,2.06,1.19,3.83,.94,-.58,true)
 elseif stage==11 then -- Open codex with gilded pages and a floating star.
  for _,s in {-1,1} do
   local cf=F(s*1.85,-1.39,0)*A(.1,s*.32,s*.23)
   solid(d,V(4.19,3.49,1.27),cf)
   solid(a,V(3.83,3.16,1.09),cf*F(0,.12,.43))
   solid(white,V(3.68,2.81,.8),cf*F(0,.21,.77))
   for i=1,3 do solid(b,V(2.49,.18,.1),cf*F(0,i*.52-.79,1.19)) end
  end
  box(b,0,-1.74,1.13,.41,3.68,.37)
  box(a,0,2.47,0,2.16,2.16,1.17,pi/4,true)
  box(white,0,2.47,.68,.39,4.05,.36,0,true)
  box(white,0,2.47,.64,3.98,.37,.31,0,true)
 elseif stage==12 then -- Communications relay with solar panel arrays.
  box(white,0,0,0,2.53,3.05,2.4)
  disk(d,0,-.26,1.32,1.05,.57)
  disk(b,0,-.26,1.68,.73,.27,true)
  for _,s in {-1,1} do
   box(d,s*2.74,0,0,2.99,2.88,.5)
   for x=1,2 do
    for y=-1,1 do box(b,s*(1.97+x*.7),y*.85,.31,.53,.69,.19) end
   end
   box(a,s*4.08,0,0,.26,2.95,.59,0,true)
  end
  box(d,0,2.24,0,.46,1.77,.5)
  disk(d,0,2.94,0,1.15,.84)
  disk(a,0,2.94,.39,.86,.27)
  orb(white,0,2.94,1.28,.38,true)
  box(a,0,-2.27,0,1.45,.78,1.51)
 elseif stage==13 then -- A pair of reservoirs joined by a thin line of sand.
  for _,s in {-1,1} do
   box(d,0,s*3.47,0,6.35,.76,3.54)
   box(a,0,s*3.77,0,5.78,.41,3.83)
   box(b,s*2.83,0,0,.37,6.36,.71)
   for _,side in {-1,1} do
    bar('88F8FF',V(side*.24,0,.7),V(side*2.27,s*3.08,.7),.37,true)
   end
  end
  box(a,0,0,0,.31,5.03,.34,0,true)
  for i=0,3 do
   box(a,0,2.1-.48*i,0,3.09-i*.67,.51,1.31)
   box(a,0,-2.8+.38*i,0,3.98-i*.85,.45,1.44)
  end
 elseif stage==14 then -- Split accretion disc around an unlit black core.
  disk(b,0,0,-.55,3.07,.75,true)
  orb('100826',0,0,0,2.75)
  orbit(a,A(0,0,.29)*A(1.35,0,0),4.53,3.58,.33,18)
  box(white,.16,-.71,3.5,4.32,.22,.35,.29,true)
  for i=0,4 do
   local angle=i*2*pi/5+.31
   box(i%2==0 and a or b,cos(angle)*3.91,sin(angle)*3.49,-.88,.5,.5,.48,angle)
  end
 elseif stage==15 then -- A three-dimensional pixel heart with a pulse trace.
  for i,h in {2,4,5,5,4,5,5,4,2} do
   local lower=math.max(-3.17,-3.17+math.abs(i-5)*.81)
   box(d,(i-5)*.83,lower+h*.63,0,.84,h*1.26,1.85)
   box(b,(i-5)*.83,lower+h*.63,.93,.84,h*1.26-.29,.54)
  end
  box(white,-1.85,2.45,1.29,1.19,.47,.23,0,true)
  local prev=V(-4.37,.59,1.53)
  for _,p in {{-1.6,.59},{-1.03,1.58},{-.21,-.67},{.62,2.01},{1.37,.59},{4.35,.59}} do
   local v=V(p[1],p[2],1.53)
   bar(a,prev,v,.34,true) prev=v
  end
 elseif stage==16 then -- A luminous jellyfish with curling, beaded tentacles.
  orb('E85587',0,1.58,0,2.85)
  orb(a,-.52,1.81,.57,2.44)
  solid(b,V(.61,6.59,6.59),F(0,.39,0)*A(0,0,pi/2),Enum.PartType.Cylinder,true)
  for i=-2,2 do
   local head=V(i*1.21,.35,.02)
   for j=1,3 do
    local tail=V(i*1.16+.48*sin(i*2+j*1.69),.23-j*(1.46-math.abs(i)*.19),.4*cos(j+i))
    bar(i%2==0 and a or b,head,tail,.4,j==3)
    head=tail
   end
   orb(b,head.X,head.Y,head.Z,.34,true)
  end
  orb(white,-1.4,2.9,1.94,.37,true)
 elseif stage==17 then -- Passenger airship with a keel, tailplane and windows.
  for i=-2,2 do
   local r=2.14-math.abs(i)^2*.18
   solid(i%2==0 and white or b,V(1.41,r*2,r*2),F(i*1.39,.69,0),Enum.PartType.Cylinder)
  end
  orb(white,-3.07,.69,0,1.32)
  box(d,3.08,1.19,0,1.26,3.36,.7,.25)
  box(b,3.61,.71,0,1.5,.4,4.07)
  box(d,0,-1.66,0,4.52,1.3,1.68)
  for i=-2,2 do box(a,i*.73,-1.64,.88,.46,.54,.23,0,true) end
  for _,s in {-1,1} do
   orb(white,s*2.69,-2.41,-.54,.91)
   orb(white,s*1.74,-2.8,-.52,.62)
  end
 elseif stage==18 then -- Two layers of angled solar petals and a bright seed.
  for i=0,9 do
   local frame=A(0,0,i*pi/5)
   solid(i%2==0 and b or 'FF3D88',V(1.59,3.32,1.25),frame*F(0,2.44,-.45)*A(.21,0,-.12))
   solid(i%2==0 and a or 'FFE252',V(.81,1.95,.94),frame*F(0,1.93,.36)*A(-.23,0,.21))
  end
  disk(d,0,0,.22,1.85,.86)
  orb('FFE252',0,0,1.01,1.37,true)
  orb(white,-.43,.48,2.07,.4,true)
 elseif stage==19 then -- Hexagonal ice processor with forked conductor traces.
  disk(d,0,0,0,1.76,1.22)
  box(b,0,0,.69,2.41,2.41,1.09,pi/4)
  box(white,0,0,1.29,1.47,1.47,.38,pi/4,true)
  for i=0,5 do
   local cf=A(0,0,i*pi/3)
   solid(a,V(.51,3.22,.61),cf*F(0,2.6,.12),nil,true)
   solid(b,V(.99,.99,1.01),cf*F(0,4.01,0)*A(0,0,pi/4))
   for _,s in {-1,1} do
    solid(a,V(.42,1.84,.5),cf*F(s*.56,2.94,0)*A(0,0,-s*.76))
   end
  end
 elseif stage==20 then -- Seven enamel vanes opening onto an iridescent centre.
  for i,hue in {'FF3379','FF932E','FFE864','85F657','49F5F7','6297FF','BB63FF'} do
   local cf=A(0,0,2*pi*i/7)
   solid(d,V(2.84,2.93,1.08),cf*F(0,2.53,-.42)*A(0,.53,.58))
   solid(hue,V(2.51,2.78,1.02),cf*F(0,2.53,.1)*A(0,.53,.58))
   solid(hue,V(.89,.89,.73),cf*F(.26,4.33,0)*A(0,0,pi/4),nil,true)
  end
  disk(d,0,0,.63,2.08,1.39)
  orb(a,0,0,1.3,1.53,true)
  box(white,0,0,2.8,.44,3.96,.21,0,true)
  box(white,0,0,2.8,3.96,.44,.28,0,true)
 end

 model.WorldPivot=F()
 return model
end
return table.freeze(art)
