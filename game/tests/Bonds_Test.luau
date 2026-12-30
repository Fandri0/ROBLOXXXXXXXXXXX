-- Isolated profiles. Exercise real identifiers, snapshots and settlement math.
return function(t)
	local Profiles=require(game.ServerScriptService.Profiles:Clone())
	local PC=require(game.ServerScriptService.PCSession)
	local Bonds=require(game.ServerStorage.Bonds)
	local P=require(game.ReplicatedStorage.Protocol)
	local C=require(game.ReplicatedStorage.BondCatalog)
	local Money=require(game.ReplicatedStorage.Money)
	local E=require(game.ServerStorage.Economy)
	local starterSpeed=require(game.ServerStorage.Balance).computers[1].xpPerSecond
	local classic=Money.mul(Money.add(E.Rate(1,1),E.Rate(39,1)),10)
	local stream=Money.mul(Money.add(E.Rate(1,1),E.Rate(11,1)),6)
	local e=t.expect
	local serial=-540
	local function open()
		serial-=1
		local p=Profiles.open(serial)
		Profiles.restore(p)
		p.lastTick=0
		return p
	end
	local function add(p,id,x,z)
		local row={id=id,skin=1,giant=false}
		Profiles.award(p,row)
		if x then e.truthy(Profiles.place(p,{uid=row.uid,x=x,z=z,rot=0})) end
		return row.uid
	end
	local function four(p)
		for i,id in {1,39,160,161,162,163,108,109} do
			local x,z=P.auto(i)
			add(p,id,x,z)
		end
	end
	t.test("12 studs inclusive, both solo abilities at range and none in storage",function()
		local p=open()
		local a,b=add(p,160,0,0),add(p,161,9,9)
		local s=Profiles.snapshot(p)
		e.near(s.perks.comet,.12) e.equal(s.perks.chip,2)
		e.equal(#s.bonds.active,0)
		e.truthy(Profiles.place(p,{uid=b,x=0,z=12,rot=1}))
		e.equal(#p.bonds.links,1)
		e.truthy(Profiles.place(p,{uid=a,mode="Store"}))
		e.near(Bonds.passives(p).comet,0)
		e.equal(#p.bonds.links,0)
		e.equal(Bonds.passives(p).chip,2)
	end)
	t.test("match accepts only current owned neighbours and refuses occupied destinations",function()
		local p=open()
		local a,b,c=add(p,1,31,24),add(p,11),add(p,161,-20,20)
		for _,bad in {999,b,c,-1} do
			e.falsy(Profiles.place(p,{uid=b,mode="Match",partner=bad,revision=p.revision}))
		end
		e.falsy(Profiles.place(p,{uid=b,mode="Match",partner=a,revision=p.revision-1}))
		e.truthy(Profiles.place(p,{uid=b,mode="Match",partner=a,revision=p.revision}))
		e.truthy(p.bonds.active[2])
		e.truthy(P.valid(p.slots[b].x,p.slots[b].z))
		e.equal(#C.candidates(p.slots[a],function() return false end,1),0)
	end)
	t.test("choose a fourth pair, reject forged ids, keep two timers and protect selection in Best",function()
		local p=open() four(p)
		e.equal(#p.bonds.links,3)
		local option=Bonds.snapshot(p).options[1]
		e.equal(option.key,5)
		Profiles.settle(p,31,false)
		local request={revision=p.revision,replace=1,key=5,a=7,b=99}
		e.falsy(Bonds.replace(p,request))
		request.b=8
		e.truthy(Bonds.replace(p,request))
		e.falsy(Bonds.replace(p,request))
		e.equal(#p.bonds.links,3)
		e.equal(p.bonds.near[1].key,1)
		e.falsy(Profiles.wouldSplit(p))
		Profiles.best(p)
		e.equal(#p.bonds.links,3)
		e.near(p.bonds.active[3].elapsed,31)
		e.near(p.bonds.active[4].elapsed,31)
		e.near(p.bonds.active[5].elapsed,0)
		e.falsy(p.bonds.active[1])
		for _=1,10 do add(p,223) end
		e.truthy(Profiles.wouldSplit(p))
		Profiles.best(p)
		e.truthy(#p.bonds.links<3)
	end)
	t.test("auto arrangement keeps pairs, timers, personal effects and manual rotations",function()
		local p=open()
		p.passes.auto,p.passes.double="owned","owned"
		for i=1,p.baseSlots do
			local id=({1,11,114,47})[i] or 223
			local x,z=P.auto(i)
			local uid=add(p,id)
			-- Make the only XP booster cheaper than the weakest safe replacement.
			if i==3 then p.byUid[uid].rate=Money.from(100) end
			e.truthy(Profiles.place(p,{uid=uid,x=x,z=z,rot=i%3+1}))
		end
		local before=table.clone(p.slots)
		Profiles.settle(p,25,false)
		local balance=p.coins
		local replacement=p.byUid[add(p,223)]
		e.truthy(Profiles.autoArrange(p,{replacement}))
		e.falsy(p.slots[4]) e.falsy(p.equippedUids[4])
		e.truthy(p.byUid[4])
		e.deepEqual(p.slots[replacement.uid],before[4])
		for uid,pos in before do
			if uid~=4 then e.deepEqual(p.slots[uid],pos) end
		end
		e.equal(p.bonds.active[2].elapsed,25)
		e.near(Bonds.passives(p).xp,1.06)
		e.deepEqual(p.coins,balance)
		local rev=p.revision
		local equal=p.byUid[add(p,223)]
		e.falsy(Profiles.autoArrange(p,{equal}))
		e.falsy(p.slots[equal.uid])
		e.equal(p.revision,rev+1)
		e.deepEqual(Profiles.snapshot(p).rate,Money.mul(p.savedRate,2))
		Profiles.settle(p,26,false)
		e.deepEqual(p.coins,Money.add(balance,Money.mul(p.savedRate,2)))
	end)
	t.test("a sold duplicate and two research rewards share one placement update",function()
		local p=open()
		for i=1,p.baseSlots do add(p,1,P.auto(i)) end
		p.passes.auto="owned"
		p.autoSell=true
		p.progress.legacyFinds=40
		p.progress.Cipher,p.progress.Crown=2,2
		local sold={id=1,skin=1,giant=false}
		local _,cash,wins=Profiles.throw(p,sold,1,true,false)
		e.truthy(cash) e.falsy(sold.uid)
		e.equal(#wins,2)
		local revision=p.revision
		e.truthy(Profiles.autoArrange(p,{sold,wins[1],wins[2]}))
		e.equal(p.revision,revision+1)
		e.truthy(p.slots[wins[1].uid]) e.truthy(p.slots[wins[2].uid])
		e.equal(Profiles.snapshot(p).used,p.baseSlots)
		e.equal(Profiles.snapshot(p).stored,2)
		e.falsy(Profiles.autoArrange(p,{sold}))
	end)
	t.test("a bonus duplicate may be replaced, but the final source must stay",function()
		local p=open()
		p.passes.auto="owned"
		for i=1,p.baseSlots do add(p,if i<=2 then 160 else 223,P.auto(i)) end
		local better=p.byUid[add(p,223)]
		e.truthy(Profiles.autoArrange(p,{better}))
		e.near(Bonds.passives(p).comet,.12)
		local nextFind=p.byUid[add(p,223)]
		e.falsy(Profiles.autoArrange(p,{nextFind}))
		e.near(Bonds.passives(p).comet,.12)
		local stronger=p.byUid[add(p,160)]
		stronger.rate=Money.mul(stronger.rate,2)
		e.truthy(Profiles.autoArrange(p,{stronger}))
		e.truthy(p.slots[stronger.uid])
		e.near(Bonds.passives(p).comet,.12)
	end)
	t.test("partners do not share a UID, replace only their conflict and reset the new order",function()
		local p=open()
		add(p,1,0,0) add(p,39,10,0)
		Profiles.settle(p,59,false)
		add(p,11,0,10)
		local option=p.bonds.near[1]
		e.equal(option.conflict,1)
		e.equal(p.bonds.active[1].elapsed,59)
		e.falsy(Bonds.replace(p,{revision=p.revision,key=2,a=1,b=3,replace=9}))
		e.truthy(Bonds.replace(p,{revision=p.revision,key=2,a=1,b=3,replace=1}))
		e.equal(#p.bonds.links,1)
		e.equal(p.bonds.active[2].elapsed,0)
		Profiles.settle(p,61,false)
		e.equal(p.orders,0) e.deepEqual(Bonds.snapshot(p).coins,Money.zero)
		Profiles.settle(p,119,false)
		e.deepEqual(p.jobCoins,stream)
	end)
	t.test("a giant rainbow and a diamond partner earn ten seconds per complete minute",function()
		local p=open()
		Profiles.award(p,{id=1,skin=5,giant=true})
		Profiles.award(p,{id=39,skin=3,giant=false})
		for uid=1,2 do e.truthy(Profiles.place(p,{uid=uid,mode="Auto"})) end
		local combined=Money.from(1000*50*2+100000*5)
		e.deepEqual(p.savedRate,combined)
		e.deepEqual(Profiles.snapshot(p).orderBonus,Money.mul(combined,10))
		Profiles.settle(p,119,false)
		e.deepEqual(p.coins,Money.mul(combined,129))
		Profiles.settle(p,120,false)
		e.deepEqual(p.coins,Money.mul(combined,140))
		e.equal(p.orders,2)
		e.truthy(Profiles.place(p,{uid=1,mode="Store"}))
		Profiles.settle(p,180,false)
		e.equal(p.orders,2)
		e.deepEqual(Profiles.snapshot(p).orderBonus,Money.zero)
	end)
	t.test("classic payout and stream can coexist but copies cannot multiply the same recipe",function()
		local p=open()
		for i,id in {1,39,1,11,1,39,1,11} do
			local x,z=P.auto(i)
			add(p,id,x,z)
		end
		e.equal(#p.bonds.links,2)
		local reward=Money.add(classic,stream)
		Profiles.settle(p,179,false)
		e.equal(p.orders,2) e.deepEqual(p.jobCoins,Money.mul(reward,2))
		Profiles.best(p)
		Profiles.settle(p,180,false)
		Profiles.settle(p,180,false)
		e.equal(p.orders,3) e.deepEqual(p.jobCoins,Money.mul(reward,3))
		e.deepEqual(p.coins,Money.add(Money.mul(p.savedRate,180),Money.mul(reward,3)))
	end)
	t.test("eclipse and decoder charge once and reset after exactly one throw",function()
		local p=open()
		for i,id in {160,161,108,109,160,108} do add(p,id,P.auto(i)) end
		e.near(Bonds.passives(p).luck,1.04)
		e.near(Bonds.passives(p).comet,.12)
		Profiles.settle(p,34,false)
		e.near(Bonds.passives(p).window,.022)
		Profiles.settle(p,35,false)
		e.near(Bonds.passives(p).window,.112)
		e.equal(P.power(.8,Bonds.passives(p).window),1)
		Profiles.settle(p,200,false)
		e.near(Bonds.passives(p).luck,1.04*1.25)
		Bonds.consume(p)
		e.near(Bonds.passives(p).luck,1.04)
		e.near(Bonds.passives(p).window,.022)
		e.truthy(P.power(.8,Bonds.passives(p).window)<1)
		Profiles.settle(p,234,false)
		e.near(Bonds.passives(p).window,.022)
	end)
	t.test("training includes measured Gravity overlap, doubled chip time and no hidden offline XP",function()
		local p=open()
		add(p,162,0,0) add(p,163,10,0)
		Profiles.settle(p,46,false,12)
		e.equal(p.xp,0)
		Profiles.settle(p,64,true,6)
		-- 18 real seconds and 6 chip seconds. 12 real and 4 chip seconds in Gravity.
		e.near(p.xp+p.mining,(18+6+3+1)*1.04*starterSpeed,.0001)
		Profiles.settle(p,184,true,120)
		e.near(p.xp+p.mining,(28+252)*1.04*starterSpeed,.0001)
	end)
	t.test("strongest passive wins, longer chips and Royal boost use server times",function()
		local p=open()
		for i,id in {114,115,120,121,161,162,108,163} do add(p,id,P.auto(i)) end
		local b=Bonds.passives(p)
		e.near(b.xp,1.06) e.near(b.luck,1.06)
		e.equal(b.boost,2) e.near(b.comet,.08) e.equal(b.chip,2)
		local character={}
		local s={p=p,player={Character=character},garden={PC={Seat={Occupant={Health=100,Parent=character}}}}}
		PC.seat(s,true,10)
		e.equal(s.chipUntil-s.chipAt,7)
		e.truthy(PC.claim(s,s.chipSerial,19))
		e.equal(s.boostUntil,29) e.equal(PC.bonus(s,14),10)
		PC.seat(s,false,20)
		e.equal(PC.bonus(s,14),0)
	end)
	t.test("two simultaneous profiles keep recipes, catch windows and money isolated",function()
		local p,q=open(),open()
		four(p)
		add(q,1,0,0) add(q,11,10,0)
		Profiles.settle(p,60,true,3)
		Profiles.settle(q,60,false)
		e.equal(p.orders,1) e.equal(q.orders,0)
		e.deepEqual(p.jobCoins,classic) e.deepEqual(q.jobCoins,stream)
		e.deepEqual(q.coins,Money.add(Money.mul(q.savedRate,60),stream))
		e.equal(q.xp,0)
		e.equal(Bonds.passives(q).comet,0)
		e.equal(#Profiles.snapshot(q).bonds.active,1)
		e.equal(#Profiles.snapshot(p).bonds.active,3)
	end)
end
