local perks = {Ready=true, Income=2, XP=2, ExtraSlots=6, Auto=true}
local function cap(_,base) return providedLogic.capacity(base,perks.ExtraSlots) end
local policies = {
    Get=function(_) return perks end,
    Capacity=cap,
    Best=function(p,n,r,keep) return providedLogic.best(cap(p,n),r,keep) end
}
local api = makeBridge(policies,E,B)
local profile = {
    rows={{uid="plain",id=1,skin=1,rate10=10000000},{uid="diamond",id=47,skin=3}},
    equippedUids={"plain"},pinnedUids={},baseSlots=3,coins10=0,xp=0,pcId=2
}
assert(api.Accrue(0,profile,20,true)==40 and profile.coins10==800 and profile.xp==80)
assert(api.Arrange(0,profile,false)[1]=="diamond" and api.BaseRate10(0,profile)==3620)
assert(api.Accrue(0,profile,1,false)==7240 and profile.coins10==8040 and profile.xp==80)
profile.pendingOffline={rate10=1200,seconds=3600}
perks.Ready=false
assert(not api.SettleOffline(0,profile) and profile.pendingOffline)
perks.Ready=true
assert(api.SettleOffline(0,profile) and api.SettleOffline(0,profile) and profile.coins10==872040)
perks.Auto=false
assert(api.Arrange(0,profile,false)==nil and api.Arrange(0,profile,true))
profile.equippedUids={"plain","plain"}
assert(not pcall(api.BaseRate10,0,profile))
print("PASS economy integration: ticks, XP, occupancy, offline, auto, duplicate uid")
