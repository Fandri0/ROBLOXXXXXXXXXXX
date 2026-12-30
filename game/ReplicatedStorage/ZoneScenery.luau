-- Flight-only scenic dressing. No global descendants, camera listeners,
-- Heartbeat, streaming assumptions or changes to collisions in NeuroGarden.
local art=require(script.Parent.ZoneArt)
local route=require(script.Parent.ZoneRoute)
local protocol=require(script.Parent.Protocol)
local V,F,A,C=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromHex

local scenery={}
-- One map miniature per district leaves space to see the physical
-- landmarks. Positions are measured from each zone entrance.
local sites={44,39,48,53,86,66,34,101,64,146,101,48,123,88,212,137,48,109,153,95}
local ahead,behind=132,25

local function sculpture(index,parent,side,centre,scale,tilt)
 local model=art.make(index)
 model:ScaleTo(scale)
 model:PivotTo(F(centre+V(side*14.5,0,0))*A(-.11,-side*.38,tilt))
 model.Parent=parent
 return model
end

-- Travel-facing arrowheads mark the change in district even when the
-- previous zone has the same hue. Always leave the centre open.
local function threshold(index,parent,centre)
 local gate=Instance.new('Model')
 gate.Name='RouteFins'
 local colors=art.themes[index]
 for _,side in {-1,1} do
  for i=0,2 do
   local p=Instance.new('Part')
   p.Name='Vane'
   p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false p.CastShadow=false
   p.Size=V(2.78,.23,.84)
   p.Material=i==2 and Enum.Material.Neon or Enum.Material.SmoothPlastic
   p.Color=C(i==0 and colors.shade or i==1 and colors.secondary or colors.accent)
   p.CFrame=F(centre+V(side*12.5,0,1.72*i))*A(0,-side*.62,side*.18)
   p.Parent=gate
  end
 end
 gate.Parent=parent
 return gate
end

-- A small stationary sign next to the landing, also used without the chase
-- in reduced motion mode. It is never attached to the reward or the player.
local function landingMark(data,folder,target)
 local stage=protocol.stageAt(data.stages,-target.Z)
 local side=if stage%2==0 then 1 else -1
 return sculpture(stage,folder,side,target+V(0,3.46,-4),.66,side*.08)
end

function scenery.landed(data,folder,target)
 local update=require(script.Parent.ZoneAir)(folder,data.stages)
 update(-target.Z)
 return landingMark(data,folder,target)
end

function scenery.flight(data,folder,from,target)
 local events={}
 local distance=-target.Z
 local function schedule(stage,at,side,scale)
  local f=math.clamp((at+from.Z)/(distance+from.Z),0,1)
  local pos=route.position(from,target,data.d,f)
  local height=if side then math.clamp(pos.Y-1.6,-14,36) else math.max(-20,pos.Y-4.4)
  -- The throw can start anywhere across the launch pad. Keep the signs
  -- centred on its actual arc, and outside steep diagonal camera passes.
  if side and math.abs(from.X-target.X)>.21*(distance+from.Z) then
   side=math.sign(from.X-target.X)
  end
  table.insert(events,{at=at,stage=stage,centre=V(pos.X,height,-at),side=side,scale=scale})
 end
 for i,entry in data.stages do
  if entry[1]>distance then break end
  if i>1 then schedule(i,entry[1]) end
  local at=entry[1]+sites[i]
  if at<=distance-24 then schedule(i,at,if i%2==0 then -1 else 1,.79) end
 end
 local first,nextIndex=1,1
 local landed
 local function update(studs)
  -- A monotone cursor bounds the work independently of the throw length.
  -- Also discard as-yet-unseen events on unusually large frame jumps.
  while events[first] and events[first].at<studs-behind do
   local item=events[first]
   if item.model then item.model:Destroy() item.model=nil end
   first+=1
  end
  nextIndex=math.max(first,nextIndex)
  while events[nextIndex] and events[nextIndex].at<=studs+ahead do
   local item=events[nextIndex]
   if item.side then
    item.model=sculpture(item.stage,folder,item.side,item.centre,item.scale,-item.side*.12)
   else
    item.model=threshold(item.stage,folder,item.centre)
   end
   nextIndex+=1
  end
  if not landed and distance-studs<ahead then
   landed=landingMark(data,folder,target)
  end
 end
 -- A skip can lead directly to a static event reward, before LocalFlight
 -- is destroyed. Keep only the landing sign on an uninterrupted flight.
 local function finish(completed)
  for i=first,nextIndex-1 do
   events[i].model:Destroy()
  end
  if landed and not completed then landed:Destroy() end
 end
 return update,finish
end

return table.freeze(scenery)
