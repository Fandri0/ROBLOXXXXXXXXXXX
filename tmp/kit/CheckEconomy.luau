-- Luau CLI: luau CheckEconomy.luau. Studio: put as Script next to the modules in a test place.
local B=if script then require(script.Parent.Balance) else require("./Balance")
local E=if script then require(script.Parent.Economy) else require("./Economy")
assert(#B.models==198 and #B.computers==22 and #B.gpus==15 and #B.zones==15)
local seen,unique={},{}
local function sum(a) local n=0 for _,v in ipairs(a) do n+=v end return n end
assert(sum(B.skinWeights)==10000)
for _,z in ipairs(B.zones) do
 local _,i=E.Distance(z.xp,1)
 assert(i==z.id)
 for _,luck in ipairs({1,1.25,4,60,90}) do
  local s=0
  for _,row in ipairs(E.Odds(i,luck)) do
   assert(row.p>0 and B.models[row.id].zone==i)
   s+=row.p
   seen[row.id]=true
  end
  assert(math.abs(s-1)<1e-10)
 end
end
for i,v in ipairs(B.models) do
 assert(v.id==i and not unique[v.name])
 unique[v.name]=true
 assert((seen[i]==true)==(i<=107))
 for j,a in ipairs({10,15,30,50,100}) do assert(E.Rate10(i,j)==a*v.income) end
end
assert(E.Distance(0,1)==50 and E.Distance(10,1)==60 and E.Distance(20,.86)>=60)
assert(E.Distance(E.MaxXP,1,1)==59 and E.Distance(E.MaxXP,1)==2635)
assert(E.Offline10(1200,3600)==432000 and E.Offline10(1200,100000)==3456000)
assert(E.Offline10(1200,-1)==0 and E.Sale10(1,1)==100)
assert(E.Luck(15,{1,14,15})==90 and E.Luck(15,{1,15})==1.5)
assert(not pcall(E.Luck,10,{1}))
assert(not pcall(E.Distance,0,0/0))
assert(E.Deposit10(E.MaxCoins10-10,50)==E.MaxCoins10)
local win=E.Roll(1,1,function() return 0 end)
assert(win.id==1 and win.giant and win.skin==1)
local last=E.Roll(2,1,function()return .999999 end)
assert(last.id==47 and last.skin==5 and last.rate10==12000 and not last.giant)
print("PASS: 198 IDs, 990 rates, 75 probability totals, 15 boundaries, offline, sale, cap, luck, invalid inputs")
