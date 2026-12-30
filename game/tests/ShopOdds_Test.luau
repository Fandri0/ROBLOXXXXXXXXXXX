return function(t)
	local Odds=require(game.ServerScriptService.ShopOdds)
	local Shop=require(game.ServerScriptService.ShopBenefits)
	local Profiles=require(game.ServerScriptService.Profiles:Clone())
	local B=require(game.ServerStorage.Balance)
	local E=require(game.ServerStorage.Economy)
	local e=t.expect
	local id=-7400
	local function fresh()
		id-=1
		local p=Profiles.open(id)
		Profiles.restore(p)
		p.shopAllowed=true
		return p
	end
	local function offer(key)
		return {key=key,random=true}
	end

	t.test("distributions sum to one and agree with independent midpoint sampling of the live roll table",function()
		-- Sample the actual RNG mapping, without assuming a particular luck curve.
		for _,case in {{1,1},{2,3.75},{#B.zones,50}} do
			local zone,card=table.unpack(case)
			local z=B.zones[zone]
			local quoted=Odds.distribution(zone,card)
			local sample=table.create(#z.pool,0)
			local previous,n=0,512
			for _,range in B.categories do
				local weight=(range[1]-previous)/n
				for k=1,n do
					local _,mult=E.RandomLuck((range[1]+previous)/2,(k-.5)/n)
					for i,row in E.Odds(zone,z.luck*card*mult) do
						sample[i]+=row.p*weight
					end
				end
				previous=range[1]
			end
			local sum=0
			e.equal(#quoted,#z.pool)
			for i,chance in quoted do
				e.truthy(chance>=0 and chance<=1)
				e.near(chance,sample[i],1e-6)
				sum+=chance
			end
			e.near(sum,1,1e-10)
		end
	end)

	t.test("zone preview includes the equipped GPU, companion and garden perk plus separate skin and XL odds",function()
		local p=fresh()
		p.flags.first=true
		p.xp=B.zones[3].xp
		p.ownedGpuIds,p.equippedGpu={1,4},4
		p.progress.petMask,p.progress.petEquipped=64,7
		local model={id=108,skin=1,giant=false}
		Profiles.award(p,model)
		e.truthy(Profiles.place(p,{uid=model.uid,mode="Auto"}))
		local before=Shop.luck(p)*1.04*1.03
		local view=Odds.describe(p,offer("mega"),2)
		e.equal(view.zone,2)
		e.equal(view.zoneName,B.zones[2].name)
		e.near(view.before,before)
		e.near(view.after,before*5)
		e.equal(#view.rows,#B.zones[2].pool)
		local current,projected=Odds.distribution(2,before),Odds.distribution(2,before*5)
		for i,row in view.rows do
			e.equal(row.name,B.models[B.zones[2].pool[i]].name)
			e.near(row.before,current[i])
			e.near(row.after,projected[i])
		end
		e.equal(view.giant,B.giantChance)
		e.equal(#view.skins,#B.skinWeights)
		for i,skin in view.skins do e.near(skin.chance,B.skinWeights[i]/10000) end
		e.equal(p.shopBoosts.mega,0)
	end)

	t.test("buying another batch extends throws without multiplying luck again or consuming a throw",function()
		local p=fresh()
		p.flags.first=true
		local initial=Odds.describe(p,offer("throw5"),1)
		e.near(initial.after,initial.before*50)
		e.equal(p.shopBoosts.throws,0)
		e.truthy(Shop.grant(p,"throw5"))
		local nextBatch=Odds.describe(p,offer("throw20"),1)
		e.equal(nextBatch.before,initial.after)
		e.equal(nextBatch.after,nextBatch.before)
		for i,row in nextBatch.rows do
			e.near(row.before,initial.rows[i].after)
			e.equal(row.after,row.before)
		end
		e.equal(p.shopBoosts.throws,5)
	end)

	t.test("unknown policy, restricted players and non-random offers get no odds",function()
		local p=fresh()
		p.shopAllowed=nil
		e.equal(Odds.describe(p,offer("luck"),1),nil)
		p.shopAllowed=false
		e.equal(Odds.describe(p,offer("throw1"),1),nil)
		p.shopAllowed=true
		e.equal(Odds.describe(p,nil,1),nil)
		e.equal(Odds.describe(p,{key="small"},1),nil)
		e.equal(Odds.describe(p,{key="vip",random=false},1),nil)
	end)

	t.test("an omitted zone follows training while malformed and unreachable zones are rejected",function()
		local p=fresh()
		local pass=offer("luck")
		for _,zone in {0,-1,1.5,0/0,math.huge,-math.huge,"1",true,{},2,#B.zones+1} do
			e.equal(Odds.describe(p,pass,zone),nil)
		end
		e.equal(Odds.describe(p,pass).zone,1)
		p.xp=B.zones[2].xp
		local view=Odds.describe(p,pass)
		e.equal(view.zone,2)
		e.equal(view.maxZone,2)
		e.equal(Odds.describe(p,pass,1).zone,1)
		e.equal(Odds.describe(p,pass,3),nil)
	end)

	t.test("firstFixed matches the running economy only on an unplayed first-zone throw",function()
		local p=fresh()
		local _,guaranteed=E.RollThrow(1,1,true,function() return .5 end)
		local pass=offer("potion")
		e.equal(Odds.describe(p,pass,1).firstFixed,guaranteed)
		e.falsy(p.flags.first)
		p.xp=B.zones[2].xp
		e.equal(Odds.describe(p,pass,2).firstFixed,false)
		p.flags.first=true
		e.equal(Odds.describe(p,pass,1).firstFixed,false)
	end)
end
