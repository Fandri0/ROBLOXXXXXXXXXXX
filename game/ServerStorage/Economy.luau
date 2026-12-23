-- Server-side, use with Balance. No networking or persistence in this module.
local B = if script then require(script.Parent.Balance) else require("./Balance")
local E = { MaxCoins10 = 4000000000000000, MaxXP=900000000000, MaxDistance=2635 }
local function numberOk(n)
 return type(n)=="number" and n==n and math.abs(n)<math.huge
end
-- Meter is a SERVER result in [0,1]. target can only lower the reachable maximum.
function E.Distance(xp,meter,target)
 assert(numberOk(xp) and numberOk(meter),"Invalid distance inputs")
 xp=math.clamp(xp,0,E.MaxXP)
 local reach=E.MaxDistance
 for _,z in ipairs(B.zones) do
  if xp<z.nextXP then
   local a=if z.id==1 then 50 else z.start
   reach=math.min(E.MaxDistance,a+(z.stop-a)*(xp-z.xp)/(z.nextXP-z.xp))
   break
  end
 end
 if target~=nil then
  local zone=assert(B.zones[target],"Unknown zone")
  reach=math.min(reach,zone.stop-1)
 end
 -- Preserve the upper half of the meter and starter throws. A light tap can
 -- always reach the valley, even after the player has trained past zone three.
 local strength=math.clamp(meter,0,1)
 local distance=reach*(0.6+0.4*strength)
 if strength<.5 and reach>50 then distance=30+strength*2*(reach*.8-30) end
 local d=math.floor(distance)
 for i=#B.zones,1,-1 do if d>=B.zones[i].start then return d,i end end
 return 0,1
end
-- owned is server-owned, an array of numeric GPU ids. #15 is never included in its own base.
function E.Luck(gpu,owned)
 local card=assert(B.gpus[gpu])
 assert(table.find(owned,gpu),"GPU not owned")
 if card.luck then return card.luck end
 local best=1
 for _,id in ipairs(owned) do best=math.max(best,B.gpus[id].luck or 0) end
 return best*card.bestStandardMultiplier
end
function E.Odds(zoneId,luck)
 local z=assert(B.zones[zoneId])
 assert(numberOk(luck) and luck>=1 and luck<=90)
 local rows,total={},0
 local L=luck*z.luck
 for k,id in ipairs(z.pool) do
  local w=B.models[id].weight*L^((k-1)/(#z.pool-1))
  total+=w
  table.insert(rows,{id=id,p=w})
 end
 for _,x in ipairs(rows) do x.p/=total end
 return rows
end
function E.Rate10(id,skin)
 return assert(B.models[id].rates10[skin])
end
-- Three independent uniforms provided by a server Random instance, no client inputs.
function E.Roll(zoneId,luck,random01)
 local rows=E.Odds(zoneId,luck)
 local function next01()
  local x=random01()
  assert(numberOk(x) and x>=0 and x<=1)
  return math.min(x,1-1e-12)
 end
 local u=next01()
 local item=rows[#rows]
 for _,x in ipairs(rows) do
  if u<x.p then item=x break end
  u-=x.p
 end
 local v=math.floor(next01()*10000)
 local skin=1
 for i,w in ipairs(B.skinWeights) do if v<w then skin=i break end v-=w end
 local giant=next01()<B.giantChance
 local exact=item.p*(B.skinWeights[skin]/10000)*(if giant then B.giantChance else 1-B.giantChance)
 return {id=item.id,skin=skin,giant=giant,pExact=exact,rate10=E.Rate10(item.id,skin)}
end
function E.Offline10(rate10,seconds)
 assert(numberOk(rate10) and rate10>=0 and numberOk(seconds))
 return math.floor(rate10*math.clamp(math.floor(seconds),0,28800)/10)
end
function E.Sale10(id,skin)
 return E.Rate10(id,skin)*5
end
function E.Deposit10(old,amount)
 assert(numberOk(old) and numberOk(amount) and old>=0 and amount>=0)
 return math.min(E.MaxCoins10,math.floor(old)+math.floor(amount))
end
return table.freeze(E)
