-- One controller per server. No profile references leave the server.
local S=game.ServerStorage
local Club=require(S.ClubProgress)
local Garden=require(S.GardenStyle)
local Cup=require(S.DistanceCup)
local Pets=require(S.Pets)
local Store=require(script.Parent.ProfileStore)
local Hub={}
Hub.__index=Hub

local function changed(s)
	s.clubDirty=true
	s.nextSave=math.min(s.nextSave,time()+3)
end

function Hub.new(stamp)
	return setmetatable({cup=Cup.new(stamp),members={}},Hub)
end

function Hub:publish(s)
	local p=s.p
	local pl=s.player
	local attrs={
		EquippedPet=Pets.state(p).equipped,PetStage=Pets.stage(p),GardenPlot=p.plotId,
		GardenHearts=p.progress.hearts or 0,ClubTitle=Club.title(p),
		CupRound=self.cup.round,CupMeters=self.cup:meters(p),CupWins=p.progress.wins or 0,
		GardenTheme=Garden.state(p).floor,
	}
	for key,value in attrs do
		if pl:GetAttribute(key)~=value then pl:SetAttribute(key,value) end
	end
	s.meters.Value=attrs.CupMeters
	s.wins.Value=attrs.CupWins
	Garden.replicate(p,s.garden)
	s.clubDirty=true
end

function Hub:join(s,stamp)
	local p=s.p
	self.members[p.userId]=s
	self.cup:join(p)
	Club.roll(p,stamp)
	local board=Instance.new("Folder")
	board.Name="leaderstats"
	s.meters=Instance.new("IntValue")
	s.meters.Name="Cup (m)" s.meters.Parent=board
	s.wins=Instance.new("IntValue")
	s.wins.Name="Wins" s.wins.Parent=board
	board.Parent=s.player
	self:publish(s)
end

function Hub:leave(s)
	local p=s.p
	self.members[p.userId]=nil
	self.cup:leave(p)
	for _,other in self.members do
		if other.visiting==p.userId then
			other.visiting=nil
			other.clubDirty=true
			other.returnHome=true
		end
	end
end

function Hub:advance(stamp)
	local results=self.cup:finish(stamp)
	for uid,s in self.members do
		if Club.roll(s.p,stamp) then s.clubDirty=true end
		if results then
			s.result=results[uid]
			if s.result then
				changed(s)
				s.roundMessage=Cup.summary(s.result)
			end
			self:publish(s)
		end
	end
end

function Hub:attach(s,snap,stamp,full)
	if full or s.clubDirty or s.clubRevision~=snap.revision or s.seated then
		local data=Club.state(s.p,stamp)
		local host=s.visiting and self.members[s.visiting]
		if host then
			data.visit={id=host.p.userId,name=host.player.DisplayName,
				liked=Garden.voted(host.p,s.p.userId),plot=host.p.plotId}
		end
		data.result=s.result
		data.round=self.cup.round
		snap.club=data
		s.clubRevision=snap.revision
		s.clubDirty=false
	end
end

function Hub:throw(s,distance,perfect,stamp)
	self:advance(stamp)
	self.cup:score(s.p,distance,stamp)
	local growth,gain=Club.throw(s.p,distance,perfect,stamp)
	self:publish(s)
	if growth then changed(s) end
	return growth,gain
end

function Hub:chip(s,stamp)
	Club.record(s.p,"Chips",1,stamp)
	local growth=Pets.earn(s.p,3)
	if growth then self:publish(s) end
	s.clubDirty=true
	return growth
end

function Hub:destination(s,a)
	local other=type(a)=="table" and type(a.id)=="number" and self.members[a.id]
	if not other or other==s or not Store.valid(other.p) or other.garden:GetAttribute("OwnerId")~=other.p.userId then
		return nil
	end
	return other
end

function Hub:act(s,action,a,stamp)
	local p=s.p
	local ok,msg,growth
	if action=="SendPet" or action=="ClaimPet" then
		ok,msg,growth=Pets.expedition(p,action,a,stamp)
	elseif action=="StyleGarden" then
		ok,msg=Garden.apply(p,a)
	elseif action=="EquipTitle" then
		ok,msg=Club.equip(p,a)
	elseif action=="ClaimDaily" then
		ok,msg=Club.claim(p,a,stamp)
	elseif action=="LikeGarden" then
		local other=self:destination(s,a)
		if not other or other.p.userId~=s.visiting then return false,"Visit this garden first" end
		local char=s.player.Character
		local part=char and char:FindFirstChild("HumanoidRootPart")
		ok,msg=Garden.like(p,other.p,part and part.Position,stamp)
		if ok then
			changed(other)
			self:publish(other)
			other.heartMessage=s.player.DisplayName.." liked your garden!"
		end
	else
		return false,"Unknown club action"
	end
	if ok then
		if action~="LikeGarden" then changed(s) self:publish(s) end
	end
	s.clubDirty=true
	return ok,msg,growth
end
return Hub
