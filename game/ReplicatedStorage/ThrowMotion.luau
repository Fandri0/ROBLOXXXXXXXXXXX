-- Local presentation. Drive animation transforms after the Animator, never weld to the character.
local Run=game:GetService('RunService')
local V,F,A=Vector3.new,CFrame.new,CFrame.Angles
local sin,cos,pi=math.sin,math.cos,math.pi
local function sat(x) return math.clamp(x,0,1) end
local function smooth(x) x=sat(x) return x*x*(3-2*x) end
local Motion={}
local foley=require(script.Parent.GardenSFX)
function Motion.rotor(gpu)
 local blades={}
 for _,p in gpu:GetChildren() do
  if p.Name=='Blade' then blades[p]=gpu:GetPivot():ToObjectSpace(p.CFrame) end
 end
 return function(angle)
  local pivot=gpu:GetPivot()*A(0,0,angle)
  for p,offset in blades do p.CFrame=pivot*offset end
 end
end
local function rig(ch,gpu)
 local root=ch and ch:FindFirstChild('HumanoidRootPart')
 local hand=ch and (ch:FindFirstChild('RightHand') or ch:FindFirstChild('Right Arm'))
 if not root or not hand then return end
 local joints,used={},{}
 for _,m in ch:GetDescendants() do
  if m:IsA('Motor6D') or m:IsA('AnimationConstraint') then joints[m.Name:gsub(' ','')]=m end
 end
 local classic=not joints.Waist
 local r={draw=0,throw=0,relax=0,hand=hand,root=root}
 local function pose(key,x,y,z)
  local j=joints[key]
  if j and j.Parent then
   local rot=A(x,y,z)
   if classic and key:find('Shoulder') then
    local basis=A(0,key=='RightShoulder' and pi/2 or -pi/2,0)
    rot=basis:Inverse()*rot*basis
   end
   used[j]=true
   j.Transform=rot:Lerp(j.Transform,r.relax)
  end
 end
 local link=Run.PreSimulation:Connect(function()
  if not root.Parent then return end
  local w,k=r.draw,r.throw
  local breath=.04*sin(time()*3)
  pose('Waist',.07+breath+.2*w-.61*k,-.28-.53*w+1.54*k,.07+.11*w-.32*k)
  pose('RightShoulder',-.21-.82*w+3.06*k,-.09,.97+.44*w-1.6*k+breath)
  pose('RightElbow',1.8+.28*w-1.92*k,0,0)
  pose('RightWrist',-.16+.44*k,.07,-.2)
  pose('LeftShoulder',.6+.93*w-2.22*k,0,-.52-.26*w+.4*k)
  pose('LeftElbow',.24+.51*k,0,0)
  pose('Neck',-.06-.12*w+.24*k,.23+.32*w-.9*k,0)
  if w>0 then
   pose('LeftHip',.24*w-.38*k,0,-.15*w)
   pose('RightHip',-.34*w+.51*k,0,.15*w)
   pose('RightKnee',-.31*w+.22*k,0,0)
  end
 end)
 gpu:ScaleTo(.435)
 local spin=Motion.rotor(gpu)
 function r.hold(cam)
  local point=hand.Position+root.CFrame.RightVector*.16+V(0,.37,0)
  if classic then point+=hand.CFrame.UpVector*-.93 end
  gpu:PivotTo(CFrame.lookAt(point,cam.CFrame.Position)*A(0,pi,0)*A(-.18,.27,-.23+.6*r.draw-.75*r.throw))
  spin(time()*8+5*r.draw)
  return point
 end
 function r.stop()
  link:Disconnect()
  for j in used do if j.Parent then j.Transform=CFrame.identity end end
 end
 return r
end
function Motion.ready(ch)
 local gpu=script.Parent.FlightCard:Clone()
 local r=rig(ch,gpu)
 if not r then gpu:Destroy() return end
 gpu.Name='ReadyCard' gpu.Parent=workspace
 local close=r.stop
 function r.stop() close() gpu:Destroy() end
 return r
end
function Motion.pitch(ch,gpu,active,film,data,scale)
 local r=rig(ch,gpu)
 if not r then return end
 local cam=workspace.CurrentCamera
 local start=time()
 local strong=film.strong
 local charge,windSound
 if strong then
  charge=Instance.new('ParticleEmitter') charge.Name='Overclock'
  charge.Texture='rbxasset://textures/particles/sparkles_main.dds'
  charge.Color=ColorSequence.new(Color3.fromHex('FFFDCE'),Color3.fromHex('FF9E15'))
  charge.LightEmission=1 charge.LightInfluence=0 charge.SpreadAngle=Vector2.new(180,180)
  charge.Lifetime=NumberRange.new(.2,.48) charge.Speed=NumberRange.new(1.2,5)
  charge.Size=NumberSequence.new(.28,0) charge.Rate=0 charge.Parent=gpu.PCB
  windSound=Instance.new('Sound') windSound.SoundId='rbxasset://sounds/action_falling.ogg'
  windSound.Volume=0 windSound.Parent=gpu windSound:Play() windSound.TimePosition=3.1
 end
 local function animate()
  local point
  local aspect=cam.ViewportSize.X/cam.ViewportSize.Y
  local wide=math.max(1,.93/aspect)
  -- Frame the avatar relative to their facing, even when they walked up sideways.
  local forward=r.root.CFrame.LookVector
  local yaw=math.atan2(-forward.X,-forward.Z)
  local arc=(yaw+2.24+pi)%(2*pi)-pi
  while active() and r.hand.Parent and r.root.Parent do
   local age=time()-start
   local t=age
   local matte=0
   if strong then
    -- Ease into a suspended moment, then accelerate through the release.
    if age<.64 then t=age
    elseif age<1.45 then t=.64+.28*(age-.64)/.81
    else t=.92+(age-1.45)*1.46 end
    matte=smooth(age/1.03)
    windSound.Volume=if foley.enabled() then .28*matte else 0
    windSound.PlaybackSpeed=.63+.52*matte
    charge.Rate=86*matte
   end
   local wind=smooth((t-.12)/.77)
   local whip=smooth((t-.92)/.29)
   r.draw=wind r.throw=whip
   local root=r.root.Position
   local head=root+V(0,1.08,0)
   local hand=r.hand.Position+V(0,.35,0)
   local zoom=smooth((t-.55)/.4)
   local focus=head:Lerp(hand,.36+.46*zoom-.39*whip)
   local angle=.49+.31*(1-wind)+arc*(1-whip)
   local fit=wide+matte*(math.max(1.11,1.58/aspect)-wide)
   local dist=(6.05+2.6*sin(wind*pi)-1.77*zoom+3.8*whip)*fit
   if strong then angle+=.22*sin(pi*matte)-.12*zoom*(1-whip) end
   cam.FieldOfView=53-9*zoom+23*whip
   cam.CFrame=CFrame.lookAt(focus+V(sin(angle)*dist,.67-1.47*wind+2*whip,cos(angle)*dist),focus)*A(0,0,.052-.14*wind+.12*whip)
   cam.Focus=F(focus)
   point=r.hold(cam)
   film.wind(data,t,scale,matte)
   if t>=1.19 then
    foley.play(if data.perfect then "Perfect" else "Throw")
    if charge then charge.Rate=0 charge:Emit(44) windSound:Destroy() end
    task.spawn(function()
     local release=time()
     while active() and r.root.Parent and r.relax<1 do
      r.relax=smooth((time()-release)/.34)
      Run.PreSimulation:Wait()
     end
     r.stop()
    end)
    return point
   end
   Run.RenderStepped:Wait()
  end
 end
 local ok,result=pcall(animate)
 if not ok or not result then r.stop() end
 if not ok then error(result) end
 return result
end
return Motion
