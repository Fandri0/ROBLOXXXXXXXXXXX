-- Studio Edit command, not a runtime Script. Runs in a disposable local session.
local Run=game:GetService("RunService")
assert(Run:IsStudio() and not Run:IsRunning(),"Run from Studio Edit")
assert(game.ReplicatedStorage:GetAttribute("RobuxPreview")~=false,"Enable Studio preview")
local driver=Instance.new("Script")
driver.Name="RobuxLocalIntegration"
local client=Instance.new("LocalScript")
client.Name="ObserveShop"
client.Source=[=[
if not game:GetService("RunService"):IsStudio() then return end
local me=game.Players.LocalPlayer
local shared=game:GetService("ReplicatedStorage")
local net=shared:WaitForChild("Net")
local probe=shared:WaitForChild("RobuxTestProbe")
local count=0
local function request(id,action,argument)
	net.Request:FireServer(id,action,argument)
	task.wait(.35)
end
net.Reply.OnClientEvent:Connect(function(id,p,event)
	if event=="Donation" then count+=1 end
end)
probe.OnClientEvent:Connect(function(mode,owner)
	if mode=="buy" then
		request(50000,"Snapshot")
		for i,key in {"vip","auto","double","tip50","tip50"} do request(50000+i,"RobuxTest",key) end
		request(50006,"Launch")
		task.wait(.8)
		request(50007,"Throw",{})
	elseif mode=="report" then
		local player=game.Players:GetPlayerByUserId(owner)
		probe:FireServer("report",count,player and player.Character and player.Character:FindFirstChild("GrowVIP",true)~=nil)
	end
end)
probe:FireServer("ready")
]=]
client.Parent=driver
driver.Source=[=[
if not game:GetService("RunService"):IsStudio() then return end
local test=game:GetService("StudioTestService")
if test:GetTestArgs()~="GrowAI-Robux" then return end
local Players=game:GetService("Players")
local function waitFor(fn,seconds)
	local deadline=time()+seconds
	repeat
		if fn() then return true end
		task.wait(.1)
	until time()>deadline
	return false
end
local function check()
	local Profiles=require(game.ServerScriptService.Profiles)
	local Money=require(game.ReplicatedStorage.Money)
	assert(require(game.ReplicatedStorage.RobuxCatalog).preview)
	assert(waitFor(function()
		local users=Players:GetPlayers()
		if #users~=2 then return false end
		for _,p in users do
			if not p.Character or not p.Character:GetAttribute("AtGarden") or not p:FindFirstChildOfClass("PlayerGui") then return false end
		end
		return true
	end,55),"garden spawn")
	local users=Players:GetPlayers()
	local a,b=users[1],users[2]
	local buyer,other=Profiles.get(a.UserId),Profiles.get(b.UserId)
	local probe=Instance.new("RemoteEvent")
	probe.Name="RobuxTestProbe"
	local ready,reports={},{}
	probe.OnServerEvent:Connect(function(player,mode,count,vip)
		if mode=="ready" then ready[player]=true
		elseif mode=="report" then reports[player]={tips=count,vip=vip} end
	end)
	probe.Parent=game.ReplicatedStorage
	for _,p in users do script.ObserveShop:Clone().Parent=p.PlayerGui end
	assert(waitFor(function() return ready[a] and ready[b] end,20),"clients ready")
	probe:FireClient(a,"buy")
	assert(waitFor(function() return next(buyer.slots) and buyer.passes.double=="owned" end,18),"automatic first placement")
	assert(Money.compare(Profiles.incomeRate(buyer),Money.mul(buyer.savedRate,2.5))==0,"double rate with VIP")
	assert(next(other.slots)==nil and other.passes.vip=="available" and other.passes.double=="available" and other.passes.auto=="available","unrelated player")
	assert(not b.Character:FindFirstChild("GrowVIP",true),"VIP leak")
	probe:FireAllClients("report",a.UserId)
	assert(waitFor(function() return reports[a] and reports[b] end,12),"client reports")
	assert(reports[a].tips==2 and reports[b].tips==0,"tip visibility")
	assert(reports[a].vip and reports[b].vip,"VIP replication")
	local old=a.Character
	a:LoadCharacterAsync()
	assert(waitFor(function() return a.Character and a.Character~=old and a.Character:FindFirstChild("GrowVIP",true) end,15),"VIP respawn")
	return {buyer=reports[a],other=reports[b],firstPlacement=true,doubleIncome=true,respawn=true}
end
local ok,result=pcall(check)
test:EndTest(game.HttpService:JSONEncode({ok=ok,result=result}))
]=]
driver.Parent=game.ServerScriptService
local ok,result=pcall(function()
	return game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(2,"GrowAI-Robux")
end)
driver:Destroy()
assert(ok,result)
return result
