-- Shared by the camera, landmarks and the HUD. Distances on screen are
-- training metres. The meadow alone is stretched to fill the first valley.
local protocol=require(script.Parent.Protocol)
local route={}
local stretch=protocol.trackLength(1)

function route.metres(stages,studs)
 local edge=if stages[2] then stages[2][1] else protocol.trackLength(60)
 return math.min(math.max(0,studs),edge)/stretch+math.max(0,studs-edge)
end

-- Each entry already includes the zone, GPU, throw and active boosts. Ease
-- between adjacent server readings, including after a dropped render frame.
function route.luck(data,stage,progress)
 local nextStage=data.stages[stage+1]
 if not nextStage then return data.luck end
 local start=data.stages[stage][3]
 if progress>=1 then return nextStage[3] end
 local t=math.max(progress,0)
 return start+(nextStage[3]-start)*(t*t*(3-2*t))
end

function route.progress(data,stage,studs)
 local stages=data.stages
 local nextStage=stages[stage+1]
 local start=stages[stage][1]
 local finish=if nextStage then nextStage[1] else protocol.trackLength(data.d)
 local width=finish-start
 local fill=if width>0 then math.clamp((studs-start)/width,0,1) else 1
 local destination=if nextStage then math.round(route.metres(stages,finish)) else data.d
 local travelled=math.min(data.d,math.floor(route.metres(stages,studs)+.00001))
 return fill,travelled,math.max(0,destination-travelled)
end

-- Keep short routes continuous. On a long replay show about 118 studs of
-- launch and 130 of approach, with one cut under a smoothly tinted veil.
-- Both shots use the original arc, including its exact landing point.
function route.chaseProgress(t,span,quick)
 local p=protocol.flightProgress(t)
 if not quick or span<=300 then return p,0,false end
 local visible=248/span
 local approach=t>=.42
 local f=if approach then 1-(1-p)*visible else p*visible
 local shade=math.clamp(1.25-12*math.abs(t-.42),0,1)
 return f,shade*shade*(3-2*shade),approach
end

-- Sample the very same world-space parabola at fixed waypoints, so the
-- sculptures stay at the right altitude for both weak and maxed throws.
function route.position(from,target,d,f)
 return from:Lerp(target,f)+Vector3.new(.84*math.sin(math.pi*f*2),4*f*(1-f)*(14+math.min(d,660)*.046),0)
end

return table.freeze(route)
