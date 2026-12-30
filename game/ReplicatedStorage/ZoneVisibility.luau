-- Map ornaments such as StarArchive's constellation have CanQuery=false,
-- so ordinary camera raycasts pass through them. Keep a throw-local index
-- of the streamed map and test only the short segment from lens to GPU.
local Run=game:GetService('RunService')
local sight={}
local cell=24
local padding=Vector3.one*1.65

-- Intersect a finite segment with an oriented box expanded by the card's
-- silhouette. Parallel segments and a camera inside the box are valid.
local function clip(start,delta,r,lo,hi)
 if math.abs(delta)<.00001 then
  return lo,if math.abs(start)<=r then hi else -1
 end
 local a,b=(-r-start)/delta,(r-start)/delta
 return math.max(lo,math.min(a,b)),math.min(hi,math.max(a,b))
end

local function blocks(p,radius,eye,span,centre,reach)
 local frame=p.CFrame
 if math.abs(frame.X-centre.X)>radius+reach.X or math.abs(frame.Y-centre.Y)>radius+reach.Y then
  return false
 end
 local start=frame:PointToObjectSpace(eye)
 local delta=frame:VectorToObjectSpace(span)
 local h=p.Size*.5+padding
 local lo,hi=clip(start.Y,delta.Y,h.Y,0,1)
 if lo>hi then return false end
 lo,hi=clip(start.X,delta.X,h.X,lo,hi)
 if lo>hi then return false end
 lo,hi=clip(start.Z,delta.Z,h.Z,lo,hi)
 return lo<=hi
end

function sight.prepare(owner,root)
 root=root or workspace:FindFirstChild('NeuroGarden')
 if not root then return end
 local cells,hidden={},{}
 local closed=false
 local cursor,stamp=1,0
 local pending=root:GetDescendants()
 local warming,added,destroying

 local function add(p)
  if closed or not p:IsA('BasePart') or not p.Parent or p.Transparency>=1 then return end
  local pos=p.Position
  local half=p.Size.Magnitude*.5
  -- Cheap sphere rejection before inserting a part. Keep the floor solid.
  if math.abs(pos.X)>57+half or pos.Z>58+half or pos.Y+half< -20 then return end
  local cf,size=p.CFrame,p.Size
  local ext=(cf.XVector:Abs()*size.X+cf.YVector:Abs()*size.Y+cf.ZVector:Abs()*size.Z)*.5
  if pos.Y+ext.Y< -20.7 then return end
  -- Moving rotors spin about Z. The extra margin also covers floating
  -- decorations and the radius of the lens-to-card visibility corridor.
  for i=math.floor((pos.Z-ext.Z-3)/cell),math.floor((pos.Z+ext.Z+3)/cell) do
   local bucket=cells[i]
   if not bucket then bucket={} cells[i]=bucket end
   bucket[p]=half
  end
 end

 local function warm(limit)
  for i=cursor,math.min(#pending,cursor+limit-1) do add(pending[i]) end
  cursor+=limit
  if cursor>#pending then
   warming:Disconnect() warming=nil
   pending=nil
  end
 end

 local function close()
  if closed then return end
  closed=true
  if warming then warming:Disconnect() warming=nil end
  added:Disconnect() destroying:Disconnect()
  for p,entry in hidden do p.LocalTransparencyModifier=entry.original end
  table.clear(hidden) table.clear(cells) pending=nil
 end

 local function update(eye,card)
  if closed then return end
  if pending then warm(#pending+1) end
  stamp+=1
  local span=card-eye
  local centre=(card+eye)*.5
  local reach=span:Abs()*.5+Vector3.one*3
  for i=math.floor(math.min(eye.Z,card.Z)/cell),math.floor(math.max(eye.Z,card.Z)/cell) do
   local bucket=cells[i]
   if not bucket then continue end
   for p,radius in bucket do
    if not p.Parent then
     bucket[p]=nil
    elseif blocks(p,radius,eye,span,centre,reach) then
     local entry=hidden[p]
     if not entry then
      entry={original=p.LocalTransparencyModifier}
      hidden[p]=entry
      p.LocalTransparencyModifier=1
     end
     entry.stamp=stamp
    end
   end
  end
  for p,entry in hidden do
   if entry.stamp~=stamp then
    p.LocalTransparencyModifier=entry.original
    hidden[p]=nil
   end
  end
 end

 -- Spread initial indexing across the wind-up. Later streamed objects
 -- enter directly. Both subscriptions are scoped to this LocalFlight.
 added=root.DescendantAdded:Connect(add)
 destroying=owner.Destroying:Connect(close)
 warming=Run.Heartbeat:Connect(function() if pending then warm(1200) end end)
 return {update=update,close=close}
end

return table.freeze(sight)
