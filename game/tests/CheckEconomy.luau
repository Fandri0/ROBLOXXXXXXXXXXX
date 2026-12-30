-- Run in Studio on the test server, or use luau game/tests/CheckEconomy.luau.
local B=if game then require(game.ServerStorage.Balance) else require("../ServerStorage/Balance")
local E=if game then require(game.ServerStorage.Economy) else require("../ServerStorage/Economy")
local M=if game then require(game.ReplicatedStorage.Money) else require("../ReplicatedStorage/Money")
local tests=if game then require(game.ServerStorage.UnitTest.Cases.Economy_Test) else require("./Economy_Test")
tests({test=function(_,fn) fn() end})
assert(#B.models==291 and #B.computers==22 and #B.gpus==15 and #B.zones==20)
local seen,unique={},{}
local function sum(a) local n=0 for _,v in ipairs(a) do n+=v end return n end
assert(sum(B.skinWeights)==10000)
for _,z in B.zones do
	local _,i=E.Distance(z.xp,1)
	assert(i==z.id and #z.pool==10)
	local last=M.zero
	for _,id in z.pool do
		assert(not seen[id] and B.models[id].zone==i)
		assert(M.compare(B.models[id].income,last)>0)
		seen[id],last=true,B.models[id].income
	end
	for _,mult in {.5,1.25,4,60,90*500} do
		local s,luck=0,z.luck*mult
		local odds=E.Odds(i,luck)
		assert(#odds==#z.pool)
		for k,row in odds do
			assert(row.p>0 and row.id==z.pool[k])
			local hit=E.Roll(i,luck,function() return s+row.p*.5 end)
			assert(hit.id==row.id)
			local sizeChance=if hit.giant then B.giantChance else 1-B.giantChance
			assert(math.abs(hit.pExact-row.p*B.skinWeights[hit.skin]/10000*sizeChance)<1e-12)
			s+=row.p
		end
		assert(math.abs(s-1)<1e-10)
	end
end
for i,v in B.models do
	assert(v.id==i and not unique[v.name])
	unique[v.name]=true
	assert((seen[i]==true)==(i<=107 or i>=199))
	for j,a in {1,2,5,15,50} do
		for _,giant in {false,true} do
			assert(M.compare(E.Rate(i,j,giant),M.mul(v.income,a*(giant and 2 or 1)))==0)
		end
	end
end
assert(E.Distance(0,1)==50 and E.Distance(B.zones[2].xp,1)==60)
assert(E.Distance(E.MaxXP,1,1)==59 and E.Distance(E.MaxXP,1)==3835)
assert(E.Luck(15,{1,14,15})==90 and E.Luck(15,{1,15})==1.5)
assert(not pcall(E.Luck,10,{1}) and not pcall(E.Distance,0,0/0))
local status="PASS: 291 IDs, 2910 rates, 1000 rolls, 100 probability totals, 20 boundaries, decimal money, offline, sale, luck and exact odds"
if not game then print(status) end
return status
