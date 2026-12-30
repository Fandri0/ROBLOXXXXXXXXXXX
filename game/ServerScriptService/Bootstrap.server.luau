local Money=require(game.ReplicatedStorage.Money)
local Players=game:GetService("Players")
local Shared=game:GetService("ReplicatedStorage")
local Net=Shared:WaitForChild("Net")
local P=require(Shared.Protocol)
local Store=require(script.Parent.ProfileStore)
local pending,closing=0,false
local Profiles=require(script.Parent.Profiles)
local Robux=require(script.Parent.RobuxService)
local Benefits=require(script.Parent.ShopBenefits)
local Plots=require(script.Parent.Plots)
local B=require(game.ServerStorage.Balance)
local E=require(game.ServerStorage.Economy)
local Research=require(game.ServerStorage.Research)
local Pets=require(game.ServerStorage.Pets)
local Bonds=require(game.ServerStorage.Bonds)
local Starfall=require(game.ServerStorage.Starfall)
Starfall.start()
local course={}
for i=1,P.MaxZone do
	local zone=B.zones[i]
	course[i]={name=zone.name,min=zone.start,max=zone.stop-1,xp=zone.xp,luck=zone.luck}
end
local catalog={}
for i=1,P.MaxZone do
	for _,id in B.zones[i].pool do
		local model=B.models[id]
		table.insert(catalog,{id=id,name=model.name,hue=model.hue,zone=i,income=model.income})
	end
end
local random=Random.new()
local sessions={}
local Gate=require(script.Parent.RequestGate)
local PC=require(script.Parent.PCSession)
local Testing=require(script.Parent.StudioTesting)
local Club=require(game.ServerStorage.ClubProgress)
local hub=require(script.Parent.ClubServer).new(workspace:GetServerTimeNow())

local function reply(s,id,event,data,includeCatalog)
	local snap=Profiles.snapshot(s.p)
	Robux.previewCards(s.p,snap)
	-- Existing occupied gardens and Best also count as a first placement.
	if snap.used>0 then s.p.flags.hasPlaced=true end
	snap.hasPlaced=s.p.flags.hasPlaced==true
	snap.hasThrown=s.p.flags.first==true
	snap.reach=E.Reach(s.p.xp)
	hub:attach(s,snap,workspace:GetServerTimeNow(),includeCatalog or event=="Face" or event=="Club")
	snap.seated=s.seated
	if s.nextThrow>time() then
		snap.throwReady=workspace:GetServerTimeNow()+s.nextThrow-time()
	end
	if includeCatalog or event=="Face" then
		snap.catalog=catalog snap.course=course snap.rewards=Research.catalog snap.gpus=E.GpuCatalog
		snap.skinMultipliers=B.skinMultipliers snap.giantMultiplier=B.giantMultiplier
	end
	snap.studio=Testing.state(s.p)
 if s.seated then
  snap.run=PC.state(s,workspace:GetServerTimeNow())
  snap.run.cap=B.zones[P.MaxZone].nextXP
  for i=1,P.MaxZone do
   local z=B.zones[i]
   if s.p.xp<z.nextXP or i==P.MaxZone then snap.run.base=z.xp snap.run.goal=z.nextXP break end
  end
 end
	-- The timed comet starts on the server. Avoid resending thousands of unchanged
	-- inventory rows while the player has less than two seconds to react.
	local unchanged=event=="Donation" or event=="Club" or event=="Social" or event=="CometOpen"
		or (event=="CometResult" and #data.wins==0)
	if (event or id~=0) and not unchanged then
		snap.rows=s.p.rows
		snap.index=s.p.index
		snap.positions={}
		for uid,pos in s.p.slots do snap.positions[tostring(uid)]=pos end
	end
	Net.Reply:FireClient(s.player,id,snap,event,data)
end

local function sync(s)
	local now=time()
	if s.seated then Club.training(s.p,now-s.p.lastTick,workspace:GetServerTimeNow()) end
 -- Previous sync precedes every claim; only credit the overlap with the active boost.
 local extra=PC.bonus(s,now)
 Profiles.settle(s.p,now,s.seated,extra)
 Plots.charge(s.p)
end

local shop=Robux.start(require(Shared.RobuxCatalog),sessions,sync,Plots.render,reply)

-- One extra focus per long throw. The short and static cameras need the
-- landing immediately. Only the full chase streams the route in sequence.
local function clearFlight(s)
 local f=s.focus
 if not f then return end
 s.focus=nil
 if s.player.Parent then s.player:RemoveReplicationFocus(f) end
 f:Destroy()
end
local function streamFlight(s,d,duration,landingOnly)
 clearFlight(s)
 local length=P.trackLength(d)
 if not workspace.StreamingEnabled or length<600 then return end
 local f=Instance.new("Part")
 f.Name="FlightFocus"
 f.Anchored=true f.CanCollide=false f.CanTouch=false f.CanQuery=false
 f.Transparency=1 f.Size=Vector3.one
 f.Position=Vector3.new(0,0,-(landingOnly and length or math.min(length,450)))
 f.Parent=workspace
 s.focus=f
 s.player:AddReplicationFocus(f)
 task.delay(duration+65,function() if s.focus==f then clearFlight(s) end end)
 if landingOnly then return end
 local start=time()
 task.spawn(function()
  while s.focus==f do
   local t=math.clamp((time()-start-1)/duration,0,1)
   local at=math.min(length,length*P.flightProgress(t)+340)
   f.Position=Vector3.new(0,0,-at)
   if t==1 then break end
   task.wait(.16)
  end
 end)
end

local function move(s,destination,host)
 s.comet=nil
 clearFlight(s)
	local ch=s.player.Character
	local h=ch and ch:FindFirstChildOfClass("Humanoid")
	if not h or h.Health<=0 or not ch.PrimaryPart then return end
	if h.Sit then h.Sit=false task.wait(.12) end
	if ch~=s.player.Character or sessions[s.player]~=s then return end
	if host and hub.members[host.p.userId]~=host then host=nil end
	s.visiting=host and host.p.userId or nil
	s.returnHome=nil
	local cf=P.origin(s.p.plotId)*CFrame.new(0,3.3,44)
	if host then cf=P.origin(host.p.plotId)*CFrame.new(0,3.3,40)
	elseif destination=="Launch" then cf=P.launchCFrame(s.p.plotId)
	elseif destination=="PC" then cf=s.garden.PC.Seat.CFrame*CFrame.new(0,2.4,0) end
	ch:PivotTo(cf)
	ch.PrimaryPart.AssemblyLinearVelocity=Vector3.zero
	if destination=="PC" and not s.garden.PC.Seat.Occupant then s.garden.PC.Seat:Sit(h) end
	ch:SetAttribute("AtGarden",true)
	reply(s,0,"Face",cf)
end

local function connect(player)
	if closing or sessions[player] then return end
	local s={player=player,lastId=0,nextThrow=0,nextBuy=0,seated=false}
	sessions[player]=s
	local function ready()
		if player.Presence~=Enum.PlayerPresence.Connected or s.p or s.loading or closing then return end
  s.loading=true
  pending+=1
  local userId=player.UserId
  -- A rapid reconnect must never reuse a previous in-flight load.
  while Profiles.get(userId) and sessions[player]==s and not closing do task.wait(.1) end
  if sessions[player]~=s or closing then pending-=1 return end
  local p=Profiles.open(userId)
  local loaded,credit=Store.load(p)
  if not loaded or sessions[player]~=s or closing then
   if loaded then Store.save(p,true) end
   Profiles.close(userId)
   pending-=1
   if not loaded and sessions[player]==s then
    warn("Could not load profile",userId,credit)
    player:Kick("Progress unavailable. Please rejoin in a moment.")
   end
   return
  end
  pending-=1
  Profiles.restore(p)
  s.p=p
  player:SetAttribute("EquippedPet",Pets.state(p).equipped)
  s.nextSave=time()+60
  s.credit=credit
		s.garden=Plots.assign(s.p,player.DisplayName)
		hub:join(s,workspace:GetServerTimeNow())
		shop.join(s)
		local seat=s.garden.PC.Seat
		s.occupant=seat:GetPropertyChangedSignal("Occupant"):Connect(function()
			sync(s)
			local h=seat.Occupant
			PC.seat(s,h~=nil and h.Parent==player.Character,workspace:GetServerTimeNow())
			if h and not s.seated then h.Sit=false end
			reply(s,0)
		end)
		local function spawn(ch)
			shop.character(s,ch)
			-- CharacterAdded can precede the Humanoid, PrimaryPart or workspace parent.
			-- Wait for all prerequisites of move, and never move a replaced character.
			local deadline=time()+10
			while ch==player.Character and sessions[player]==s and time()<deadline do
				if ch:GetAttribute("AtGarden") then return end
				local h=ch:FindFirstChildOfClass("Humanoid")
				if ch:IsDescendantOf(workspace) and h and h.Health>0 and ch.PrimaryPart and ch:FindFirstChild("HumanoidRootPart") then
					move(s,"Home")
					return
				end
				task.wait(.05)
			end
		end
		s.added=player.CharacterAdded:Connect(spawn)
		if player.Character then task.spawn(spawn,player.Character) end
	end
	s.presence=player:GetPropertyChangedSignal("Presence"):Connect(ready)
	ready()
end

local function launch(s,id,request)
	local ch=s.player.Character
	local h=ch and ch:FindFirstChildOfClass("Humanoid")
	local root=ch and ch:FindFirstChild("HumanoidRootPart")
	if not h or h.Health<=0 or h.Sit or not root then return end
	local v=root.Position
	if not P.onLaunchPad(v) then
		move(s,"Launch") return
	end
	local now=time()
	if now<s.nextThrow then return end
	local p=s.p
	local target,still,err=E.ThrowOptions(request,p.xp,p.flags.first==true)
	if err then reply(s,id,"Notice",err) return end
	s.nextThrow=now+3
	local test=Testing.state(p)
	local manual=test and test.power~=nil
	local first=not p.flags.first and not manual
	local acceptedAt=workspace:GetServerTimeNow()
	local t=(acceptedAt-math.clamp(s.player:GetNetworkPing(),0,.18))%2
	local perks=Bonds.passives(p)
	local meter=manual and test.power or (first and 1 or P.power(t,perks.window+Pets.perk(p,"window")))
	local d,z=E.Distance(p.xp,meter,target)
	local quick=E.HasLanded(p.index,z)
	local duration=P.flightDuration(d,quick)
	local card=Benefits.luck(p)
	local boost=perks.luck*(1+Pets.perk(p,"luck")/100)
	local row,guaranteed,luck,category,mult=E.Throw(z,card,boost,first,function() return random:NextNumber() end)
	-- A fixed gift has no random jackpot, including the camera and reveal effects.
	if guaranteed then category=1 end
	local stages=P.flightStages(B.zones,z,luck,mult)
	local comet=Starfall.offer(s,id,acceptedAt,not guaranteed,random:NextNumber(),perks.comet+Pets.perk(p,"comet"),test and test.preview)
	if not guaranteed then
		Bonds.consume(p)
		if p.shopAllowed and p.shopBoosts.throws>0 then
			Benefits.afterThrow(p)
			s.nextSave=math.min(s.nextSave,time()+3)
		end
	end
	local model=B.models[row.id]
	row.hue=model.hue
	local fresh,sale,wins=Profiles.throw(p,row,z,meter==1,guaranteed)
	local growth,petCoins
	if not guaranteed then growth,petCoins=hub:throw(s,d,meter==1,acceptedAt) end
	-- Pay the pet against the original garden and keep the reveal rewards intact.
	if p.passes.auto=="owned" then
		local finds=table.clone(wins)
		if not sale then table.insert(finds,row) end
		if Profiles.autoArrange(p,finds) then s.nextSave=math.min(s.nextSave,time()+3) end
	end
	if #wins>0 then s.nextSave=math.min(s.nextSave,time()+3) end
	Plots.render(p)
	streamFlight(s,d,duration,still or quick)
	reply(s,id,"Flight",{row=row,wins=wins,comet=comet,points=p.progress.stars,fresh=fresh,sale=sale,first=guaranteed,growth=growth,petCoins=petCoins,
		d=d,zone=B.zones[z].name,zoneId=z,target=target,quick=quick,duration=duration,rarity=model.rarity,
		title=model.name,skin=B.skins[row.skin],perfect=meter==1,power=meter,from=v,luck=luck,category=category,stages=stages})
end

Net.Request.OnServerEvent:Connect(function(player,id,action,a)
	local s=sessions[player]
	if not s or not s.p or not Store.valid(s.p) then return end
	local now=time()
	if not Gate.accept(s,id,action,now) then return end
	s.clientReady=true
	local p=s.p
	sync(s)
	if action=="OpenComet" then
		local attempt=Starfall.open(s,a,workspace:GetServerTimeNow())
		if attempt then reply(s,id,"CometOpen",attempt) end
	elseif action=="CatchComet" then
		local hit=Starfall.tap(s,a,workspace:GetServerTimeNow(),player:GetNetworkPing())
		if hit==nil then return end
		local wins=if hit then Research.bonus(p,Profiles.award) else {}
		if #wins>0 and Profiles.autoArrange(p,wins) then Plots.render(p) end
		if #wins>0 then s.nextSave=math.min(s.nextSave,time()+3) end
		reply(s,id,"CometResult",{id=a,hit=hit,wins=wins,points=p.progress.stars})
	elseif action=="PassComet" then
		if s.comet and s.comet.id==a then s.comet=nil end
	elseif action=="CatchChip" then
  local stamp=workspace:GetServerTimeNow()
  if PC.claim(s,a,stamp) then
   local growth=hub:chip(s,stamp)
   if growth then reply(s,0,"Social",{growth=growth}) else reply(s,0) end
  end
 elseif action=="VisitGarden" then
  local host=hub:destination(s,a)
  if not host then reply(s,id,"Club",{message="Garden no longer available"}) return end
  s.busy=true move(s,"Visit",host) s.busy=false
 elseif action=="StyleGarden" or action=="LikeGarden" or action=="SendPet" or action=="ClaimPet"
  or action=="ClaimDaily" or action=="EquipTitle" then
  local ok,msg,growth=hub:act(s,action,a,workspace:GetServerTimeNow())
  reply(s,id,"Club",{ok=ok,action=action,message=msg,growth=growth})
 elseif action=="AutoArrange" then
		if Robux.toggle(p,a) then s.nextSave=math.min(s.nextSave,time()+3) end
		reply(s,id)
	elseif action=="RobuxTest" and shop.test then
		shop.test(s,a)
	elseif action=="StudioTest" then
		local ok,msg=Testing.apply(p,a)
		if ok then Plots.render(p) hub:publish(s) end
		reply(s,id,"Notice",msg)
	elseif action==P.Snapshot then
  local msg=s.credit.m>0 and ("Offline earnings    +$"..P.compact(s.credit)) or nil
  s.credit=Money.zero
  reply(s,id,msg and "Notice" or nil,msg,true)
 elseif action=="BuyPet" or action=="EquipPet" then
  if now<s.nextBuy then return end
  s.nextBuy=now+.35
  local ok,msg=Pets.apply(p,action,a)
  if ok then
   hub:publish(s)
   s.nextSave=math.min(s.nextSave,time()+3)
  end
  reply(s,id,"Notice",msg)
 elseif action=="BuyPc" or action=="BuyGpu" or action=="EquipGpu" then
  if now<s.nextBuy then return end
  s.nextBuy=now+.35
  local ok,msg=Profiles.equipment(p,action,a)
  if ok then s.nextSave=math.min(s.nextSave,time()+3) end
  reply(s,id,"Notice",msg)
	elseif action=="Buy" then
		if now<s.nextBuy then return end
		s.nextBuy=now+.7
		local ok,msg=Profiles.expand(p,a)
		if ok then Plots.render(p) end
		reply(s,id,ok and "Bought" or "Notice",msg)
	elseif action=="Sell" or action=="AutoSell" then
		local change=action=="Sell" and Profiles.sell or Profiles.toggleSale
		local _,msg=change(p,a)
		reply(s,id,"Notice",msg)
	elseif action=="Place" then
		local ok,msg=Profiles.place(p,a)
		if ok then Plots.render(p) end
		reply(s,id,ok and "Placed" or "Notice",msg)
	elseif action=="SwitchPair" then
		local ok,msg=Bonds.replace(p,a)
		if ok then Plots.render(p) end
		reply(s,id,"Notice",msg)
	elseif action=="Best" then
		if Profiles.wouldSplit(p) and a~=p.revision then
			reply(s,id,"ConfirmBest","Best will store a partner. Tap again to confirm.")
			return
		end
		Profiles.best(p) Plots.render(p) reply(s,id,"Notice",#p.rows>0 and "Лучшие модели в саду" or "Сначала брось карту")
	elseif action=="Throw" then launch(s,id,a)
 elseif action=="EndFlight" then s.comet=nil clearFlight(s)
	elseif action=="Home" or action=="Launch" or action=="PC" then
		s.busy=true move(s,action) s.busy=false
	end
end)

local function leave(player)
	local s=sessions[player] if not s then return end
	sessions[player]=nil
 clearFlight(s)
	for _,key in {"added","presence","occupant"} do if s[key] then s[key]:Disconnect() end end
	if s.p then
  pending+=1
  sync(s)
  hub:leave(s)
  Plots.release(s.p)
  Profiles.close(player.UserId)
  if Store.valid(s.p) then
   local ok,why=Store.save(s.p,true)
   if not ok then warn("Final save failed",player.UserId,why) end
  end
  pending-=1
 end
end
Players.PlayerRemoving:Connect(leave)
game:BindToClose(function()
 closing=true
 for player in table.clone(sessions) do task.spawn(leave,player) end
 while pending>0 or next(sessions) do task.wait(.1) end
end)
Players.PlayerAdded:Connect(connect)
for _,player in Players:GetPlayers() do task.spawn(connect,player) end

while task.wait(.5) do
	hub:advance(workspace:GetServerTimeNow())
	for _,s in sessions do
		if s.p and not Store.valid(s.p) then
   s.player:Kick("Progress session expired. Please rejoin.")
   leave(s.player)
   continue
  end
  if s.p and time()>=s.nextSave then
   sync(s)
   s.nextSave=time()+60
   task.spawn(function()
    local ok,why=Store.save(s.p,false)
    if not ok then
     warn("Autosave failed",s.player.UserId,why)
     s.nextSave=time()+10
    end
   end)
  end
  local root=s.player.Character and s.player.Character:FindFirstChild('HumanoidRootPart')
		if s.p and root and (root.Position.Z < -8.2 or root.Position.Y < -3) then move(s,'Launch') end
		if s.p and s.returnHome and not s.busy then
			s.busy=true move(s,"Home") s.busy=false
		end
		if s.p and (s.seated or Benefits.ticking(s.p) or s.p.savedRate.m>0 or s.clubDirty or s.roundMessage or s.heartMessage) then
			sync(s)
			if s.roundMessage or s.heartMessage then
				reply(s,0,"Social",{message=s.roundMessage or s.heartMessage})
				if s.roundMessage then s.roundMessage=nil else s.heartMessage=nil end
			else reply(s,0) end
		end
	end
end
