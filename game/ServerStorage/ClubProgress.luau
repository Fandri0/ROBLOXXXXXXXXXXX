local Money=require(game.ReplicatedStorage.Money)
-- Daily UTC progression, login rewards and permanent title choices.
local C=require(game.ReplicatedStorage.ClubCatalog)
local P=require(game.ReplicatedStorage.Protocol)
local E=require(game.ServerStorage.Economy)
local Pets=require(game.ServerStorage.Pets)
local Style=require(game.ServerStorage.GardenStyle)
local Club={}
local dayLength=86400
local function plus(r,key,n)
	r[key]=math.min(2147483647,(r[key] or 0)+n)
end
local keys={"Throws","Train","Perfect","Chips","Meters"}
function Club.roll(p,stamp)
	local r=p.progress
	local day=math.floor(stamp/dayLength)
	if r.clubDay and day<=r.clubDay then return false end
	r.streak=(r.clubDay==day-1) and math.min(100000,(r.streak or 0)+1) or 1
	r.bestStreak=math.max(r.bestStreak or 0,r.streak)
	r.clubDay,r.dailyMask=day,0
	for i=1,4 do r["dailyPaid"..i]=nil end
	for _,key in keys do r["daily"..key]=0 end
	Style.rollHearts(p,day)
	return true
end
function Club.record(p,key,n,stamp)
	Club.roll(p,stamp)
	plus(p.progress,"daily"..key,n)
end
-- Do not credit old seconds to a new day when the player is already training.
function Club.training(p,elapsed,stamp)
	Club.roll(p,stamp)
	local active=math.min(math.max(0,elapsed),math.max(0,stamp-p.progress.clubDay*dayLength))
	plus(p.progress,"dailyTrain",active)
end
function Club.throw(p,distance,perfect,stamp)
	Club.roll(p,stamp)
	local r=p.progress
	plus(r,"dailyThrows",1)
	plus(r,"dailyMeters",math.floor(distance))
	r.record=math.max(r.record or 0,math.floor(distance))
	if perfect then
		plus(r,"dailyPerfect",1)
		plus(r,"perfects",1)
	end
	return Pets.afterThrow(p,perfect)
end
local function reward(p,index)
	local r=p.progress
	local seconds=if index==1 then C.streakSeconds[(r.streak-1)%#C.streakSeconds+1] else C.taskSeconds[index-1]
	return Money.mul(Money.max(p.savedRate,Money.from(1000)),seconds)
end
local function status(p,index)
	local r=p.progress
	local taskInfo=if index>1 then C.task(r.clubDay,index-1) else nil
	local value=if taskInfo then math.floor(r["daily"..taskInfo.key]) else 1
	local goal=if taskInfo then taskInfo.target else 1
	local done=C.has(r.dailyMask,index)
	return {count=math.min(goal,value),coins=done and r["dailyPaid"..index] or reward(p,index),done=done,ready=value>=goal}
end
function Club.claim(p,a,stamp)
	Club.roll(p,stamp)
	local r=p.progress
	if type(a)~="table" or a.day~=r.clubDay or not C.index(a.index,4) then return false,"The day changed. Refresh quests" end
	local index=a.index
	local row=status(p,index)
	if row.done then return false,"Reward already claimed" end
	if not row.ready then return false,"Complete this quest first" end
	local total=E.Deposit(p.coins,row.coins)
	if Money.compare(total,p.coins)==0 then return false,"Spend some coins first" end
	local gain=Money.sub(total,p.coins)
	p.coins=total
	r.dailyMask=bit32.bor(r.dailyMask,2^(index-1))
	r["dailyPaid"..index]=gain
	if index>1 then plus(r,"quests",1) end
	p.revision+=1
	return true,(index==1 and "Welcome back   " or "Quest complete   ").."+$"..P.compact(gain)
end

local function values(p,journal)
	local r=p.progress
	local level,mask=0,Pets.state(p).mask
	for i,xp in journal.levels do
		if C.has(mask,i) then
			local lv=C.growth(xp)
			level=math.max(level,lv)
		end
	end
	return {joined=1,styled=r.styled or 0,species=p.species or 0,trips=r.trips or 0,
		stars=r.stars or 0,perfects=r.perfects or 0,petLevel=level,wins=r.wins or 0,
		bestStreak=r.bestStreak or 0,hearts=r.hearts or 0,record=r.record or 0,quests=r.quests or 0}
end
function Club.equip(p,a)
	if type(a)~="table" or a.revision~=p.revision or not C.index(a.id,#C.titles) then return false,"Choose a title" end
	local item=C.titles[a.id]
	if values(p,Pets.journal(p))[item.key]<item.goal then return false,"Title locked" end
	if p.progress.title==a.id then return false,"Title already equipped" end
	p.progress.title=a.id
	p.revision+=1
	return true,"Title equipped    "..item.title
end
function Club.title(p)
	local id=p.progress.title
	return if C.index(id,#C.titles) then id else 1
end
function Club.state(p,stamp)
	Club.roll(p,stamp)
	local r=p.progress
	local journal=Pets.journal(p)
	local progress=values(p,journal)
	local daily={}
	for i=1,4 do daily[i]=status(p,i) end
	local title=Club.title(p)
	if progress[C.titles[title].key]<C.titles[title].goal then title=1 r.title=1 end
	return {day=r.clubDay,streak=r.streak,daily=daily,garden=Style.state(p),journal=journal,
		values=progress,title=title}
end
return table.freeze(Club)
