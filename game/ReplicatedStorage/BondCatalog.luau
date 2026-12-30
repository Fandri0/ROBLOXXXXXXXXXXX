-- Only presentation and compatible species live on the client. Timers, selection
-- and all award calculations are owned by the player's server session.
local C={radius=12,limit=3}
C.personal={
	[160]="Comets: +0.12s each side",
	[161]="Training chips stay 2s longer",
	[162]="Training: +4% XP",
	[163]="Boost lasts 1s longer",
	[108]="Throw luck +4%",
	[109]="Wider PERFECT window",
	[114]="Training: +6% XP",
	[120]="Throw luck +6%",
}
C.list={
	{1,39,"Pulse + G-Plex","Dialogue","10s of pair income per minute","66F4ED",60},
	{1,11,"Pulse + Cascade","Stream","6s of pair income per minute","89FBB0",60},
	{160,161,"Crescent + Satellite","Eclipse","Next PERFECT is easier","FFDC8D",35},
	{162,163,"Phobos + Deimos","Gravity","12s of +25% XP per minute","9AB2FF",60},
	{108,109,"Cipher + Incognito","Decoder","Next throw gets +25% luck","56E9FF",45},
	{114,115,"Scepter + Monarch","Royal","Boost lasts 2s longer","FFD05B"},
	{120,121,"Hypersonic + Firefall","Solar","Bigger comet ring","FF9466"},
}
function C.partner(id,other)
	for k,d in C.list do
		if (id==d[1] and other==d[2]) or (id==d[2] and other==d[1]) then return k end
	end
end
-- UI markers and automatic placement use the same deterministic search.
-- The server independently checks occupancy with its own callback.
function C.candidates(at,free,limit)
	local result={}
	for _,r in {10,8,11.9} do
		for i=0,15 do
			local angle=i%4*math.pi/2+math.floor(i/4)*math.pi/8
			local x,z=at.x+r*math.cos(angle),at.z+r*math.sin(angle)
			if not free(x,z) then continue end
			local crowded=false
			for _,o in result do
				if (x-o.x)^2+(z-o.z)^2<12 then crowded=true break end
			end
			if not crowded then table.insert(result,{x=x,z=z}) end
			if #result>=limit then return result end
		end
	end
	return result
end
function C.hint(id)
	local names={}
	for _,d in C.list do
		if id==d[1] or id==d[2] then
			table.insert(names,string.split(d[3]," + ")[id==d[1] and 2 or 1])
		end
	end
	if #names>0 then return table.concat(names," / ") end
end
return table.freeze(C)
