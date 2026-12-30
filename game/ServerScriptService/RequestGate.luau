-- The flight can end on the same frame as a tap or a skip. Bound each of
-- those transitions separately so the last valid action always reaches move().
local Gate={}
local channel=table.freeze({
	OpenComet="Open", CatchComet="Tap", PassComet="Tap",
	Home="Home", EndFlight="End", Launch="Travel", PC="Travel", VisitGarden="Travel",
	ClaimDaily="Daily", StyleGarden="Style", LikeGarden="Heart", EquipTitle="Title",
	SendPet="Trip", ClaimPet="Trip", AutoArrange="Arrange", RobuxTest="RobuxTest",
})
function Gate.accept(s,id,action,now)
	if s.busy or type(action)~="string" or type(id)~="number" or id%1~=0
		or id<=s.lastId or id>2147483647 then return false end
	s.lastId=id
	local k=channel[action] or "Request"
	if not s.cooldown then s.cooldown={} end
	if now<(s.cooldown[k] or 0) then return false end
	s.cooldown[k]=now+.08
	return true
end
return table.freeze(Gate)
