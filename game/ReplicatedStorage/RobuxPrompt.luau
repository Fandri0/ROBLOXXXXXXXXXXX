-- Client presentation only. The server verifies passes and records each receipt.
local Prompt={waitSeconds=30}
Prompt.__index=Prompt

function Prompt.new()
	return setmetatable({pending={},seen={},thanks=0},Prompt)
end

local function release(self,id)
	local pending=self.pending[id]
	if not pending then return end
	pending.count-=1
	if pending.count==0 then self.pending[id]=nil end
end

function Prompt:status(id,now)
	local pending=self.pending[id]
	if not pending then return "ready" end
	return if now>=pending.untilTime then "delayed" else "waiting"
end

function Prompt:begin(id,isPass,now,confirmed)
	if self.active then return false end
	if not isPass then
		local status=self:status(id,now)
		if status=="waiting" or (status=="delayed" and not confirmed) then return false end
		-- An early receipt may arrive before the prompt's close signal.
		local pending=self.pending[id] or {count=0,untilTime=0}
		pending.count+=1
		self.pending[id]=pending
	end
	self.active={id=id,isPass=isPass}
	return true
end

function Prompt:finish(id,isPass,purchased,now)
	local active=self.active
	if not active or active.id~=id or active.isPass~=isPass then return false end
	self.active=nil
	if not isPass then
		if not purchased then release(self,id)
		elseif self.pending[id] then self.pending[id].untilTime=now+Prompt.waitSeconds end
	end
	return true
end

function Prompt:receipt(id,purchaseId)
	if self.seen[purchaseId] then return false end
	self.seen[purchaseId]=true
	release(self,id)
	self.thanks+=1
	return true
end

function Prompt:takeThanks()
	if self.active or self.thanks==0 then return false end
	self.thanks-=1
	return true
end

return table.freeze(Prompt)
