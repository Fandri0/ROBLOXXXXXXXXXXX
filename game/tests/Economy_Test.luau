-- Decimal money and the complete server throw contract, also runnable in Luau CLI.
return function(t)
	local M=if game then require(game.ReplicatedStorage.Money) else require("../ReplicatedStorage/Money")
	local B=if game then require(game.ServerStorage.Balance) else require("../ServerStorage/Balance")
	local E=if game then require(game.ServerStorage.Economy) else require("../ServerStorage/Economy")
	local P=if game then require(game.ReplicatedStorage.Protocol) else require("../ReplicatedStorage/Protocol")
	local function same(a,b) assert(M.compare(a,b)==0,M.format(a).." vs "..M.format(b)) end
	local function near(a,b) assert(math.abs(a-b)<1e-12,tostring(a).." vs "..tostring(b)) end

	t.test("normalized 14 digit money survives arithmetic, rounding and serialization",function()
		local n=M.from(1234567890123456)
		assert(n.m==12345678901235 and n.e==15)
		same(M.deserialize(M.serialize(n)),n)
		for power=-300,300 do
			local a=M.from(10^power)
			assert(M.valid(a) and a.m==1e13 and a.e==power)
			local b=M.from(9.9999999999999*10^power)
			assert(M.valid(b) and b.m==99999999999999 and b.e==power)
		end
		assert(not pcall(M.from,0/0) and not pcall(M.from,math.huge))
		assert(not M.valid({m=1,e=4}) and not M.valid({m=1e13,e=.5}))
		assert(not pcall(M.div,n,0) and not pcall(M.sub,M.zero,n))
		same(M.sub(M.from(1e14),M.from(99999999999999)),M.from(1))
		same(M.sub(M.from(1e25),M.from(9.9999999999999e24)),M.from(1e11))
		same(M.add(M.from(5e32),M.from(5e32)),M.from(1e33))
		same(M.floor(M.from(23.9)),M.from(23))
		same(M.round(M.from(23.5)),M.from(24))
		same(M.div(M.mul(n,5),5),n)
		for k,unit in {"","K","M","B","T","Qa","Qi","Sx","Sp","Oc","No","Dc"} do
			local x=10^((k-1)*3)
			assert(P.compact(M.from(x))=="1"..unit)
			assert(P.compact(2.501*x)=="2.5"..unit)
		end
		assert(P.compact(999995)=="1M" and P.compact(29250000000)=="29.25B")
		assert(P.compact(M.zero)=="0" and P.compact(19.999)=="20")
	end)

	t.test("income curves, giant sales, offline ceiling and deposits beyond the old cap",function()
		for i,x in {1,2,5,20,100} do near(B.multiplier(i,5),x) end
		for i,x in {1,1.6,2.5,5,9,20,45,100} do near(B.multiplier(i,8),x) end
		near(B.multiplier(2,9),math.sqrt(2))
		same(E.Rate(1,1),M.from(1000))
		same(E.Rate(223,1),M.from(60e18))
		same(E.Rate(223,5),M.from(3e21))
		same(E.Rate(223,5,true),M.from(6e21))
		same(E.Sale(223,5,true),M.from(30e21))
		same(E.Offline(M.from(1000),-1),M.zero)
		same(E.Offline(M.from(9),1),M.zero)
		same(E.Offline(M.from(1000),3600),M.from(360000))
		local maxRate=M.mul(E.Rate(223,5,true),30)
		same(E.Offline(maxRate,1e6),M.from(518.4e24))
		same(E.Deposit(M.from(1e33),M.from(1e33)),M.from(2e33))
	end)

	t.test("all category boundaries, single RNG draw per property, independent mutation and XL",function()
		local start=0
		for i,r in B.categories do
			local a,low=E.RandomLuck(start,0)
			local b,high=E.RandomLuck(r[1]-1e-12,1)
			assert(a==i and b==i and low==r[2] and high==r[3])
			start=r[1]
		end
		assert(E.RandomLuck(1,1)==6 and not pcall(E.RandomLuck,0/0,0))
		local calls=0
		local function highest() calls+=1 return 1 end
		local first,guaranteed=E.Throw(1,1,1,true,highest)
		assert(calls==2 and guaranteed and first.id==1 and not first.giant and first.pExact==1)
		calls=0
		local row,tutorial,luck,category=E.Throw(20,90,1,true,highest)
		assert(calls==5 and not tutorial and category==6 and luck==29.25e9)
		assert(row.id==223 and row.skin==5 and not row.giant)
		near(row.pExact,.3*.0003*.99)
		local _,_,boosted=E.Throw(20,60,1.25,false,highest)
		assert(boosted==19.5e9*1.25)
		for i,v in {0,.94,.988,.9975,.9997} do
			for _,size in {0,.0099999,.01,1} do
				for _,x in {1,29.25e9} do
					local j=0
					local result=E.Roll(7,x,function() j+=1 return ({0,v,size})[j] end)
					assert(result.skin==i and result.giant==(size<.01))
					assert(result.id==B.zones[7].pool[1])
				end
			end
		end
	end)

	t.test("knots, logarithmic midpoint, cumulative interpolation and clamped tails",function()
		for i,L in {1,20,200,5000} do
			local anchor=({{.7,.23,.06,.0095,.0005},{.35,.35,.23,.065,.005},{.1,.2,.35,.3,.05},{.01,.04,.15,.50,.30}})[i]
			for j,p in E.Probabilities(5,L) do near(p,anchor[j]) end
			for count=5,20 do
				local dist=E.Probabilities(count,L)
				near(dist[1],anchor[1]) near(dist[count],anchor[5])
				local total=0
				for _,p in dist do assert(p>0) total+=p end
				near(total,1)
			end
		end
		near(E.Probabilities(5,math.sqrt(20))[1],.525)
		near(E.Probabilities(8,.01)[2],.23/2)
		near(E.Probabilities(10,20)[4],.35*.25+.23*.125)
		near(E.Probabilities(10,1e12)[10],.3)
	end)

	t.test("server stage luck grows monotonically through touchdown, including one-zone flights",function()
		for zone,z in B.zones do
			for _,mult in {.5,.8,1,3,10,30,100,500} do
				local final=z.luck*90*mult*1.25
				local stages=P.flightStages(B.zones,zone,final,mult)
				assert(#stages==zone and stages[zone][3]==final)
				for i=2,zone do assert(stages[i][3]>stages[i-1][3]) end
			end
			if zone>1 then assert(B.zones[zone-1].luck*1.5>z.luck*.5) end
		end
	end)
end
