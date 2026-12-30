return function(t)
	local Profiles=require(game.ServerScriptService.Profiles:Clone())
	local Shop=require(game.ServerScriptService.ShopBenefits)
	local Balance=require(game.ServerStorage.Balance)
	local E=require(game.ServerStorage.Economy)
	local P=require(game.ReplicatedStorage.Protocol)
	local M=require(game.ReplicatedStorage.Money)
	local e=t.expect
	local id=-6100
	local function fresh()
		id-=1
		local p=Profiles.open(id)
		Profiles.restore(p)
		p.lastTick=0
		return p
	end
	local function award(p,model)
		local row={id=model,skin=1,giant=false}
		Profiles.award(p,row)
		return row
	end
	local function verifyLayout(p,capacity)
		local snapshot=Profiles.snapshot(p)
		e.equal(snapshot.used,capacity)
		e.equal(snapshot.slots,capacity)
		for uid,at in p.slots do
			e.truthy(P.valid(at.x,at.z))
			e.truthy(p.byUid[uid] and p.equippedUids[uid])
			for other,pos in p.slots do
				if uid~=other then e.truthy((pos.x-at.x)^2+(pos.z-at.z)^2>=52) end
			end
		end
	end

	t.test("restricted luck pauses consumables, preserves normal GPUs and skips guaranteed throws",function()
		local p=fresh()
		p.ownedGpuIds={1,4}
		p.equippedGpu=4
		local ordinary=E.Luck(4,p.ownedGpuIds)
		p.passes.rainbow,p.passes.luck="owned","owned"
		for _,key in {"potion","potion","mega","throw1","throw5","throw20"} do
			e.truthy(Shop.grant(p,key))
		end
		e.falsy(Shop.ticking(p))
		e.equal(Shop.luck(p,"server"),ordinary)
		Shop.afterThrow(p)
		Profiles.settle(p,2000,false)
		e.equal(p.shopBoosts.throws,26)
		e.equal(p.shopBoosts.potion,1800)
		e.equal(p.shopBoosts.mega,900)
		p.shopAllowed=true
		e.truthy(Shop.ticking(p))
		local server=if Shop.snapshot(p).boosts.server>0 then 2 else 1
		local luck=15*2*2*5*50*server
		e.equal(Profiles.snapshot(p).luck,luck)
		for _,key in {"rainbow","luck","potion","mega","throw1","throw5","throw20"} do
			e.equal(Shop.luck(p,key),luck)
		end
		Shop.afterThrow(p,true)
		e.equal(p.shopBoosts.throws,26)
		Shop.afterThrow(p)
		e.equal(p.shopBoosts.throws,25)
		Profiles.settle(p,2900,false)
		e.equal(Shop.luck(p),luck/5)
		Profiles.settle(p,3800,false)
		for _=1,27 do Shop.afterThrow(p) end
		e.equal(p.shopBoosts.throws,0)
		e.equal(Shop.luck(p),15*2*server)
		e.equal(Shop.luck(p,"throw5"),15*2*server*50)
		e.equal(p.shopBoosts.throws,0)
		p.shopAllowed=false
		e.equal(Shop.luck(p),ordinary)
	end)

	t.test("Rainbow preview tracks the strongest owned GPU without equipping or unlocking it",function()
		local p=fresh()
		p.shopAllowed=true
		local server=if Shop.snapshot(p).boosts.server>0 then 2 else 1
		e.equal(Shop.luck(p,"rainbow"),15*server)
		p.ownedGpuIds={1,14}
		e.equal(Shop.luck(p,"rainbow"),E.Luck(14,p.ownedGpuIds)*1.5*server)
		table.insert(p.ownedGpuIds,15)
		p.passes.rainbow="owned"
		e.equal(Shop.luck(p),E.Luck(15,p.ownedGpuIds)*1.5*server)
		e.equal(p.equippedGpu,1)
		e.equal(#p.ownedGpuIds,3)
	end)

	t.test("garden and training boosts extend, cross different expiry times and leave base rewards alone",function()
		local p=fresh()
		p.savedRate=M.from(100)
		p.passes.vip,p.passes.double,p.passes.xp="owned","owned","owned"
		for _,key in {"money","training","money","training"} do e.truthy(Shop.grant(p,key)) end
		e.equal(p.shopBoosts.money,3600)
		e.equal(p.shopBoosts.training,3600)
		Profiles.settle(p,3596.5,false)
		e.equal(p.xp,0)
		e.equal(p.shopBoosts.training,3.5)
		p.shopBoosts.money=2.5
		local before=p.coins
		local snap=Profiles.snapshot(p)
		e.equal(snap.shop.boosts.training,4)
		e.equal(snap.shop.boosts.money,3)
		e.equal(M.toNumber(snap.rate),500)
		local speed=Balance.computers[1].xpPerSecond
		e.near(snap.speed,4*speed)
		Profiles.settle(p,3604.5,true,5)
		Profiles.settle(p,3604.5,true,5)
		e.near(p.xp+p.mining,(8+5+3.5+3.5)*2*speed)
		e.equal(M.toNumber(M.sub(p.coins,before)),(8+2.5)*250)
		e.equal(M.toNumber(Profiles.incomeRate(p)),250)
		e.equal(M.toNumber(p.savedRate),100)
		e.near(Profiles.snapshot(p).speed,2*speed)
		e.falsy(Shop.ticking(p))
	end)

	t.test("training, chips and Gravity multiply only where their time windows intersect",function()
		local p=fresh()
		for _,model in {162,163} do
			e.truthy(Profiles.place(p,{uid=award(p,model).uid,mode="Auto"}))
		end
		Profiles.settle(p,46,false)
		p.passes.xp="owned"
		p.shopBoosts.training=7
		Profiles.settle(p,64,true,6)
		local seconds=18+7+6+6+.25*(12+5+4+4)
		e.near(p.xp+p.mining,seconds*1.04*2*Balance.computers[1].xpPerSecond)
		e.equal(p.shopBoosts.training,0)
	end)

	t.test("cash products match the permanent garden rate, including huge wallets and delayed receipts",function()
		local p=fresh()
		e.falsy(Profiles.snapshot(p).shop.cashReady)
		e.truthy(Shop.grant(p,"small"))
		e.deepEqual(p.coins,M.mul(E.Rate(1,1),1800))
		e.falsy(Shop.grant(p,"unknown"))
		p.savedRate=M.from(1e80)
		p.passes.vip,p.passes.double="owned","owned"
		e.truthy(Shop.grant(p,"money"))
		local snap=Profiles.snapshot(p).shop
		e.truthy(snap.cashReady)
		for key,seconds in {small=1800,medium=10800,large=43200,huge=172800} do
			p.coins=M.zero
			e.deepEqual(snap.cash[key],M.mul(p.savedRate,seconds*2.5))
			e.truthy(Shop.grant(p,key))
			e.deepEqual(p.coins,snap.cash[key])
		end
	end)

	t.test("garden pass stacks with all ordinary upgrades and both layouts fit forty models",function()
		local p=fresh()
		p.passes.garden,p.passes.auto="owned","owned"
		for i=1,40 do award(p,if i==1 then 1 elseif i==2 then 39 else 3) end
		for base=P.StartSlots,P.MaxSlots do
			Profiles.best(p)
			verifyLayout(p,base+10)
			e.equal(p.baseSlots,base)
			local price=Profiles.snapshot(p).price
			e.deepEqual(price,Profiles.price(base))
			if base<P.MaxSlots then
				p.coins=price
				e.truthy(Profiles.expand(p,p.revision))
			else
				e.falsy(Profiles.expand(p,p.revision))
			end
		end
		local q=fresh()
		q.passes.garden,q.passes.auto="owned","owned"
		q.baseSlots=P.MaxSlots
		for i=1,40 do
			local row=award(q,if i==1 then 1 elseif i==2 then 39 else 3)
			e.truthy(Profiles.autoArrange(q,{row}))
		end
		verifyLayout(q,40)
		Profiles.settle(q,23,false)
		Profiles.best(q)
		verifyLayout(q,40)
		e.equal(q.bonds.active[1].elapsed,23)
		local extra=award(q,1)
		e.falsy(Profiles.place(q,{uid=extra.uid,mode="Auto"}))
		e.falsy(Profiles.autoArrange(q,{extra}))
		e.equal(Profiles.snapshot(q).stored,1)
	end)

	t.test("server luck waits for the saved grant, stacks time and excludes restricted players",function()
		local isolated=require(game.ServerScriptService.ShopBenefits:Clone())
		local p,q,r=fresh(),fresh(),fresh()
		p.shopAllowed,q.shopAllowed=true,true
		local before=isolated.snapshot(p).boosts.server
		e.truthy(isolated.grant(p,"server"))
		e.truthy(isolated.grant(p,"server"))
		e.equal(p.shopBoosts.serverPending,3600)
		e.equal(isolated.snapshot(q).boosts.server,before)
		e.falsy(isolated.snapshot(p).boosts.serverPending)
		isolated.activateServer(p.shopBoosts.serverPending)
		p.shopBoosts.serverPending=0
		e.equal(isolated.snapshot(q).boosts.server,before+3600)
		e.equal(isolated.luck(q),2)
		e.equal(isolated.luck(q,"server"),2)
		e.equal(isolated.luck(r),1)
		e.equal(isolated.snapshot(r).boosts.server,0)
	end)
end
