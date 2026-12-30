local Money=if script then require(script.Parent.Money) else require("./Money")
-- IDs in the save file are append-only. Clients see the same descriptions as
-- the server. No request contains a balance, a distance, a duration or an XP gain.
local C = {}
C.themes = {
	{name="Meadow", price=Money.from(0), floor={"58B754","65C35A"}, rail={"99502C","BC723C","FFD679"}, bloom={"46CB50","91E632"}, light="FFDF70"},
	{name="Sakura", price=Money.from(240e3), floor={"F2BFCC","FFD6DA"}, rail={"59224A","A03458","FFEDA7"}, bloom={"FF669B","FFB7DD"}, light="FF87CD"},
	{name="Lagoon", price=Money.from(2.8e6), floor={"28BECC","53D8D6"}, rail={"105793","117FB1","BAFAFF"}, bloom={"03C9BA","73FFAC"}, light="64FCFF"},
	{name="Orbit", price=Money.from(3e15), floor={"3B3976","514C95"}, rail={"262050","6256C7","73FCFF"}, bloom={"7754E5","E67FF9"}, light="AC94FF"},
	{name="Solstice", price=Money.from(1e21), floor={"F59B4A","FFBE65"}, rail={"5B283B","C14D38","FFF29A"}, bloom={"FF553D","FFD659"}, light="FFE665"},
}
C.decor = {
	{name="Glow tree", price=Money.from(90e3), color="A0FA99"},
	{name="Fountain", price=Money.from(650e3), color="67F5FF"},
	{name="Holo planet", price=Money.from(3.2e6), color="C5A1FF"},
}
C.signs = {
	{name="Mint",color="55FFD2"}, {name="Rose",color="FF7BC6"},
	{name="Gold",color="FFDD58"}, {name="Ice",color="7EC5FF"}, {name="Off",color="8A9ABC"},
}

-- Each pet has independent XP. Three growth stages start at levels 1, 3 and 6.
C.levels={0,10,24,44,70,102,142,188,240,300}
C.stages={"Tiny","Grown","Radiant"}
C.routes={
	{name="Moss trail", seconds=120, xp=14, floor=Money.from(20e3), harvest=12, color="92F09C"},
	{name="Coral bay", seconds=600, xp=38, floor=Money.from(75e3), harvest=54, color="6BD9FF"},
	{name="Moon ridge", seconds=1800, xp=84, floor=Money.from(200e3), harvest=135, color="CA9FFF"},
}
C.abilities={
	{label="Pocket harvest",key="harvest",unit="s income per throw",amount={.25,.4,.6}},
	{label="Honey rush",key="honey",unit="s income per PERFECT",amount={1,1.5,2}},
	{label="Bubble guard",key="chip",unit="s to catch a PC chip",amount={1,2,3}},
	{label="Sky tide",key="comet",unit="s comet timing",amount={.04,.07,.1}},
	{label="Fox focus",key="window",unit="s PERFECT timing",amount={.02,.04,.06}},
	{label="Moonlight",key="boost",unit="s PC boost",amount={1,2,3}},
	{label="Nova luck",key="luck",unit="% throw luck",amount={3,5,8}},
}
function C.growth(xp)
	xp=if type(xp)=="number" and xp%1==0 then math.clamp(xp,0,C.levels[#C.levels]) else 0
	local level=1
	while C.levels[level+1] and xp>=C.levels[level+1] do level+=1 end
	return level,if level>=6 then 3 elseif level>=3 then 2 else 1
end
function C.ability(id,stage)
	local spec=C.abilities[id]
	return spec.label.."   +"..spec.amount[stage]..spec.unit
end
function C.tripXP(current,route)
	return math.clamp(C.levels[#C.levels]-current,0,C.routes[route].xp)
end
function C.formatTime(seconds)
	local s=math.max(0,math.ceil(seconds))
	if s>=3600 then return string.format("%dh %02dm",math.floor(s/3600),math.floor(s/60)%60) end
	return string.format("%02d:%02d",math.floor(s/60),s%60)
end
C.roundSeconds=300
function C.cupAward(rate,place)
	local seconds=({30,18,10})[place] or 5
	return Money.mul(Money.max(rate,Money.from(1000)),seconds)
end
C.streakSeconds={2,3,4,5,7,10,20}
C.tasks={
	{{key="Throws",name="Throw a GPU",target=3},{key="Train",name="Train at the PC (sec)",target=15},{key="Meters",name="Fly a total distance (m)",target=120}},
	{{key="Chips",name="Catch PC chips",target=2},{key="Perfect",name="Hit PERFECT",target=2},{key="Throws",name="Throw a GPU",target=6}},
	{{key="Meters",name="Fly a total distance (m)",target=750},{key="Throws",name="Throw a GPU",target=12},{key="Perfect",name="Hit PERFECT",target=5}},
}
C.difficulty={"Easy","Medium","Hard"}
C.taskSeconds={4,10,20}
function C.task(day,tier)
	local choices=C.tasks[tier]
	return choices[1+day%#choices]
end
-- Names are fixed developer text. The plaque uses the player's Roblox username.
C.titles={
	{title="Seedling",caption="Join Grow AI",key="joined",goal=1,color="85F8A5"},
	{title="Landscaper",caption="Customize your garden",key="styled",goal=1,color="FFABE4"},
	{title="Collector",caption="Discover 10 ordinary AIs",key="species",goal=10,color="7BD7FF"},
	{title="Trailblazer",caption="Finish an expedition",key="trips",goal=1,color="8DF8E0"},
	{title="Star Keeper",caption="Reach 10 stars",key="stars",goal=10,color="FFDF60"},
	{title="Perfect Aim",caption="Hit PERFECT 20 times",key="perfects",goal=20,color="FFAB76"},
	{title="Radiant Soul",caption="Raise a Radiant pet",key="petLevel",goal=6,color="EFAAFF"},
	{title="Champion",caption="Win a server cup",key="wins",goal=1,color="FFDE75"},
	{title="Daybreaker",caption="Visit 7 days in a row",key="bestStreak",goal=7,color="C7F47B"},
	{title="Garden Star",caption="Earn 5 garden hearts",key="hearts",goal=5,color="FF819F"},
	{title="High Flyer",caption="Fly 1,000 m in one throw",key="record",goal=1000,color="C8AAFF"},
	{title="Task Master",caption="Claim 12 daily quests",key="quests",goal=12,color="7DCCFD"},
}
function C.has(mask,index)
	return bit32.btest(mask,2^(index-1))
end
function C.index(value,size)
	return type(value)=="number" and value%1==0 and value>=1 and value<=size
end
return table.freeze(C)
