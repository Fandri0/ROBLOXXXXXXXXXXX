local Money=require(game.ReplicatedStorage.Money)
-- Personal garden appearance is independent from AI slots and plot assignment.
-- A pack owns BOTH materials. Mixing two purchased packs is always free.
local C=require(game.ReplicatedStorage.ClubCatalog)
local P=require(game.ReplicatedStorage.Protocol)
local Style={}
local function mask(value,count)
	return if type(value)=="number" and value%1==0 and value>=0 and value<2^count then value else 0
end
function Style.state(p)
	local r=p.progress
	local themes=bit32.bor(1,mask(r.themeMask,#C.themes))
	local decor=mask(r.decorMask,#C.decor)
	local function theme(id)
		return if C.index(id,#C.themes) and C.has(themes,id) then id else 1
	end
	return {themes=themes,decor=decor,show=bit32.band(mask(r.decorOn,#C.decor),decor),
		floor=theme(r.ground),fence=theme(r.fence),sign=C.index(r.sign,#C.signs) and r.sign or 1}
end

local function price(nextSet,owned,catalog)
	local total=Money.zero
	for i,entry in catalog do
		if C.has(nextSet,i) and not C.has(owned,i) then total=Money.add(total,entry.price) end
	end
	return total
end

function Style.apply(p,a)
	if type(a)~="table" or a.revision~=p.revision then return false,"Refresh your garden" end
	if not C.index(a.floor,#C.themes) or not C.index(a.fence,#C.themes)
		or not C.index(a.sign,#C.signs) or mask(a.show,#C.decor)~=a.show then
		return false,"Choose available styles"
	end
	local prev=Style.state(p)
	if a.floor==prev.floor and a.fence==prev.fence and a.sign==prev.sign and a.show==prev.show then
		return false,"Already applied"
	end
	local themes=bit32.bor(prev.themes,2^(a.floor-1),2^(a.fence-1))
	local decor=bit32.bor(prev.decor,a.show)
	local cost=Money.add(price(themes,prev.themes,C.themes),price(decor,prev.decor,C.decor))
	if not Money.valid(a.quote) or Money.compare(cost,a.quote)~=0 then return false,"The price changed. Review your selection" end
	if Money.compare(p.coins,cost)<0 then return false,"Need $"..P.compact(Money.sub(cost,p.coins)).." more" end
	local r=p.progress
	p.coins=Money.sub(p.coins,cost)
	r.themeMask,r.decorMask,r.decorOn=themes,decor,a.show
	r.ground,r.fence,r.sign,r.styled=a.floor,a.fence,a.sign,1
	p.revision+=1
	return true,cost.m>0 and ("Garden updated    -$"..P.compact(cost)) or "Garden updated"
end

-- Hearts belong to the destination profile and the server's UTC day. Keep
-- today's voter IDs there only, so a reconnect cannot duplicate a vote.
function Style.rollHearts(p,day)
	local r=p.progress
	if not r.heartDay or r.heartDay<day then
		r.heartDay,r.heartList=day,","
	end
end
function Style.voted(host,visitorId)
	return string.find(host.progress.heartList or ",",","..visitorId..",",1,true)~=nil
end
function Style.like(visitor,host,worldPosition,stamp)
	if not host or not visitor or visitor.userId==host.userId then return false,"Visit another garden" end
	if typeof(worldPosition)~="Vector3" then return false,"Move closer to the garden" end
	local v=P.origin(host.plotId):PointToObjectSpace(worldPosition)
	if not (math.abs(v.X)<=41 and v.Z>=-35 and v.Z<=49 and v.Y>=-1 and v.Y<16) then
		return false,"Visit this garden first"
	end
	local day=math.floor(stamp/86400)
	Style.rollHearts(host,day)
	local r=host.progress
	if r.heartDay~=day or Style.voted(host,visitor.userId) then return false,"Already liked today" end
	r.heartList..=visitor.userId..","
	r.hearts=(r.hearts or 0)+1
	-- Social changes must not invalidate an in-progress purchase on the host.
	return true,"Heart sent!"
end

function Style.replicate(p,g)
	local s=Style.state(p)
	g:SetAttribute("GroundStyle",s.floor)
	g:SetAttribute("RailStyle",s.fence)
	g:SetAttribute("GardenDecor",s.show)
	g:SetAttribute("SignStyle",s.sign)
	g:SetAttribute("GardenHearts",p.progress.hearts or 0)
end
return table.freeze(Style)
