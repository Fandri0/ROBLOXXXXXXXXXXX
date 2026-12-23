return function(t)
	local P=require(game.ServerScriptService.Profiles:Clone())
	local e=t.expect
	local protocol=require(game.ReplicatedStorage.Protocol)
	local B=require(game.ServerStorage.Balance)
	local E=require(game.ServerStorage.Economy)
	local function drop(p,id,skin,giant)
		return P.award(p,{id=id,skin=skin or 1,giant=giant or false})
	end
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
		e.equal(E.Distance(899,1,4),235)
		e.equal(E.Distance(8000,1,4),347)
		e.equal(protocol.trackLength(348),440)
		e.equal(E.Distance(7999,1,5),347)
		e.equal(E.Distance(75000,1,5),475)
		e.equal(protocol.trackLength(476),568)
		e.equal(E.Distance(74999,1,6),475)
		e.equal(E.Distance(600000,1,6),619)
		e.equal(protocol.trackLength(620),712)
		e.equal(protocol.trackLength(780),872)
		e.equal(E.Distance(599999,1,7),619)
		e.equal(E.Distance(600000,1,7),620)
		e.equal(E.Distance(4999999,1,7),779)
		e.equal(E.Distance(5000000,1,7),779)
	end)
	for zone,title in {[4]='Laser Bus',[5]='Copper Forge',[6]='Glass Cache',[7]='Turbine Hall'} do
		t.test('all eight '..title..' rewards roll, appear in Index and earn in the garden',function()
			local p=P.open(-210-zone)
			local u,total=0,0
			e.equal(#B.zones[zone].pool,8)
			for k,item in E.Odds(zone,1) do
				local row=E.Roll(zone,1,function() return u+item.p*.5 end)
				u+=item.p
				e.equal(row.id,B.zones[zone].pool[k])
				e.truthy(P.award(p,row))
				e.truthy(p.index[tostring(row.id)])
				e.truthy(P.place(p,{uid=k,mode='Auto'}))
				total+=row.rate10
			end
			e.equal(P.snapshot(p).rate10,total)
		end)
	end
	t.test('five skins and first giant are independent protected finds',function()
		local p=P.open(-210)
		e.falsy(p.autoSell)
		e.truthy(P.toggleSale(p,p.revision))
		for k,rate in {1200,1800,3600,6000,12000} do
			e.truthy(drop(p,47,k))
			e.equal(p.rows[k].rate10,rate)
			e.falsy(P.sell(p,{uid=k,revision=p.revision}))
		end
		e.equal(p.index['47'],31)
		e.truthy(drop(p,47,3,true))
		e.equal(p.index['47'],63)
		e.equal(p.rows[6].rate10,3600)
		e.falsy(P.sell(p,{uid=6,revision=p.revision}))
		e.falsy(drop(p,47,3,true))
		e.equal(#p.rows,6)
		e.equal(p.coins10,18000)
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
		e.equal(p.coins10,100)
		e.equal(P.snapshot(p).rate10,800)
		e.falsy(P.place(p,{uid=2,mode='Auto'}))
		e.truthy(P.place(p,{uid=4,mode='Store'}))
		drop(p,30)
		e.equal(p.rows[4].uid,5)
		P.best(p)
		e.equal(P.snapshot(p).rate10,2020)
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
		local before=p.coins10
		P.settle(p,p.lastTick+60,false)
		P.settle(p,p.lastTick,false)
		e.equal(p.coins10-before,820*60+100)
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
		for _,id in {39,47,100,42,43,44,45} do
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
