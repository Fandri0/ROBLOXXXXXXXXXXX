-- Studio-only unit tests. Never touch DataStoreService.
return function(t)
	local Store=require(game.ServerScriptService.ProfileStore)
	local Profiles=require(game.ServerScriptService.Profiles:Clone())
	local Money=require(game.ReplicatedStorage.Money)
	local B=require(game.ServerStorage.Balance)
	local E=require(game.ServerStorage.Economy)
	local Legacy=require(game.ServerStorage.LegacyBalance)
	local e=t.expect
	local function money(value,expected)
		e.truthy(Money.valid(value))
		e.equal(Money.compare(value,if type(expected)=="number" then Money.from(expected) else expected),0)
	end
	local function fresh()
		Profiles.close(331)
		return Profiles.open(331)
	end
	local function backend()
		local db={clock=60000,requests=0,fail=0,delays=0,backups=0}
		function db:UpdateAsync(key,transform)
			local isBackup=key=="backup_v3_player_331"
			assert(isBackup or key=="player_331")
			self.requests+=1
			if self.fail>0 then self.fail-=1 error("simulated outage") end
			if isBackup and self.failBackup then error("backup store offline") end
			local field=if isBackup then "backup" else "record"
			-- Repeat the callback, as if another server invalidated the first read.
			transform(self[field])
			local record,ids=transform(self[field])
			if not record then return nil end
			assert(ids[1]==331)
			if isBackup then
				assert(self.record.version<3 and self.record.lock)
				self.backups+=1
			elseif self.record and self.record.version<3 and record.version==3 then
				assert(self.backup and self.backup.record.version==self.record.version)
				assert(self.record.lock.token==record.lock.token)
				if self.dropUpgrade then self.dropUpgrade=nil self.dropReply=true end
			end
			self[field]=record
			if isBackup and self.afterBackup then self.afterBackup() end
			if self.dropReply then self.dropReply=nil error("lost acknowledgement") end
			return record
		end
		function db.server()
			return Store.newForTests(db,function() return db.clock end,
				function() db.delays+=1 end,function() return not db.throttled end)
		end
		return db
	end
	local function oldRecord()
		return {
			version=2,revision=6,coins10=200,xp=55,pcId=1,ownedGpuIds={1,3,15},equippedGpu=15,
			baseSlots=18,nextUid=8,autoSell=true,flags={first=true},index={["1"]=48,["39"]=1},
			progress={stars=64,tripPet=1,tripRoute=1,tripEnd=62000,tripPay=200,dailyPaid1=10},
			rows={{uid=7,id=1,skin=5,giant=true,protected=false}},pinnedUids={["7"]=true},
			slots={["7"]={x=4,z=-2,rot=1}},savedAt=60000,savedRate10=200,
		}
	end
	local function addModel(p,id)
		Profiles.award(p,{id=id,skin=1,giant=false})
		return p.rows[#p.rows].uid
	end
	t.test("returning pilots keep actual landings and first placement after sales",function()
		local db=backend()
		local server,p=db.server(),fresh()
		e.truthy(server.load(p))
		Profiles.restore(p)
		p.xp=E.MaxXP
		local id=B.zones[20].pool[1]
		Profiles.throw(p,{id=id,skin=1,giant=false},20,true,false)
		e.truthy(Profiles.place(p,{uid=p.rows[1].uid,mode="Auto"}))
		p.flags.hasPlaced=true
		p.autoSell=true
		local known,sold=Profiles.throw(p,{id=id,skin=1,giant=false},20,true,false)
		e.falsy(known) e.truthy(sold)
		e.truthy(server.save(p,true))
		local q=fresh()
		e.truthy(db.server().load(q))
		Profiles.restore(q)
		e.truthy(q.flags.first and q.flags.hasPlaced)
		e.truthy(E.HasLanded(q.index,20))
		e.falsy(E.HasLanded(q.index,19))
		e.equal(#q.rows,1)
		e.equal(require(game.ReplicatedStorage.Protocol).flightDuration(3835,E.HasLanded(q.index,20)),3)
	end)
	t.test("custom three pairs and earned time persist without counting offline minutes",function()
		local db=backend()
		local server,p=db.server(),fresh()
		e.truthy(server.load(p))
		Profiles.restore(p)
		local Links=require(game.ServerStorage.Bonds)
		for _,id in {1,39,160,161,162,163,108,109} do
			e.truthy(Profiles.place(p,{uid=addModel(p,id),mode="Auto"}))
		end
		Profiles.settle(p,p.lastTick+25,false)
		e.truthy(Links.replace(p,{revision=p.revision,key=5,a=7,b=8,replace=1}))
		Profiles.settle(p,p.lastTick+8,false)
		Profiles.best(p)
		-- An inactive recipe need not be adjacent after income sorting.
		e.truthy(Profiles.place(p,{uid=1,partner=2,mode="Match",revision=p.revision}))
		e.truthy(server.save(p,true))
		db.clock+=240
		local q=fresh()
		e.truthy(server.load(q))
		Profiles.restore(q)
		e.equal(#q.bonds.links,3)
		e.equal(q.bonds.active[3].a,3)
		e.near(q.bonds.active[3].elapsed,33,.0001)
		e.near(q.bonds.active[5].elapsed,8,.0001)
		e.falsy(q.bonds.active[1])
		e.equal(q.bonds.near[1].key,1)
		e.equal(q.orders,0)
		e.truthy(server.save(q,true))
	end)
	t.test("Crescent survives a dropped save response and cannot pay twice",function()
		local db=backend()
		local server,p=db.server(),fresh()
		e.truthy(server.load(p))
		Profiles.restore(p)
		local function land(q,first)
			local _,_,wins=Profiles.throw(q,{id=1,skin=1,giant=false},1,true,first)
			return wins
		end
		land(p,true)
		e.equal(p.progress.stars,0)
		p.autoSell=true
		for i=1,9 do e.equal(#land(p,false),0) end
		e.equal(p.progress.stars,9)
		local wins=land(p,false)
		e.equal(#wins,1) e.equal(wins[1].id,160)
		e.truthy(wins[1].protected)
		e.equal(p.index["160"],1)
		e.equal(#p.rows,2)
		db.dropReply=true
		e.truthy(server.save(p,true))
		local q=fresh()
		e.truthy(db.server().load(q))
		Profiles.restore(q)
		e.equal(q.progress.stars,10)
		e.equal(q.species,1)
		e.equal(#land(q,false),0)
		e.truthy(q.claimed["160"]) e.equal(#q.rows,2)
	end)
	t.test("legacy set access and unfinished PERFECT milestones survive repeated saves",function()
		for _,case in {{10,"Cipher",108},{35,"Crown",114},{75,"Reactor",120}} do
			local gate,group,first=table.unpack(case)
			for _,start in {0,7} do
				local db,p=backend(),fresh()
				local server=db.server()
				e.truthy(server.load(p))
				for id=1,gate do p.index[tostring(id)]=1 end
				p.progress[group]=start
				if start>0 then p.index[tostring(first)]=1 end
				for i=1,4 do
					e.truthy(server.save(p,true))
					server,p=db.server(),fresh()
					e.truthy(server.load(p))
					Profiles.restore(p)
					e.equal(Profiles.snapshot(p).research[group],start+i-1)
					local _,_,wins=Profiles.throw(p,{id=1,skin=1,giant=false},1,true,false)
					local earned=0
					for _,row in wins do
						if row.id>=first and row.id<first+6 then
							earned+=1
							e.equal(row.id,if start==0 then first else first+1)
						end
					end
					e.equal(earned,if start==0 and i==3 or start==7 and i==1 then 1 else 0)
				end
			end
		end
	end)
	t.test("shop, inventory and placements round trip without serializing runtime objects",function()
		local db=backend()
		local server,p=db.server(),fresh()
		e.truthy(server.load(p))
		p.pcId,p.ownedGpuIds,p.equippedGpu=9,{1,2,3},2
		p.coins,p.xp,p.baseSlots,p.carry,p.mining=Money.from(842),9000,20,.25,.75
		addModel(p,1)
		local discarded=addModel(p,1)
		local third=addModel(p,39)
		e.truthy(Profiles.sell(p,{uid=discarded,revision=p.revision}))
		e.truthy(Profiles.place(p,{uid=third,x=7,z=2,rot=3}))
		local fourth=addModel(p,39)
		p.pinnedUids[fourth]=true
		p.autoSell=true
		e.truthy(server.save(p,true))
		e.falsy(server.valid(p))
		e.falsy(db.record.plotId)
		e.falsy(db.record.byUid)
		e.falsy(db.record.rows[1].rate)
		e.equal(db.record.slots["3"].x,7)
		local q=fresh()
		q.plotId=56
		e.truthy(db.server().load(q))
		e.equal(q.plotId,56)
		e.equal(q.pcId,9) e.equal(q.xp,9000)
		money(q.coins,5842) e.equal(q.baseSlots,20)
		e.equal(q.mining,.75) e.equal(q.carry,.25)
		e.equal(q.ownedGpuIds[3],3) e.equal(q.equippedGpu,2)
		e.equal(#q.rows,3) e.equal(q.nextUid,5)
		e.equal(q.rows[2],q.byUid[third]) e.falsy(q.byUid[discarded])
		e.equal(q.slots[third].rot,3) e.equal(q.slots[third].z,2)
		e.truthy(q.equippedUids[third]) money(q.savedRate,100000)
		e.equal(q.index["39"],1) e.truthy(q.flags.first)
		e.truthy(q.byUid[third].protected) e.truthy(q.autoSell)
		e.truthy(q.pinnedUids[fourth]) money(q.byUid[fourth].sale,500000)
	end)
	t.test("offline credit is atomic across retries, clock rollback and reconnect",function()
		local db=backend()
		local server,p=db.server(),fresh()
		e.truthy(server.load(p))
		e.truthy(Profiles.place(p,{uid=addModel(p,47),mode="Auto"}))
		db.dropReply=true
		e.truthy(server.save(p,true))
		db.clock+=3600
		db.dropReply=true
		local q=fresh()
		local ok,bonus=server.load(q)
		local hour,cap=600000*360,600000*2880
		e.truthy(ok) money(bonus,hour) money(q.coins,hour)
		money(db.record.coins,hour)
		e.truthy(server.save(q,true))
		for _,elapsed in {0,-60,60,54000} do
			db.clock+=elapsed
			local nextPlayer=fresh()
			local loaded,paid=server.load(nextPlayer)
			e.truthy(loaded)
			money(paid,if elapsed>60 then cap else 0)
			e.truthy(server.save(nextPlayer,true))
		end
		money(db.record.coins,hour+cap)
	end)
	t.test("offline income uses the logout rate once and never restores pass ownership",function()
		local db=backend()
		local server,p=db.server(),fresh()
		e.truthy(server.load(p))
		e.truthy(Profiles.place(p,{uid=addModel(p,1),mode="Auto"}))
		p.progress.autoArrangeOff=1
		p.passes.auto="owned"
		e.truthy(server.save(p,true))
		money(db.record.offlineRate,1000)
		db.clock+=7200
		local q=fresh()
		-- An external purchase between sessions must not affect those two hours.
		q.passes.double="owned"
		local ok,credit=server.load(q)
		e.truthy(ok) money(credit,720000)
		e.equal(q.progress.autoArrangeOff,1)
		e.equal(q.passes.auto,"checking")
		money(Profiles.incomeRate(q),2000)
		db.dropReply=true
		e.truthy(server.save(q,true))
		money(db.record.savedRate,1000) money(db.record.offlineRate,2000)
		e.falsy(db.record.passes)
		db.clock+=7200
		db.dropReply=true
		local r=fresh()
		local loaded,paid=server.load(r)
		e.truthy(loaded) money(paid,1440000) money(r.coins,2160000)
		e.equal(r.passes.double,"checking")
		money(Profiles.incomeRate(r),1000)
		e.truthy(server.save(r,true))
		local again=fresh()
		local rejoined,repeatCredit=server.load(again)
		e.truthy(rejoined) money(repeatCredit,0) money(again.coins,2160000)
	end)
	t.test("double income survives a server crash and keeps the eight-hour offline cap",function()
		for _,hours in {1,8,9} do
			local db=backend()
			local server,p=db.server(),fresh()
			e.truthy(server.load(p))
			p.savedRate=Money.from(100)
			p.passes.double="owned"
			e.truthy(server.save(p,false))
			db.clock+=hours*3600
			local q=fresh()
			local ok,credit=db.server().load(q)
			e.truthy(ok)
			money(credit,if hours==1 then 72000 else 576000)
			money(q.coins,credit)
			e.falsy(server.save(p,true))
		end
	end)
	t.test("receipts and personal timers survive lost acknowledgements without boosting offline pay",function()
		local Shop=require(game.ServerScriptService.ShopBenefits)
		local db=backend()
		local server,p=db.server(),fresh()
		e.truthy(server.load(p))
		e.truthy(Profiles.place(p,{uid=addModel(p,1),mode="Auto"}))
		p.passes.double,p.passes.vip,p.shopAllowed="owned","owned",true
		local permanent=Money.mul(p.savedRate,2.5)
		for i,key in {"small","money","training","potion","mega","throw5","server"} do
			e.truthy(Shop.grant(p,key))
			p.purchases["receipt-"..i]=100+i
		end
		Shop.afterThrow(p)
		Profiles.settle(p,p.lastTick+30.25,false)
		local wallet=p.coins
		db.dropReply=true
		e.truthy(server.save(p,true))
		money(db.record.offlineRate,permanent)
		money(db.record.savedRate,E.Rate(1,1))
		e.falsy(db.record.passes) e.falsy(db.record.shopAllowed)
		table.clear(p.purchases)
		p.shopBoosts.money=0
		db.clock+=3600
		local q=fresh()
		local loaded,credit=server.load(q)
		e.truthy(loaded)
		money(credit,E.Offline(permanent,3600))
		money(q.coins,Money.add(wallet,credit))
		for i=1,7 do e.equal(q.purchases["receipt-"..i],100+i) end
		e.equal(q.shopBoosts.throws,4)
		e.equal(q.shopBoosts.potion,869.75)
		e.equal(q.shopBoosts.mega,869.75)
		e.equal(q.shopBoosts.money,1769.75)
		e.equal(q.shopBoosts.training,1769.75)
		e.equal(q.shopBoosts.serverPending,1800)
		e.falsy(q.shopAllowed)
		q.shopBoosts.serverPending=0
		Profiles.settle(q,q.lastTick+60,false)
		e.equal(q.shopBoosts.potion,869.75)
		e.equal(q.shopBoosts.money,1709.75)
		e.equal(db.record.shopBoosts.money,1769.75)
		q.purchases["receipt-1"]=nil
		e.equal(db.record.purchases["receipt-1"],101)
		q.purchases["receipt-1"]=101
		e.truthy(server.save(q,true))
		e.equal(db.record.shopBoosts.serverPending,0)
	end)
	t.test("forty saved positions and active pairs survive a delayed garden check and another save",function()
		local db=backend()
		local server,p=db.server(),fresh()
		e.truthy(server.load(p))
		p.baseSlots,p.passes.garden=30,"owned"
		for i=1,40 do
			local uid=addModel(p,if i==1 then 1 elseif i==2 then 39 else 3)
			e.truthy(Profiles.place(p,{uid=uid,mode="Auto"}))
		end
		local edge=p.slots[40]
		e.truthy(Profiles.place(p,{uid=40,x=edge.x,z=edge.z,rot=3}))
		Profiles.settle(p,p.lastTick+23,false)
		e.truthy(server.save(p,true))
		e.equal(db.record.baseSlots,30)
		local base,extra=0,0
		for _ in db.record.slots do base+=1 end
		for uid in db.record.shopGarden do
			e.falsy(db.record.slots[uid])
			extra+=1
		end
		e.equal(base,30) e.equal(extra,10)
		db.clock+=600
		local q=fresh()
		local loaded,credit=server.load(q)
		e.truthy(loaded) money(credit,E.Offline(p.savedRate,600))
		Profiles.restore(q)
		e.equal(Profiles.snapshot(q).used,30)
		e.equal(Profiles.snapshot(q).stored,10)
		e.equal(q.bonds.active[1].elapsed,23)
		e.truthy(Money.compare(q.savedRate,p.savedRate)<0)
		q.passes.garden="unavailable"
		Profiles.reconcileGarden(q)
		e.truthy(server.save(q,true))
		money(db.record.offlineRate,q.savedRate)
		local r=fresh()
		e.truthy(server.load(r))
		Profiles.restore(r)
		r.passes.garden="owned"
		e.truthy(Profiles.reconcileGarden(r))
		e.falsy(Profiles.reconcileGarden(r))
		e.equal(r.bonds.active[1].elapsed,23)
		e.deepEqual(r.slots,p.slots)
		e.deepEqual(r.equippedUids,p.equippedUids)
		money(r.savedRate,p.savedRate)
		e.equal(Profiles.snapshot(r).used,40)
		e.truthy(server.save(r,true))
	end)
	t.test("a pre-pass v3 save uses the original rate for the first offline payment",function()
		local db=backend()
		local server,p=db.server(),fresh()
		e.truthy(server.load(p))
		p.savedRate=Money.from(100)
		e.truthy(server.save(p,true))
		db.record.offlineRate=nil
		db.record.purchases,db.record.shopBoosts=nil,nil
		db.clock+=3600
		local q=fresh()
		q.passes.double="owned"
		local ok,credit=server.load(q)
		e.truthy(ok) money(credit,36000) money(q.coins,36000)
		e.deepEqual(q.purchases,{})
		e.equal(q.shopBoosts.money,0)
	end)
	t.test("renew, expire, take over and refuse writes from the old session",function()
		local db=backend()
		local a,b,p,q=db.server(),db.server(),fresh(),fresh()
		e.truthy(a.load(p))
		p.coins=Money.from(880)
		db.clock+=100
		e.truthy(a.save(p))
		p.coins=Money.from(999)
		db.clock+=100
		e.falsy(b.load(q)) e.truthy(a.valid(p))
		money(db.record.coins,880)
		db.clock+=100
		e.truthy(b.load(q)) money(q.coins,880)
		e.falsy(a.save(p,true)) e.falsy(a.valid(p))
		db.clock-=100 -- old server clock can lag behind an actual takeover
		e.falsy(a.save(p)) e.falsy(a.valid(p))
		e.truthy(b.save(q,true))
		money(db.record.coins,880)
	end)
	t.test("load outage cannot write defaults, transient saves retry and budget defers",function()
		local db=backend()
		local server,p=db.server(),fresh()
		e.truthy(server.load(p))
		p.coins=Money.from(100)
		db.fail=2
		e.truthy(server.save(p,true))
		local q=fresh()
		db.throttled=true
		local requests=db.requests
		e.falsy(server.load(q)) e.equal(db.requests,requests)
		db.throttled=false db.fail=10
		e.falsy(server.load(q)) e.equal(db.requests,requests+4)
		e.falsy(server.save(q,true))
		money(db.record.coins,100)
		db.fail=0
		e.truthy(server.load(q)) money(q.coins,100)
		db.fail=10
		e.falsy(server.save(q)) e.truthy(server.valid(q))
		db.fail=0
		e.truthy(server.save(q,true))
	end)
	t.test("v1 legacy flags, minimum slots and offline from reconstructed rates",function()
		local db,record=backend(),oldRecord()
		db.record=record
		record.version=1 record.nextUid=nil record.baseSlots=3 record.savedRate10=nil
		record.rows[1].locked=true record.rows[1].protected=nil
		db.clock+=60
		local server,p=db.server(),fresh()
		local ok,bonus=server.load(p)
		e.truthy(ok) e.equal(p.version,3) e.equal(p.baseSlots,12)
		e.truthy(p.rows[1].protected) e.equal(p.nextUid,8)
		-- Before v3 rainbow Pulse earned $20/s regardless of size.
		money(bonus,20*6*625)
		money(p.coins,(20+20*6)*625)
		e.truthy(server.save(p,true))
	end)
	t.test("v2 settles once before conversion even if both write acknowledgements disappear",function()
		local db=backend()
		db.record=oldRecord()
		db.clock+=40000
		db.dropReply,db.dropUpgrade=true,true
		local server,p=db.server(),fresh()
		local ok,bonus=server.load(p)
		e.truthy(ok) e.equal(p.version,3) e.equal(db.backups,1)
		e.equal(db.backup.record.version,2) e.falsy(db.backup.record.lock)
		e.equal(db.backup.record.coins10,200) e.equal(db.backup.record.savedAt,60000)
		e.equal(db.backup.record.progress.tripPay,200)
		e.falsy(db.record.coins10) e.falsy(db.record.savedRate10)
		local due=20*2880*625
		money(bonus,due) money(p.coins,20*625+due)
		money(p.savedRate,100000) money(p.byUid[7].sale,500000)
		e.equal(p.slots[7].rot,1) e.equal(p.baseSlots,18)
		e.truthy(p.rows[1].giant) e.equal(p.rows[1].skin,5)
		e.truthy(p.pinnedUids[7]) e.equal(p.index["39"],1) e.equal(p.index["1"],48)
		e.equal(p.ownedGpuIds[2],3) e.equal(p.equippedGpu,15)
		e.equal(p.progress.stars,64) money(p.progress.tripPay,12500) money(p.progress.dailyPaid1,6250)
		e.truthy(server.save(p,true))
		for _,seconds in {0,0,10} do
			db.clock+=seconds
			local q=fresh()
			local loaded,paid=server.load(q)
			e.truthy(loaded) money(paid,10000*seconds)
			e.equal(q.xp,p.xp) money(q.coins,20*625+due+10000*seconds)
			money(q.progress.tripPay,12500) e.equal(db.backups,1)
			e.truthy(server.save(q,true))
		end
	end)
	t.test("all old zone boundaries, fractional progress and current PC purchasing power",function()
		for i,zone in B.zones do
			local start,stop=Legacy.xp[i],Legacy.xp[i+1]
			for _,xp in {start,(start+stop)/2,stop-1} do
				local db,p=backend(),fresh()
				local old=oldRecord()
				db.record=old
				old.xp,old.pcId=xp,i
				old.coins10=Legacy.pcPrices[i+1]*5
				e.truthy(db.server().load(p))
				e.equal(p.pcId,i) money(p.coins,Money.mul(B.computers[i+1].price,.5))
				e.truthy(p.xp>=zone.xp and p.xp<zone.nextXP)
				local share=(p.xp-zone.xp+p.mining)/(zone.nextXP-zone.xp)
				e.near(share,(xp-start)/(stop-start),1e-10)
			end
		end
		for _,pc in {21,22} do
			local db,p=backend(),fresh()
			db.record=oldRecord()
			db.record.xp,db.record.pcId=Legacy.xp[#Legacy.xp],pc
			db.record.coins10=Legacy.pcPrices[22]*10
			e.truthy(db.server().load(p))
			e.equal(p.xp,E.MaxXP) money(p.coins,B.computers[22].price)
		end
	end)
	t.test("migration respects the old cap and preserves fractional coins before scaling",function()
		local db,p=backend(),fresh()
		db.record=oldRecord()
		db.record.coins10=1
		e.truthy(db.server().load(p))
		money(p.coins,62) e.near(p.carry,.5,1e-8)
		db,p=backend(),fresh()
		db.record=oldRecord()
		db.record.coins10=Legacy.maxCoins10
		db.clock+=3600
		local ok,bonus=db.server().load(p)
		e.truthy(ok) money(bonus,0) money(p.coins,Legacy.maxCoins10/10*625)
	end)
	t.test("old leases, backup failure and takeover cannot overwrite another migration",function()
		local db,p=backend(),fresh()
		db.record=oldRecord()
		db.record.lock={token="v2 server",expires=db.clock+2}
		local server=db.server()
		e.falsy(server.load(p)) e.equal(db.backups,0)
		db.clock+=3
		db.failBackup=true
		e.falsy(server.load(p)) e.falsy(server.valid(p))
		e.equal(db.record.version,2) e.equal(db.record.coins10,200) e.falsy(db.record.lock)
		db.failBackup=false
		local successor,q=db.server(),fresh()
		db.afterBackup=function()
			db.afterBackup=nil
			db.clock+=181
			e.truthy(successor.load(q))
		end
		e.falsy(server.load(p)) e.falsy(server.save(p,true))
		e.truthy(successor.valid(q)) e.equal(db.record.version,3)
		money(q.coins,(20+2*184)*625)
		e.truthy(successor.save(q,true))
	end)
	t.test("large balances survive rejoining and invalid snapshots never downgrade stored data",function()
		local db,p=backend(),fresh()
		local server=db.server()
		e.truthy(server.load(p))
		p.coins=Money.from(7.6543210987654e36)
		e.truthy(server.save(p,true))
		local q=fresh()
		e.truthy(server.load(q)) money(q.coins,p.coins)
		e.truthy(server.save(q,true))
		local record=db.record
		record.version=99
		e.falsy(server.load(fresh())) e.equal(db.record,record)
		record.version=3 record.coins={m=1,e=4}
		e.falsy(server.load(fresh())) e.equal(db.record,record)
		db.record=oldRecord()
		db.record.rows[2]=table.clone(db.record.rows[1])
		e.falsy(server.load(fresh())) e.falsy(db.record.lock) e.falsy(db.backup)
	end)
	t.test("disconnect waits for a pending autosave and writes the latest purchases",function()
		local db=backend()
		local server=Store.newForTests(db,function() return db.clock end,coroutine.yield)
		local p=fresh()
		e.truthy(server.load(p))
		db.fail=1
		local autosave=coroutine.create(function() e.truthy(server.save(p)) end)
		e.truthy(coroutine.resume(autosave))
		e.equal(coroutine.status(autosave),"suspended")
		table.insert(p.ownedGpuIds,2)
		p.equippedGpu=2
		p.revision+=1
		local release=coroutine.create(function() e.truthy(server.save(p,true)) end)
		e.truthy(coroutine.resume(release))
		e.equal(coroutine.status(release),"suspended")
		e.falsy(server.valid(p))
		e.truthy(coroutine.resume(autosave))
		e.equal(#db.record.ownedGpuIds,1)
		e.truthy(coroutine.resume(release))
		e.falsy(db.record.lock)
		local q=fresh()
		e.truthy(server.load(q))
		e.equal(q.equippedGpu,2) e.equal(#q.ownedGpuIds,2)
	end)
end
