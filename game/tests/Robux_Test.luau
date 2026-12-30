local Robux=require(game.ServerScriptService.RobuxService)
local granted=Enum.ProductPurchaseDecision.PurchaseGranted
local pending=Enum.ProductPurchaseDecision.NotProcessedYet

local function checkout()
	local records,notifications={},{}
	local s={player={UserId=12}}
	local db={}
	function db:UpdateAsync(key,transform)
		if self.fail then error("store unavailable") end
		-- An optimistic transform may be rerun after another server wins.
		if self.contention then transform(nil) end
		local value=transform(records[key])
		if value then records[key]=value end
		if self.lost then error("committed, response lost") end
		return value
	end
	local function process(id,user,product)
		local receipt={PurchaseId=id,PlayerId=user or 12,ProductId=product or 100,CurrencySpent=47}
		return Robux.receipt(receipt,{[100]={enabled=false},[101]={enabled=true}},db,
			function() return s end,function(session,item)
				assert(session==s and records[id].player==s.player.UserId)
				table.insert(notifications,item)
			end)
	end
	return db,records,notifications,process
end

return function(t)
	local e=t.expect
	t.test("paid throws and their receipt are committed once, including after a lost response",function()
		local p={userId=12,purchases={},shopAllowed=true,shopBoosts={throws=0}}
		local s={p=p,uncommitted={}}
		local offer={id=71,key="throw5",random=true}
		local receipt={PurchaseId="a",ProductId=71,PlayerId=12}
		local calls=0
		local function save(profile,release)
			assert(profile==p and not release and p.purchases.a==71)
			calls+=1
			return calls>1
		end
		e.equal(Robux.fulfill(s,receipt,offer,save),pending)
		e.equal(p.shopBoosts.throws,5)
		local result,_,fresh=Robux.fulfill(s,receipt,offer,save)
		e.equal(result,granted)
		e.truthy(fresh)
		e.equal(Robux.fulfill({p=p,uncommitted={}},receipt,offer,save),granted)
		e.equal(calls,2)
		e.equal(p.shopBoosts.throws,5)
		receipt.PurchaseId="b"
		e.equal(Robux.fulfill(s,receipt,offer,save),granted)
		e.equal(p.shopBoosts.throws,10)
	end)
	t.test("restricted, mismatched and conflicting purchases cannot authorize a reward",function()
		local p={userId=12,purchases={old=17},shopBoosts={potion=0}}
		local s={p=p,uncommitted={}}
		local offer={id=99,key="potion",random=true}
		local receipt={PurchaseId="new",ProductId=99,PlayerId=12}
		local function save() error("unexpected write") end
		e.equal(Robux.fulfill(s,receipt,offer,save),pending)
		p.shopAllowed=true
		receipt.PlayerId=5
		e.equal(Robux.fulfill(s,receipt,offer,save),pending)
		receipt.PlayerId=12
		receipt.PurchaseId="old"
		e.equal(Robux.fulfill(s,receipt,offer,save),pending)
		e.equal(p.shopBoosts.potion,0)
		e.equal(p.purchases.old,17)
		e.equal(p.purchases.new,nil)
	end)
	t.test("tips are keyed by transaction, not price, product or player",function()
		local db,records,notices,pay=checkout()
		e.equal(pay("A"),granted)
		db.contention=true
		e.equal(pay("A"),granted)
		e.equal(pay("B"),granted)
		e.equal(#notices,2)
		e.equal(notices[1].purchaseId,"A")
		e.equal(notices[2].purchaseId,"B")
		e.equal(records.A.spent,47)
		e.equal(pay("A",12,101),pending)
		e.equal(records.A.product,100)
	end)
	t.test("bad or uncommitted tips cannot trigger thanks",function()
		local db,records,notices,pay=checkout()
		e.equal(pay("other",35),pending)
		e.equal(pay("wrong",12,999),pending)
		e.equal(pay(""),pending)
		db.fail=true
		e.equal(pay("retry"),pending)
		e.equal(next(records),nil)
		e.equal(#notices,0)
		db.fail=false
		e.equal(pay("retry"),granted)
		e.equal(#notices,1)
	end)
	t.test("unknown commit result is safe to redeliver",function()
		local db,records,notices,pay=checkout()
		db.lost=true
		e.equal(pay("lost"),pending)
		e.equal(records.lost.player,12)
		db.lost=false
		e.equal(pay("lost"),granted)
		e.equal(#notices,0)
	end)
	t.test("ownership retries temporary errors and delayed proof",function()
		local s={p={passes={}},passChecks={},player={UserId=5}}
		local calls=0
		Robux.verify(s,{key="vip",id=4,enabled=true},true,function(player,id)
			assert(player==s.player and id==4)
			calls+=1
			if calls==1 then error("offline") end
			return {Owned=calls==3,Active=true}
		end,function() return calls<4 end,function(session,key,state)
			session.p.passes[key]=state
		end,function() assert(s.p.passes.vip=="checking") end)
		e.equal(calls,3)
		e.equal(s.p.passes.vip,"owned")
	end)
	t.test("stale lookups cannot overwrite ownership or leak across sessions",function()
		local s={p={passes={}},passChecks={}}
		local offer={id=5,key="double",enabled=false}
		local function active() return true end
		local function apply(session,key,state) session.p.passes[key]=state end
		local function unexpected() error("retry not expected") end
		Robux.verify(s,offer,false,function()
			Robux.verify(s,offer,true,function() return {Owned=true} end,active,apply,unexpected)
			return {Owned=false}
		end,active,apply,unexpected)
		e.equal(s.p.passes.double,"owned")
		s.p.passes.double=nil
		Robux.verify(s,offer,false,function() return {Owned=true} end,function() return false end,apply,unexpected)
		e.equal(s.p.passes.double,nil)
	end)
	t.test("trial and availability do not grant paid privileges",function()
		local s={p={passes={}},passChecks={}}
		local offer={id=1,key="vip",enabled=true}
		for _,expected in {"available","unavailable"} do
			Robux.verify(s,offer,false,function() return {Active=true,Owned=false} end,
				function() return true end,function(session,key,state) session.p.passes[key]=state end,
				function() error("unexpected retry") end)
			e.equal(s.p.passes.vip,expected)
			offer.enabled=false
		end
	end)
	t.test("auto arrangement request is a preference, never an entitlement",function()
		local p={passes={auto="available"},progress={}}
		e.falsy(Robux.toggle(p,true))
		p.passes.auto="owned"
		e.falsy(Robux.toggle(p,1))
		e.truthy(Robux.toggle(p,false))
		e.equal(p.progress.autoArrangeOff,1)
		e.truthy(Robux.toggle(p,true))
		e.equal(p.progress.autoArrangeOff,nil)
	end)
end
