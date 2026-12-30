-- Only Roblox ownership and committed receipts can authorize live purchases.
local Market=game:GetService("MarketplaceService")
local Http=game:GetService("HttpService")
local Players=game:GetService("Players")
local studio=game:GetService("RunService"):IsStudio()
local Decision=Enum.ProductPurchaseDecision
local Benefits=require(script.Parent.ShopBenefits)
local Profiles=require(script.Parent.Profiles)
local Store=require(script.Parent.ProfileStore)
local Odds=require(script.Parent.ShopOdds)
local Service={}

local function vip(character)
	local head=character:FindFirstChild("Head") or character:WaitForChild("Head",8)
	if not head or not character.Parent or head:FindFirstChild("GrowVIP") then return end
	local tag=Instance.new("BillboardGui")
	tag.Name="GrowVIP"
	tag.Size=UDim2.fromOffset(80,29)
	tag.StudsOffsetWorldSpace=Vector3.new(0,3.35,0)
	tag.MaxDistance=70
	tag.LightInfluence=0
	tag.AlwaysOnTop=false
	local label=Instance.new("TextLabel")
	label.Size=UDim2.fromScale(1,1)
	label.BackgroundColor3=Color3.fromRGB(62,34,88)
	label.BackgroundTransparency=.08
	label.Text="✦ VIP ✦"
	label.Font=Enum.Font.GothamBlack
	label.TextSize=17
	label.TextColor3=Color3.fromRGB(255,244,154)
	label.Parent=tag
	local round=Instance.new("UICorner")
	round.CornerRadius=UDim.new(1,0)
	round.Parent=label
	local edge=Instance.new("UIStroke")
	edge.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
	edge.Thickness=2
	edge.Color=Color3.fromRGB(255,197,58)
	edge.Parent=label
	for i=1,2 do
		local glow=Instance.new("Frame")
		glow.Size=UDim2.new(1,8*i,1,8*i)
		glow.Position=UDim2.fromOffset(-4*i,-4*i)
		glow.BackgroundColor3=edge.Color
		glow.BackgroundTransparency=.87+.04*i
		glow.ZIndex=0
		round:Clone().Parent=glow
		glow.Parent=tag
	end
	tag.Parent=head
end

-- Pure boundary for retry tests. Returning nil from the transform leaves a
-- previously recorded receipt untouched, including on cross-server retries.
function Service.record(store,receipt)
	local duplicate=false
	local ok,record=pcall(function()
		return store:UpdateAsync(receipt.PurchaseId,function(old)
			duplicate=false
			if old~=nil then
				duplicate=old.player==receipt.PlayerId and old.product==receipt.ProductId
				return nil
			end
			return {player=receipt.PlayerId,product=receipt.ProductId,spent=receipt.CurrencySpent},
				if receipt.PlayerId>0 then {receipt.PlayerId} else {}
		end)
	end)
	if not ok then return false,false end
	if duplicate then return true,false end
	local saved=type(record)=="table" and record.player==receipt.PlayerId and record.product==receipt.ProductId
	return saved,saved
end

function Service.receipt(receipt,products,store,ready,notify)
	local pending=Decision.NotProcessedYet
	if type(receipt)~="table" or type(receipt.PurchaseId)~="string" or #receipt.PurchaseId==0
		or type(receipt.PlayerId)~="number" or not products[receipt.ProductId] then
		return pending,"unknown product or invalid receipt"
	end
	local s=ready(receipt.PlayerId)
	if not s or s.player.UserId~=receipt.PlayerId then return pending,"player unavailable" end
	local saved,fresh=Service.record(store,receipt)
	if not saved then return pending,"receipt not saved" end
	if fresh then
		local ok=pcall(notify,s,{productId=receipt.ProductId,purchaseId=receipt.PurchaseId})
		if not ok then warn("Grow AI: could not deliver tip notification") end
	end
	return Decision.PurchaseGranted
end

function Service.toggle(p,enabled)
	if p.passes.auto~="owned" or type(enabled)~="boolean" then return false end
	p.progress.autoArrangeOff=if enabled then nil else 1
	return true
end

-- A purchase signal can arrive while a join lookup is still yielding.
-- Only the newest lookup in this session may change access.
function Service.verify(s,offer,purchased,lookup,active,apply,wait)
	local key=offer.key
	if s.p.passes[key]=="owned" then return end
	local token={}
	s.passChecks[key]=token
	local function current()
		return active(s) and s.passChecks[key]==token
	end
	if not current() then return end
	apply(s,key,"checking")
	local delay=1
	while current() do
		local ok,answer=pcall(lookup,s.player,offer.id)
		if not current() then return end
		if ok and type(answer)=="table" and type(answer.Owned)=="boolean" then
			if answer.Owned then apply(s,key,"owned") return end
			if not purchased then apply(s,key,offer.enabled and "available" or "unavailable") return end
		end
		if delay==4 then warn("Grow AI: still checking pass",offer.id) end
		wait(delay)
		delay=math.min(60,delay*2)
	end
end

-- The exclusive profile lease covers both the benefit and its purchase ID.
-- An ambiguous save can be retried in this session without granting again.
function Service.fulfill(s,receipt,offer,save)
	local pending=Decision.NotProcessedYet
	local id=receipt.PurchaseId
	if type(id)~="string" or id=="" or receipt.PlayerId~=s.p.userId
		or receipt.ProductId~=offer.id or not offer.id or offer.id<=0 then
		return pending,"invalid receipt"
	end
	local p=s.p
	local prior=p.purchases[id]
	if prior and prior~=offer.id then return pending,"receipt conflict" end
	if prior and not s.uncommitted[id] then return Decision.PurchaseGranted end
	if not prior then
		if offer.random and not p.shopAllowed then return pending,"eligibility unavailable" end
		if not Benefits.grant(p,offer.key) then return pending,"unknown reward" end
		p.purchases[id]=offer.id
		s.uncommitted[id]=true
	end
	local ok,why=save(p,false)
	if not ok then return pending,why or "save failed" end
	s.uncommitted[id]=nil
	return Decision.PurchaseGranted,nil,true
end

-- Studio artists can review prices and odds with the original profile schema.
-- This copy is read-only and can never enter the receipt or saving paths.
local function displayProfile(p)
	if p.shopBoosts or not studio or not require(game.ReplicatedStorage.RobuxCatalog).preview then return p end
	local view=table.clone(p)
	view.shopAllowed=game.ReplicatedStorage:GetAttribute("RobuxRestricted")~=true
	view.shopBoosts=Benefits.boosts()
	return table.freeze(view)
end
function Service.previewCards(p,snap)
	if snap.shop then return end
	local view=displayProfile(p)
	if view==p then return end
	snap.shop=Benefits.snapshot(view)
	snap.shop.readOnly=true
	for _,offer in require(game.ReplicatedStorage.RobuxCatalog).passes do
		snap.passes[offer.key]="available"
	end
end

function Service.start(catalog,sessions,sync,render,reply)
	local passes,products={},{}
	for _,offer in catalog.passes do
		if offer.id>0 then passes[offer.id]=offer end
	end
	for _,offer in catalog.products do
		if offer.id>0 then products[offer.id]=offer end
	end
	local preview=studio and catalog.preview
	local function active(s) return sessions[s.player]==s and s.p~=nil and s.p.purchases~=nil and Store.valid(s.p) end
	local function activate(s)
		local b=s.p.shopBoosts
		if b.serverPending<=0 or not s.p.shopAllowed then return end
		Benefits.activateServer(b.serverPending)
		b.serverPending=0
		s.nextSave=time()
		for _,other in sessions do
			if other.p and other.p.shopAllowed and other.clientReady then reply(other,0) end
		end
	end
	local function policy(s)
		local delay=1
		while active(s) do
			local ok,info=pcall(function()
				return game:GetService("PolicyService"):GetPolicyInfoForPlayerAsync(s.player)
			end)
			if not active(s) then return end
			if ok and type(info)=="table" and type(info.ArePaidRandomItemsRestricted)=="boolean" then
				sync(s)
				s.p.shopAllowed=not info.ArePaidRandomItemsRestricted
				s.policyReady=true
				activate(s)
				reply(s,0)
				return
			end
			task.wait(delay)
			delay=math.min(60,delay*2)
		end
	end
	local net=game.ReplicatedStorage:WaitForChild("Net")
	local remote=net:FindFirstChild("ShopOdds") or Instance.new("RemoteFunction")
	remote.Name="ShopOdds"
	remote.OnServerInvoke=function(player,key,zone)
		local s=sessions[player]
		if not s or not s.p or not Store.valid(s.p) or type(key)~="string"
			or time()<(s.nextOdds or 0) then return nil end
		local offer=catalog.byKey[key]
		if not offer or not offer.random or not offer.enabled then return nil end
		s.nextOdds=time()+.2
		if active(s) then sync(s) end
		return Odds.describe(displayProfile(s.p),offer,zone)
	end
	remote.Parent=net
	local function apply(s,key,state)
		if s.p.passes[key]==state then return end
		if state=="owned" then sync(s) end
		s.p.passes[key]=state
		if state=="owned" then
			if key=="vip" and s.player.Character then task.spawn(vip,s.player.Character) end
			if key=="garden" then Profiles.reconcileGarden(s.p) end
			if key=="double" or key=="vip" or key=="garden" then
				render(s.p)
				s.nextSave=math.min(s.nextSave,time()+3)
			end
		end
		reply(s,0,if key=="garden" and state=="owned" then "GardenPass" else nil)
	end
	local function lookup(player,id)
		return Market:GetPassOwnershipAsync(player,id)
	end
	local api={}
	function api.join(s)
		-- Never prompt or issue a reward on servers still running old profile code.
		if not s.p.purchases or not s.p.shopBoosts then
			for _,offer in catalog.passes do s.p.passes[offer.key]="unavailable" end
			return
		end
		s.passChecks={}
		s.uncommitted={}
		if preview then
			s.p.shopAllowed=game.ReplicatedStorage:GetAttribute("RobuxRestricted")~=true
			s.policyReady=true
			activate(s)
		else
			task.spawn(policy,s)
		end
		for _,offer in catalog.passes do
			if offer.id<=0 then s.p.passes[offer.key]="unavailable"
			elseif preview then s.p.passes[offer.key]="available"
			else task.spawn(Service.verify,s,offer,false,lookup,active,apply,task.wait) end
		end
	end
	function api.character(s,ch)
		if s.p.passes.vip=="owned" then task.spawn(vip,ch) end
	end

	-- Studio never touches the production receipt store, even with API access.
	local store
	if studio then
		local memory={}
		store={UpdateAsync=function(_,id,transform)
			local record=transform(memory[id])
			if record then memory[id]=record end
			return record
		end}
	else
		store=game:GetService("DataStoreService"):GetDataStore("GrowAI_Tips_v1")
	end
	local function ready(id)
		local player=Players:GetPlayerByUserId(id)
		if not player then return nil end
		local deadline=time()+30
		repeat
			local s=sessions[player]
			if s and s.clientReady and active(s) then return s end
			task.wait(.2)
		until not player.Parent or time()>=deadline
		return nil
	end
	local function notify(s,data)
		if active(s) then reply(s,0,"Donation",data) end
	end
	local function persist(p)
		local deadline=time()+15
		repeat
			local ok,why=Store.save(p,false)
			if ok or why~="busy" then return ok,why end
			task.wait(.25)
		until time()>=deadline
		return false,"busy"
	end
	local function checkout(s,receipt,offer)
		sync(s)
		local decision,why,fresh=Service.fulfill(s,receipt,offer,persist)
		if fresh and active(s) then
			if offer.key=="server" then activate(s) end
			if offer.key=="money" then render(s.p) end
			notify(s,{productId=offer.id,purchaseId=receipt.PurchaseId,message=offer.name.." received!"})
		end
		return decision,why
	end
	local function route(receipt)
		local offer=products[receipt.ProductId]
		if not offer then return Decision.NotProcessedYet,"unknown product" end
		if offer.section=="Support" then return Service.receipt(receipt,products,store,ready,notify) end
		local s=ready(receipt.PlayerId)
		if not s then return Decision.NotProcessedYet,"player unavailable" end
		local deadline=time()+15
		while offer.random and not s.policyReady and active(s) and time()<deadline do task.wait(.2) end
		while s.checkout and active(s) do task.wait(.1) end
		if not active(s) then return Decision.NotProcessedYet,"session ended" end
		s.checkout=true
		local ok,decision,why=pcall(checkout,s,receipt,offer)
		s.checkout=nil
		if not ok then return Decision.NotProcessedYet,decision end
		return decision,why
	end
	local function process(receipt)
		local decision,why=route(receipt)
		if why then warn("Grow AI: pending purchase",receipt.ProductId,why) end
		return decision
	end
	if preview then
		-- No test remote is accepted by published servers.
		function api.test(s,key)
			if not active(s) or not studio or not s.clientReady then return end
			local selected=catalog.byKey[key]
			if not selected or (selected.random and not s.p.shopAllowed)
				or (selected.section=="Cash" and s.p.savedRate.m<=0) then return end
			for _,offer in passes do
				if offer.key==key then apply(s,key,"owned") return end
			end
			for id,offer in products do
				if offer.key==key then
					process({PlayerId=s.player.UserId,ProductId=id,PurchaseId=Http:GenerateGUID(false)})
					return
				end
			end
		end
	else
		Market.PromptGamePassPurchaseFinished:Connect(function(player,id,bought)
			local s=sessions[player]
			if bought and s and s.passChecks and passes[id] then
				Service.verify(s,passes[id],true,lookup,active,apply,task.wait)
			end
		end)
		Market.ProcessReceipt=process
	end
	return api
end

return table.freeze(Service)
