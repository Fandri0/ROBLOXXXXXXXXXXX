-- Only server-accepted throws advance research. Index keys survive sales and skin changes.
local B = require(game.ServerStorage.Balance)
local Protocol = require(game.ReplicatedStorage.Protocol)
local Research = {}
local ordinary, rewards = {}, {}
for zone = 1, Protocol.MaxZone do
	for _, id in B.zones[zone].pool do ordinary[tostring(id)] = zone end
end

local function register(id, group)
	local m = B.models[id]
	table.insert(rewards, {
		id=id, group=group, name=m.name, income=m.income, hue=m.hue, zone=m.minZone,
		required=m.eventPoints or m.perfectAfterUnlock, species=m.minSpecies,
	})
end
local sets={"Cipher","Crown","Reactor"}
local legacyGates={Cipher=10,Crown=35,Reactor=75}
local gates={}
for i,name in sets do
	local first=108+6*(i-1)
	gates[name]=B.models[first].minSpecies
	for id=first,first+5 do register(id,name) end
end
for id=160,178 do register(id, "Starfall") end
Research.catalog = rewards

local function count(n, max)
	if type(n) ~= "number" or n%1 ~= 0 then return 0 end
	return math.clamp(n, 0, max)
end

local function unlocked(r,group,species)
	return species>=gates[group] or r.legacyFinds>=legacyGates[group]
end

function Research.restore(p)
	local r = p.progress
	r.stars = count(r.stars, 2147483647)
	r.farthest = count(r.farthest, Protocol.MaxZone)
	p.species = 0
	for key in p.index do
		if ordinary[key] then
			p.species += 1
			r.farthest = math.max(r.farthest, ordinary[key])
		end
	end
	-- Snapshot once, before the first throw in the expanded catalog. A saved
	-- zero means this player started fresh. Rejoining never moves this cutoff.
	r.legacyFinds=count(if r.legacyFinds==nil then p.species else r.legacyFinds,132)
	for _,group in sets do
		r[group]=if unlocked(r,group,p.species) then count(r[group],75) else 0
	end
	for _, entry in rewards do
		local key = tostring(entry.id)
		if p.index[key] then p.claimed[key] = true end
	end
end

function Research.state(p)
	if p.species == nil then Research.restore(p) end
	local out={stars=p.progress.stars, farthest=p.progress.farthest, species=p.species}
	-- A missing field is locked. Zero means the next perfect throw counts.
	for _,group in sets do
		if unlocked(p.progress,group,p.species) then out[group]=p.progress[group] end
	end
	return out
end

local function unlock(p, give)
	local wins = {}
	for _, entry in rewards do
		local key = tostring(entry.id)
		if p.claimed[key] or p.index[key] then continue end
		if entry.species then
			if not unlocked(p.progress,entry.group,p.species) or p.progress[entry.group] < entry.required then continue end
		elseif p.progress.stars < entry.required or p.progress.farthest < entry.zone then
			continue
		end
		local reward = {id=entry.id, skin=1, giant=false, hue=entry.hue}
		give(p, reward)
		p.claimed[key] = true
		table.insert(wins, reward)
	end
	return wins
end

function Research.record(p, row, zone, perfect, tutorial, give)
	if p.species == nil then Research.restore(p) end
	local key = tostring(row.id)
	assert(ordinary[key] == zone, "Throw must land in the model's zone")
	local before, newSpecies = p.species, not p.index[key]
	local fresh, sale = give(p, row)
	if newSpecies then p.species += 1 end
	local r = p.progress
	r.farthest = math.max(r.farthest, zone)
	if not tutorial then
		r.stars = math.min(2147483647, r.stars+1)
		-- An unlock starts on the NEXT throw. A miss never resets progress.
		if perfect then
			for _,group in sets do
				if unlocked(r,group,before) then r[group]=math.min(75,r[group]+1) end
			end
		end
	end
	return fresh, sale, unlock(p, give)
end

function Research.bonus(p, give)
	p.progress.stars = math.min(2147483647, p.progress.stars+1)
	p.revision += 1
	return unlock(p, give)
end
return table.freeze(Research)
