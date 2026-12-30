return function(t)
	local M=require(game.ReplicatedStorage.Money)
	local value=M.toNumber
	local P=require(game.ServerScriptService.Profiles:Clone())
	local e=t.expect
	local protocol=require(game.ReplicatedStorage.Protocol)
	local B=require(game.ServerStorage.Balance)
	local E=require(game.ServerStorage.Economy)
	local function drop(p,id,skin,giant)
		return P.award(p,{id=id,skin=skin or 1,giant=giant or false})
	end
	t.test('throw readiness starts at the yellow pad and ends when stepping back',function()
		for _,x in {-46,0,46} do
			e.falsy(protocol.onLaunchPad(Vector3.new(x,7,5)))
			e.falsy(protocol.onLaunchPad(Vector3.new(x,7,.01)))
			e.truthy(protocol.onLaunchPad(Vector3.new(x,7,0)))
			e.truthy(protocol.onLaunchPad(Vector3.new(x,7,-8)))
			e.falsy(protocol.onLaunchPad(Vector3.new(x,7,-8.01)))
		end
		e.falsy(protocol.onLaunchPad(Vector3.new(47,7,-4)))
		e.falsy(protocol.onLaunchPad(Vector3.new(0,15,-4)))
		for plotId=1,5 do
			e.truthy(protocol.onLaunchPad(protocol.launchCFrame(plotId).Position))
		end
	end)
	-- The first throw stays untargeted, even for a player who trained early.
	t.test('legacy and reduced-motion throws keep their original first launch',function()
		for _,request in {false,true,{still=false},{still=true}} do
			local target,still,err=E.ThrowOptions(request,B.zones[3].xp,false)
			e.equal(target,nil)
			e.equal(still,request==true or type(request)=="table" and request.still==true)
			e.equal(err,nil)
		end
		local _,_,err=E.ThrowOptions({target=1},E.MaxXP,false)
		e.truthy(err)
	end)
	-- A reachable but undiscovered zone is allowed. Malformed requests fail closed.
	t.test('target choices use trained range rather than collected AIs',function()
		local xp=B.zones[3].xp
		e.equal(E.Reach(xp),140)
		for i=1,3 do
			local target,still,err=E.ThrowOptions({target=i,still=true},xp,true)
			e.equal(target,i) e.truthy(still) e.equal(err,nil)
		end
		for _,invalid in {4,0,-1,1.5,math.huge,0/0,"2",false,{},protocol.MaxZone+1} do
			local target,_,err=E.ThrowOptions({target=invalid},xp,true)
			e.equal(target,nil) e.truthy(err)
		end
		for _,invalid in {2,"2",{still="true"}} do
			local _,_,err=E.ThrowOptions(invalid,xp,true)
			e.truthy(err)
		end
	end)
	-- A cap changes the maximum before strength is applied, not the result afterwards.
	t.test('a weak throw aimed at Copper Forge earns a Laser Bus result',function()
		for _,example in {{.4,310,4},{.5,380,5},{1,475,5}} do
			local d,z=E.Distance(E.MaxXP,example[1],5)
			e.equal(d,example[2]) e.equal(z,example[3])
			local row,_,luck=E.Throw(z,1,1,false,function() return .5 end)
			e.equal(B.models[row.id].zone,z)
			e.equal(luck,B.zones[z].luck)
		end
		e.equal(E.Distance(E.MaxXP,1),3835)
		e.equal(E.Distance(B.zones[2].xp,.99,2),59)
	end)
	-- Test both branches of the power curve, including a fractional training range.
	t.test('minimum highlighted power hits the target and a lower power falls short',function()
		for i,z in B.zones do
			if i>1 then
				local _,_,err=E.ThrowOptions({target=i},z.xp-1,true)
				e.truthy(err)
			end
			for _,xp in {z.xp,z.xp+1,z.nextXP-1,E.MaxXP} do
				local threshold=protocol.targetPower(E.Reach(xp),z.start,z.stop-1)
				e.truthy(threshold>=0 and threshold<=1)
				local _,landing=E.Distance(xp,threshold,i)
				e.equal(landing,i)
				if i==1 then e.equal(threshold,0)
				else
					e.truthy(E.Distance(xp,threshold-1e-7,i)<z.start)
					if xp==z.xp then e.equal(threshold,1) end
				end
			end
		end
	end)
	-- Determine the first visit before awarding the roll, by actual landing only.
	t.test('flyovers, other zones and special grants do not shorten a first landing',function()
		local index={["108"]=1,["160"]=1,["219"]=1}
		local _,zone=E.Distance(E.MaxXP,.4,5)
		e.falsy(E.HasLanded(index,zone))
		e.falsy(E.HasLanded(index,1))
		e.truthy(E.HasLanded(index,20))
		index[tostring(B.zones[zone].pool[10])]=32+4
		e.truthy(E.HasLanded(index,zone))
		e.falsy(E.HasLanded(index,5))
	end)
	t.test('two pilots have separate targets, landings, rewards and repeat clocks',function()
		local a,b=P.open(91830),P.open(91831)
		for _,p in {a,b} do
			P.restore(p)
			p.xp=E.MaxXP
			P.throw(p,{id=1,skin=1,giant=false},1,true,true)
		end
		local z=E.ThrowOptions({target=5},a.xp,a.flags.first)
		local d,i=E.Distance(a.xp,.4,z)
		local best,j=E.Distance(b.xp,1,E.ThrowOptions({},b.xp,b.flags.first))
		e.equal(d,310) e.equal(i,4) e.equal(best,3835) e.equal(j,20)
		local id=B.zones[i].pool[1]
		P.throw(a,{id=id,skin=1,giant=false},i,false,false)
		e.equal(protocol.flightDuration(d,E.HasLanded(a.index,i)),3)
		e.truthy(protocol.flightDuration(d,E.HasLanded(b.index,i))>3)
		e.falsy(E.HasLanded(a.index,5))
		e.falsy(b.index[tostring(id)])
		e.equal(a.progress.stars,1) e.equal(b.progress.stars,0)
		P.close(91830) P.close(91831)
	end)
	-- Shorten the chase only. First visits and already short flights retain their times.
	t.test('repeats take at most three seconds and never extend a short flight',function()
		e.near(protocol.flightDuration(3835),2.05+779/113+3056/305)
		for _,d in {30,50,59,107,108,475,779,780,3835} do
			local full=protocol.flightDuration(d)
			e.equal(protocol.flightDuration(d,false),full)
			e.equal(protocol.flightDuration(d,true),math.min(full,3))
		end
	end)
	t.test('weak throws can revisit every open zone at maximum training',function()
		local seen={} local previous=0
		for i=0,100 do
			local d,zone=E.Distance(B.zones[protocol.MaxZone].nextXP,i/100,protocol.MaxZone)
			e.truthy(d>=previous)
			seen[zone]=true previous=d
		end
		e.equal(previous,B.zones[protocol.MaxZone].stop-1)
		for i=1,protocol.MaxZone do e.truthy(seen[i]) end
	end)
	t.test('flight HUD and server agree on both sides of each zone boundary',function()
		local stages=protocol.flightStages(B.zones)
		for i=2,protocol.MaxZone do
			local z=B.zones[i]
			local d,zone=E.Distance(z.xp,1,protocol.MaxZone)
			e.equal(zone,i) e.equal(d,z.start)
			e.equal(protocol.stageAt(stages,protocol.trackLength(d)),i)
			e.equal(protocol.stageAt(stages,protocol.trackLength(d-1)),i-1)
			e.equal(stages[i][3],z.luck)
		end
		e.equal(protocol.trackLength(236),328)
		for i,z in B.zones do
			e.equal(E.Distance(z.nextXP,1,i),z.stop-1)
			if i>1 then e.equal(E.Distance(z.xp-1,1,i),z.start-1) end
		end
		e.equal(protocol.trackLength(348),440)
		e.equal(protocol.trackLength(476),568)
		e.equal(protocol.trackLength(620),712)
		e.equal(protocol.trackLength(780),872)
	end)
	for zone,title in {[4]='Laser Bus',[5]='Copper Forge',[6]='Glass Cache',[7]='Turbine Hall'} do
		t.test('all ten '..title..' rewards roll, appear in Index and earn in the garden',function()
			local p=P.open(-210-zone)
			local u,total=0,0
			e.equal(#B.zones[zone].pool,10)
			for k,item in E.Odds(zone,1) do
				local row=E.Roll(zone,1,function() return u+item.p*.5 end)
				u+=item.p
				e.equal(row.id,B.zones[zone].pool[k])
				e.truthy(P.award(p,row))
				e.truthy(p.index[tostring(row.id)])
				e.truthy(P.place(p,{uid=k,mode='Auto'}))
				total+=value(row.rate)
			end
			e.equal(value(P.snapshot(p).rate),total)
		end)
	end
	t.test('five skins and first giant are independent protected finds',function()
		local p=P.open(-210)
		e.falsy(p.autoSell)
		e.truthy(P.toggleSale(p,p.revision))
		for k,rate in {600000,1200000,3000000,9000000,30000000} do
			e.truthy(drop(p,47,k))
			e.equal(value(p.rows[k].rate),rate)
			e.falsy(P.sell(p,{uid=k,revision=p.revision}))
		end
		e.equal(p.index['47'],31)
		e.truthy(drop(p,47,3,true))
		e.equal(p.index['47'],63)
		e.equal(value(p.rows[6].rate),6000000)
		e.falsy(P.sell(p,{uid=6,revision=p.revision}))
		e.falsy(drop(p,47,3,true))
		e.equal(#p.rows,6)
		e.equal(value(p.coins),30000000)
		e.truthy(drop(p,1,1,true))
		e.equal(p.index['1'],33)
	end)
	t.test('stored duplicate sale keeps stable UIDs and refuses repeats and placed items',function()
		local p=P.open(-211)
		drop(p,1) drop(p,1) drop(p,39) drop(p,39)
		e.truthy(P.place(p,{uid=4,mode='Auto'}))
		e.falsy(P.sell(p,{uid=4,revision=p.revision}))
		e.falsy(P.sell(p,{uid=2,revision=p.revision-1}))
		local sale={uid=2,revision=p.revision,price=99999}
		e.truthy(P.sell(p,sale))
		e.falsy(P.sell(p,sale))
		e.equal(value(p.coins),5000)
		e.equal(value(P.snapshot(p).rate),100000)
		e.falsy(P.place(p,{uid=2,mode='Auto'}))
		e.truthy(P.place(p,{uid=4,mode='Store'}))
		drop(p,30)
		e.equal(p.rows[4].uid,5)
		P.best(p)
		e.equal(value(P.snapshot(p).rate),201000+value(B.models[30].income))
	end)
	t.test('dialogue requires adjacency for a full minute and pays once per interval',function()
		local p=P.open(-212)
		drop(p,1) drop(p,39)
		local function place(uid,x,z) e.truthy(P.place(p,{uid=uid,x=x,z=z,rot=0})) end
		place(1,0,0) place(2,10,10)
		P.settle(p,p.lastTick+60,false)
		e.equal(p.orders,0)
		place(2,12,0)
		P.settle(p,p.lastTick+59,false)
		e.equal(P.snapshot(p).orderLeft,1)
		e.truthy(P.place(p,{uid=2,mode='Store'}))
		place(2,10,0)
		e.equal(P.snapshot(p).orderLeft,60)
		local before=p.coins
		P.settle(p,p.lastTick+60,false)
		P.settle(p,p.lastTick,false)
		e.equal(value(M.sub(p.coins,before)),101000*70)
		P.settle(p,p.lastTick+123,false)
		e.equal(p.orders,3)
		e.equal(P.snapshot(p).orderLeft,57)
	end)
	t.test('every prototype has a distinct motion, stable pivot and mutation particles',function()
		local art=require(game.ReplicatedStorage.Sculpture)
		local base=CFrame.new(7,11,13)*CFrame.Angles(0,math.pi/2,0)
		for zone=1,protocol.MaxZone do
			for _,id in B.zones[zone].pool do
				for skin,name in {'Spark','Coin','Diamond','Crystal','Pixel'} do
					for _,giant in {false,true} do
						local core,step=art({id=id,hue=B.models[id].hue,skin=skin,giant=giant},base)
						e.truthy(core:FindFirstChild(name))
						e.equal(core:FindFirstChild('Echo')~=nil,giant and id==47)
						local before={}
						step(.12)
						for _,part in core:GetChildren() do before[part]={part.CFrame,part.Transparency} end
						step(.87)
						local moved=false
						for part,old in before do
							e.truthy((part.Position-base.Position).Magnitude/core:GetScale()<5)
							if part.Name~=name and (part.CFrame~=old[1] or part.Transparency~=old[2]) then moved=true end
						end
						e.truthy(moved)
						e.near((core:GetPivot().Position-base.Position).Magnitude,0,.001)
						core:Destroy()
					end
				end
				task.wait()
			end
		end
	end)
	t.test('landing omens finish before the collectible replaces the GPU',function()
		local cue=require(game.ReplicatedStorage.LandingCue)
		for _,id in {39,47,100,42,43,44,45,62,68,73,88,101,102,103,104,105,106,107,203,208,213,218,223} do
			local folder=Instance.new('Folder')
			local step=cue(folder,Vector3.zero,id,Color3.new(1,1,1))
			step(.3) step(.7) step(1.05)
			e.truthy(folder:FindFirstChild('Omen'))
			step(1.2)
			e.falsy(folder:FindFirstChild('Omen'))
			folder:Destroy()
		end
	end)
end
