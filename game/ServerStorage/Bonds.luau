local Money=require(game.ReplicatedStorage.Money)
-- A link uses two distinct placed UIDs. Keep an existing link before considering
-- new neighbours; multiple copies never multiply the same recipe or passive.
local C=require(game.ReplicatedStorage.BondCatalog)
local Bonds={}

local function adjacent(p,a,b)
	local x,y=p.slots[a],p.slots[b]
	return type(x)=="table" and type(y)=="table" and p.byUid[a] and p.byUid[b]
		and type(x.x)=="number" and type(x.z)=="number" and type(y.x)=="number" and type(y.z)=="number"
		and (x.x-y.x)^2+(x.z-y.z)^2<=C.radius^2
end

local function empty()
	return {links={},active={},used={},near={},passive={}}
end

local function bind(p,state,key,a,b,elapsed)
	local d=C.list[key]
	if not d or #state.links>=C.limit or state.active[key] or state.used[a] or state.used[b]
		or not adjacent(p,a,b) or p.byUid[a].id~=d[1] or p.byUid[b].id~=d[2] then return false end
	local period=d[7] or 0
	if type(elapsed)~="number" or elapsed<0 or elapsed>period or elapsed~=elapsed then elapsed=0 end
	local item={key=key,a=a,b=b,elapsed=elapsed}
	table.insert(state.links,item)
	state.used[a],state.used[b],state.active[key]=key,key,item
	return true
end

-- Flat progress fields are included in the existing immutable save snapshot.
-- Saved links have no effect unless the same models are still neighbours.
local function persist(p)
	local r,s=p.progress,p.bonds
	for i=1,C.limit do
		local item=s.links[i]
		r["linkA"..i]=item and item.a
		r["linkB"..i]=item and item.b
		r["linkT"..i]=item and item.elapsed
	end
	local classic=s.active[1]
	p.pulse=classic and classic.a
	p.plex=classic and classic.b
	p.orderTime=if classic then classic.elapsed else 0
end

function Bonds.rebuild(p,restore)
	local s=empty()
	local ids={}
	for uid,pos in p.slots do
		local row=p.byUid[uid]
		if not row or type(pos)~="table" or type(pos.x)~="number" or type(pos.z)~="number" then continue end
		table.insert(ids,uid)
		s.passive[row.id]=true
	end
	table.sort(ids)
	if restore then
		local r=p.progress
		for i=1,C.limit do
			local a,b=r["linkA"..i],r["linkB"..i]
			if p.byUid[a] and p.byUid[b] then
				local key=C.partner(p.byUid[a].id,p.byUid[b].id)
				if key then bind(p,s,key,a,b,r["linkT"..i]) end
			end
		end
	elseif p.bonds then
		for _,old in p.bonds.links do bind(p,s,old.key,old.a,old.b,old.elapsed) end
	end
	for key,d in C.list do
		if s.active[key] or not s.passive[d[1]] or not s.passive[d[2]] then continue end
		-- Prefer a free copy over a neighbour who would dissolve another link.
		local candidate
		for _,a in ids do
			if p.byUid[a].id~=d[1] then continue end
			for _,b in ids do
				if p.byUid[b].id~=d[2] or not adjacent(p,a,b) then continue end
				local conflict=s.used[a] or s.used[b]
				if not candidate or (candidate.conflict and not conflict) then
					candidate={key=key,a=a,b=b,conflict=conflict}
				end
				if not conflict then break end
			end
			if candidate and not candidate.conflict then break end
		end
		if candidate then
			if not bind(p,s,key,candidate.a,candidate.b,0) then table.insert(s.near,candidate) end
		end
	end
	if restore and s.active[1] and not p.progress.linkA1 then
		s.active[1].elapsed=math.clamp(p.orderTime,0,59.99999)
	end
	p.bonds=s
	persist(p)
end

function Bonds.replace(p,request)
	if type(request)~="table" or request.revision~=p.revision or not p.bonds then return false,"Refresh pairs" end
	local s=p.bonds
	local old=s.active[request.replace]
	if not old then return false,"Choose an active pair" end
	for _,v in s.near do
		if v.key~=request.key or v.a~=request.a or v.b~=request.b then continue end
		if v.conflict and v.conflict~=old.key then return false,"That AI already has a partner" end
		if not adjacent(p,v.a,v.b) then break end
		for i,link in s.links do
			if link==old then
				s.links[i]={key=v.key,a=v.a,b=v.b,elapsed=0}
				Bonds.rebuild(p)
				p.revision+=1
				return true,C.list[v.key][4].." active"
			end
		end
	end
	return false,"Move your AIs together"
end

function Bonds.state(p)
	if not p.bonds then Bonds.rebuild(p,true) end
	return p.bonds
end

-- Settle the boosted part of the interval analytically, including long frames.
local function boosted(t)
	return math.floor(t/60)*12+math.max(0,t%60-48)
end
function Bonds.gravityOverlap(p,dt,chipTime)
	local link=Bonds.state(p).active[4]
	if not link or chipTime<=0 then return 0 end
	local start=link.elapsed-dt
	return .25*(boosted(start+chipTime)-boosted(start))
end
function Bonds.pay(p,key)
	local link=Bonds.state(p).active[key]
	if not link or (key~=1 and key~=2) then return Money.zero end
	local combined=Money.add(p.byUid[link.a].rate,p.byUid[link.b].rate)
	return Money.mul(combined,key==1 and 10 or 6)
end

function Bonds.settle(p,dt)
	local s=Bonds.state(p)
	local bonus,xpTime=Money.zero,0
	for _,link in s.links do
		local k=link.key
		local d=C.list[k]
		local period=d[7]
		if not period then continue end
		local t=link.elapsed+dt
		if k==1 or k==2 then
			local n=math.floor(t/period)
			link.elapsed=t%period
			if k==1 then p.orders+=n end
			if n>0 then bonus=Money.add(bonus,Money.mul(Bonds.pay(p,k),n)) end
		elseif k==4 then
			xpTime+=.25*(boosted(t)-boosted(link.elapsed))
			link.elapsed=t%period
		else
			link.elapsed=math.min(t,period)
		end
	end
	if bonus.m>0 then p.jobCoins=Money.add(p.jobCoins or Money.zero,bonus) end
	persist(p)
	return bonus,xpTime
end

local function ready(s,k)
	local item=s.active[k]
	return item and item.elapsed>=C.list[k][7] or false
end

function Bonds.passives(p)
	local s=Bonds.state(p)
	local a=s.passive
	return {
		xp=if a[114] then 1.06 elseif a[162] then 1.04 else 1,
		chip=if a[161] then 2 else 0,
		boost=if s.active[6] then 2 elseif a[163] then 1 else 0,
		comet=(a[160] and .12 or 0)+(s.active[7] and .08 or 0),
		window=(a[109] and .022 or 0)+(ready(s,3) and .09 or 0),
		luck=(a[120] and 1.06 or a[108] and 1.04 or 1)*(ready(s,5) and 1.25 or 1),
		gravity=s.active[4] and s.active[4].elapsed>=48 or false,
	}
end

function Bonds.consume(p)
	local s=Bonds.state(p)
	for _,k in {3,5} do
		if ready(s,k) then s.active[k].elapsed=0 end
	end
	persist(p)
end

function Bonds.snapshot(p)
	local s=Bonds.state(p)
	local result={active={},options={},coins=p.jobCoins or Money.zero}
	for _,item in s.links do
		local period=C.list[item.key][7]
		table.insert(result.active,{key=item.key,a=item.a,b=item.b,pay=item.key<=2 and Bonds.pay(p,item.key) or nil,left=period and math.ceil(period-item.elapsed)})
	end
	for _,v in s.near do table.insert(result.options,table.clone(v)) end
	return result
end
return table.freeze(Bonds)
