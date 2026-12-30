local Money=require(game.ReplicatedStorage.Money)
-- One distance contest per server. No user-provided score. A shared best
-- distance is a draw, independent of join order, latency and display name.
local C=require(game.ReplicatedStorage.ClubCatalog)
local E=require(game.ServerStorage.Economy)
local P=require(game.ReplicatedStorage.Protocol)
local Cup={}
function Cup.new(stamp)
	local interval=C.roundSeconds
	local cup={round=math.floor(stamp/interval),entries={}}
	function cup:join(p)
		self.entries[p.userId]={p=p,meters=0}
	end
	function cup:leave(p)
		local row=self.entries[p.userId]
		if row and row.p==p then self.entries[p.userId]=nil end
	end
	function cup:score(p,meters,stamp)
		local row=self.entries[p.userId]
		if not row or row.p~=p or self.round~=math.floor(stamp/interval) then return false end
		if type(meters)~="number" or meters<1 or meters>E.MaxDistance or meters%1~=0 then return false end
		row.meters=math.max(row.meters,meters)
		return true
	end
	function cup:finish(stamp)
		local now=math.floor(stamp/interval)
		if now<=self.round then return nil end
		local order={}
		for _,row in self.entries do
			if row.meters>0 then table.insert(order,row) end
		end
		table.sort(order,function(a,b)
			if a.meters==b.meters then return a.p.userId<b.p.userId end
			return a.meters>b.meters
		end)
		local results={}
		local place,last=0,-1
		for i,row in order do
			if row.meters~=last then place=i last=row.meters end
			local p=row.p
			local result={count=#order,place=place,meters=last,coins=Money.zero,round=self.round}
			results[p.userId]=result
			local r=p.progress
			if #order>=2 and self.round>(r.lastCup or -1) then
				local coins=C.cupAward(p.savedRate,place)
				local total=E.Deposit(p.coins,coins)
				result.coins=Money.sub(total,p.coins)
				p.coins=total
				r.lastCup=self.round
				if place==1 then r.wins=(r.wins or 0)+1 end
				p.revision+=1
			end
			row.meters=0
		end
		self.round=now
		return results
	end
	function cup:meters(p)
		local row=self.entries[p.userId]
		return row and row.meters or 0
	end
	return cup
end
function Cup.summary(result)
	if not result then return "" end
	if result.count<2 then return "Solo best   "..result.meters.."m    2 players for prizes" end
	return "Cup  #"..result.place.."    "..result.meters.."m    +$"..P.compact(result.coins)
end
return table.freeze(Cup)
