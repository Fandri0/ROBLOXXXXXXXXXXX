local Players=game:GetService("Players")
local Shared=game:GetService("ReplicatedStorage")
local Net=Shared:WaitForChild("Net")
local P=require(Shared.Protocol)
local Profiles=require(script.Parent.Profiles)
local Plots=require(script.Parent.Plots)
local B=require(game.ServerStorage.Balance)
local E=require(game.ServerStorage.Economy)
local stages=P.flightStages(B.zones)
local catalog={}
for i=1,P.MaxZone do
	for _,id in B.zones[i].pool do
		local model=B.models[id]
		table.insert(catalog,{id=id,name=model.name,hue=model.hue,zone=i})
	end
end
local random=Random.new()
local sessions={}
local PC=require(script.Parent.PCSession)
local Testing=require(script.Parent.StudioTesting)

local function reply(s,id,event,data,includeCatalog)
	local snap=Profiles.snapshot(s.p)
	snap.seated=s.seated
	if includeCatalog or event=="Face" then snap.catalog=catalog end
	snap.studio=Testing.state(s.p)
 if s.seated then
  snap.run=PC.state(s,workspace:GetServerTimeNow())
  snap.run.cap=B.zones[P.MaxZone].nextXP
  for i=1,P.MaxZone do
   local z=B.zones[i]
   if s.p.xp<z.nextXP or i==P.MaxZone then snap.run.base=z.xp snap.run.goal=z.nextXP break end
  end
 end
	if event or id~=0 then
		snap.rows=s.p.rows
		snap.index=s.p.index
		snap.positions={}
		for uid,pos in s.p.slots do snap.positions[tostring(uid)]=pos end
	end
	Net.Reply:FireClient(s.player,id,snap,event,data)
end

local function sync(s)
	local now=time()
 -- Previous sync precedes every claim; only credit the overlap with the active boost.
 local extra=PC.bonus(s,now)
 Profiles.settle(s.p,now,s.seated,extra)
end

local function move(s,destination)
	local ch=s.player.Character
	local h=ch and ch:FindFirstChildOfClass("Humanoid")
	if not h or h.Health<=0 or not ch.PrimaryPart then return end
	if h.Sit then h.Sit=false task.wait(.12) end
	if ch~=s.player.Character or sessions[s.player]~=s then return end
	local cf=P.origin(s.p.plotId)*CFrame.new(0,3.3,44)
	if destination=="Launch" then cf=CFrame.new((s.p.plotId%5-2)*2,7.4,5)
	elseif destination=="PC" then cf=s.garden.PC.Seat.CFrame*CFrame.new(0,2.4,0) end
	ch:PivotTo(cf)
	ch.PrimaryPart.AssemblyLinearVelocity=Vector3.zero
	if destination=="PC" and not s.garden.PC.Seat.Occupant then s.garden.PC.Seat:Sit(h) end
	ch:SetAttribute("AtGarden",true)
	reply(s,0,"Face",cf)
end

local function connect(player)
	if sessions[player] then return end
	local s={player=player,lastId=0,nextRead=0,nextThrow=0,nextBuy=0,seated=false}
	sessions[player]=s
	local function ready()
		if player.Presence~=Enum.PlayerPresence.Connected or s.p then return end
		s.p=Profiles.open(player.UserId)
		s.garden=Plots.assign(s.p,player.DisplayName)
		local seat=s.garden.PC.Seat
		s.occupant=seat:GetPropertyChangedSignal("Occupant"):Connect(function()
			sync(s)
			local h=seat.Occupant
			PC.seat(s,h~=nil and h.Parent==player.Character,workspace:GetServerTimeNow())
			if h and not s.seated then h.Sit=false end
			reply(s,0)
		end)
		local function spawn(ch)
			if not ch:WaitForChild("HumanoidRootPart",10) or ch~=player.Character then return end
			move(s,"Home")
		end
		s.added=player.CharacterAdded:Connect(spawn)
		if player.Character then task.spawn(spawn,player.Character) end
	end
	s.presence=player:GetPropertyChangedSignal("Presence"):Connect(ready)
	ready()
end

local function launch(s,id)
	local ch=s.player.Character
	local h=ch and ch:FindFirstChildOfClass("Humanoid")
	local root=ch and ch:FindFirstChild("HumanoidRootPart")
	if not h or h.Health<=0 or h.Sit or not root then return end
	local v=root.Position
	if math.abs(v.X)>46 or math.abs(v.Y-7)>7 or math.abs(v.Z)>10 then
		move(s,"Launch") return
	end
	local now=time()
	if now<s.nextThrow then return end
	s.nextThrow=now+3
	local p=s.p
	local test=Testing.state(p)
	local manual=test and test.power~=nil
	local first=not p.flags.first and not manual
	local t=(workspace:GetServerTimeNow()-math.clamp(s.player:GetNetworkPing(),0,.18))%2
	local meter=manual and test.power or (first and 1 or P.power(t))
	local d,z=E.Distance(p.xp,meter,P.MaxZone)
	local luck=E.Luck(p.equippedGpu,p.ownedGpuIds)
	local row=first and {id=1,skin=1,giant=false,rate10=E.Rate10(1,1)} or E.Roll(z,luck,function() return random:NextNumber() end)
	local model=B.models[row.id]
	row.hue=model.hue
	local fresh,sale10=Profiles.award(p,row)
	Plots.render(p)
	reply(s,id,"Flight",{row=row,fresh=fresh,sale10=sale10,first=first,d=d,zone=B.zones[z].name,rarity=model.rarity,
		title=model.name,skin=B.skins[row.skin],perfect=meter==1,power=meter,from=v,luck=luck*B.zones[z].luck,baseLuck=luck,stages=stages})
end

Net.Request.OnServerEvent:Connect(function(player,id,action,a)
	local s=sessions[player]
	if not s or not s.p or type(id)~="number" or id%1~=0 or id<=s.lastId or id>2147483647 then return end
	local now=time()
	if s.busy or now<s.nextRead then return end
	s.lastId,s.nextRead=id,now+.08
	local p=s.p
	sync(s)
	if action=="CatchChip" then
  if PC.claim(s,a,workspace:GetServerTimeNow()) then reply(s,0) end
 elseif action=="StudioTest" then
		local ok,msg=Testing.apply(p,a)
		if ok then Plots.render(p) end
		reply(s,id,"Notice",msg)
	elseif action==P.Snapshot then reply(s,id,nil,nil,true)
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
	elseif action=="Best" then
		Profiles.best(p) Plots.render(p) reply(s,id,"Notice",#p.rows>0 and "Лучшие модели в саду" or "Сначала брось карту")
	elseif action=="Throw" then launch(s,id)
	elseif action=="Home" or action=="Launch" or action=="PC" then
		s.busy=true move(s,action) s.busy=false
	end
end)

Players.PlayerRemoving:Connect(function(player)
	local s=sessions[player] if not s then return end
	sessions[player]=nil
	for _,key in {"added","presence","occupant"} do if s[key] then s[key]:Disconnect() end end
	if s.p then Plots.release(s.p) Profiles.close(player.UserId) end
end)
Players.PlayerAdded:Connect(connect)
for _,player in Players:GetPlayers() do task.spawn(connect,player) end

while task.wait(.5) do
	for _,s in sessions do
		local root=s.player.Character and s.player.Character:FindFirstChild('HumanoidRootPart')
		if s.p and root and (root.Position.Z < -8.2 or root.Position.Y < -3) then move(s,'Launch') end
		if s.p and (s.seated or s.p.savedRate10>0) then
			sync(s)
			reply(s,0)
		end
	end
end
