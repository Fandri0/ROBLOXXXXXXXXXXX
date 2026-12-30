return function(t)
	local Gate=require(game.ServerScriptService.RequestGate)
	local e=t.expect
	t.test("returning home and placing work even on the throw or catch frame",function()
		for _,action in {"Home","EndFlight"} do
			for _,chain in {{"Throw"},{"Throw","OpenComet"},{"Throw","OpenComet","CatchComet"},{"Throw","OpenComet","PassComet"}} do
				local s={lastId=0}
				for i,k in chain do e.truthy(Gate.accept(s,i,k,7)) end
				e.truthy(Gate.accept(s,#chain+1,action,7))
				e.falsy(Gate.accept(s,#chain+2,action,7))
				e.truthy(Gate.accept(s,#chain+3,action,7.12))
			end
		end
	end)
	t.test("request id, per-lane cooldown and per-player isolation survive fast input",function()
		local a,b={lastId=0},{lastId=0}
		for _,id in {-1,1.1,math.huge,0/0,false,2147483648,"14",{}} do
			e.falsy(Gate.accept(a,id,"Home",0))
		end
		e.falsy(Gate.accept(a,1,{},0))
		e.truthy(Gate.accept(a,1,"Launch",0))
		e.falsy(Gate.accept(a,1,"Home",0))
		e.truthy(Gate.accept(a,2,"Throw",0))
		e.falsy(Gate.accept(a,3,"BuyPet",0))
		e.truthy(Gate.accept(b,1,"BuyPet",0))
		e.falsy(Gate.accept(a,3,"BuyPet",.5))
		a.busy=true
		e.falsy(Gate.accept(a,4,"PC",.5))
	end)
end
