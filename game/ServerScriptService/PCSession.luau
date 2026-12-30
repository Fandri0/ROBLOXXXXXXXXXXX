-- One authoritative timeline per player; no client-supplied duration, clock or multiplier.
local Bonds=require(game.ServerStorage.Bonds)
local Pets=require(game.ServerStorage.Pets)
local PC={}
local function schedule(s,now,delay)
 s.chipAt=now+delay
 s.chipUntil=s.chipAt+5+Bonds.passives(s.p).chip+Pets.perk(s.p,"chip")
 s.chipSerial=(s.chipSerial or 0)+1
end
function PC.seat(s,seated,now)
 s.seated=seated
 s.boostUntil=0
 s.untilTick=0
 s.sessionXP=seated and s.p.xp or nil
 if seated then schedule(s,now,3) end
end
function PC.claim(s,serial,now)
 if not s.seated or not s.chipAt or serial~=s.chipSerial or now<s.chipAt or now>=s.chipUntil then return false end
 local h=s.garden.PC.Seat.Occupant
 if not h or h.Health<=0 or h.Parent~=s.player.Character then return false end
 local duration=8+Bonds.passives(s.p).boost+Pets.perk(s.p,"boost")
 s.boostUntil=now+duration
 s.untilTick=s.p.lastTick+duration
 schedule(s,now,11+math.random(0,3))
 return true
end
function PC.bonus(s,now)
 if not s.seated then return 0 end
 return math.max(0,math.min(now,s.untilTick)-s.p.lastTick)
end
function PC.state(s,now)
 if not s.seated then return nil end
 if now>=s.chipUntil then schedule(s,now,math.random(5,8)) end
 return {serial=s.chipSerial,first=s.chipAt,expires=s.chipUntil,boost=s.boostUntil,gain=s.p.xp-s.sessionXP}
end
return PC
