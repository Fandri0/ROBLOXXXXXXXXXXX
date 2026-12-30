local Shared=game:GetService("ReplicatedStorage")
local player=game:GetService("Players").LocalPlayer
local Catalog=require(script.Parent.RobuxCatalog)
local Prompt=require(script.Parent.RobuxPrompt)
local ShopView=require(script.Parent.ShopView)
local compact=require(script.Parent.Protocol).compact
local preview=Catalog.preview==true
local Market=if preview then nil else game:GetService("MarketplaceService")

-- Do not advertise a value comparison until all four local prices are known.
local cashHours={small=.5,medium=3,large=12,huge=48}
local function isBestValue(items)
	local best,ratio=nil,0
	for _,item in items do
		local key=item.offer.key
		if cashHours[key] then
			if not item.price or item.offSale then return false end
			if cashHours[key]/item.price>ratio then best=key ratio=cashHours[key]/item.price end
		end
	end
	return best=="huge"
end

return function(sheet,send,notice,back,close)
	local items,products={},{}
	for group,offers in {Catalog.passes,Catalog.products} do
		for _,offer in offers do
			local item={offer=offer,isPass=group==1}
			table.insert(items,item)
			if not item.isPass and offer.id>0 then products[offer.id]=item end
		end
	end
	local ui,opened,snapshot,selected
	local prompt=Prompt.new()
	local shop={}
	local function message(value)
		if opened then ui.message(value) else notice(value) end
	end
	local function ownership(item)
		return snapshot and snapshot.passes and snapshot.passes[item.offer.key]
	end
	local function enabled(item)
		local offer=item.offer
		return snapshot~=nil and snapshot.shop~=nil and not item.hidden and offer.enabled==true and type(offer.id)=="number" and offer.id>0
	end
	local function action(item,now)
		local offer=item.offer
		if prompt.active and prompt.active.id==offer.id and prompt.active.isPass==item.isPass then
			return "Checkout…"
		end
		if item.isPass then
			local state=ownership(item)
			if state=="owned" then
				if offer.key=="auto" then return snapshot.autoArrange and "Turn off" or "Turn on","toggle" end
				return "Owned"
			end
			if state=="checking" or item.verifying then return "Checking…" end
			if state~="available" then return "Unavailable" end
		elseif prompt:status(offer.id,now)=="waiting" then return "Pending…" end
		if offer.section=="Cash" and not (snapshot.shop and snapshot.shop.cashReady) then return "Place an AI" end
		if not enabled(item) then return "Unavailable" end
		if item.loading then return "Loading…" end
		if item.offSale then return "Off sale" end
		if not item.price then return "Retry price","retry" end
		return item.price.." R$","purchase"
	end
	local function render()
		if not snapshot then return end
		local now=time()
		local reflow=false
		local best=isBestValue(items)
		local info=snapshot.shop or {}
		local boosts=info.boosts or {}
		for _,item in items do
			local offer=item.offer
			local hidden=offer.random==true and info.allowed~=true
			if item.hidden~=hidden then reflow=true item.hidden=hidden end
			local key=offer.key
			item.readOnly=info.readOnly
			local seconds=boosts[key] or 0
			item.status=nil
			if seconds>0 then
				item.status=string.format("%d:%02d left",math.floor(seconds/60),seconds%60)
			elseif offer.section=="Packs" and (boosts.throws or 0)>0 then
				item.status=boosts.throws.." left"
			elseif offer.section=="Cash" then
				local amount=info.cash and info.cash[key]
				item.amount=if amount and info.cashReady then "$"..compact(amount) else nil
				if key=="huge" then item.bestValue=best and info.cashReady end
			end
			item.text,item.kind=action(item,now)
			item.clickable=item.kind~=nil and not prompt.active
		end
		if opened then ui.refresh(reflow) end
	end
	local function loadPrice(item,retry)
		if not enabled(item) or item.loading or (item.isPass and ownership(item)=="owned") then return end
		if not retry and item.loadedAt and time()-item.loadedAt<60 then return end
		if preview then
			item.price=item.offer.price item.loadedAt=time()
			render()
			return
		end
		item.loading=true render()
		task.spawn(function()
			local kind=if item.isPass then Enum.InfoType.GamePass else Enum.InfoType.Product
			local ok,info=pcall(function()
				return Market:GetProductInfoAsync(item.offer.id,kind)
			end)
			if not ok or type(info)~="table" then info={} end
			local price=info.PriceInRobux
			item.price=if type(price)=="number" and price>0 then price else nil
			item.offSale=info.IsForSale==false
			item.loading=false item.loadedAt=time()
			render()
		end)
	end

	-- This queue displays the server's receipt messages even after leaving Shop.
	local messages={}
	local thanking=false
	local function thank()
		if thanking or not sheet.Parent or not prompt:takeThanks() then return end
		thanking=true
		message(table.remove(messages,1))
		task.delay(2.5,function() thanking=false thank() end)
	end
	local function finish(id,isPass,purchased)
		if not prompt:finish(id,isPass,purchased,time()) then return end
		if isPass and purchased then
			for _,item in items do
				if item.isPass and item.offer.id==id and ownership(item)=="available" then
					item.verifying=true
				end
			end
		elseif purchased then
			task.delay(Prompt.waitSeconds+.1,render)
		end
		render()
		task.defer(thank)
	end
	if not preview then
		local onTip=Market.PromptProductPurchaseFinished:Connect(function(userId,id,purchased)
			if userId==player.UserId then finish(id,false,purchased) end
		end)
		local onPass=Market.PromptGamePassPurchaseFinished:Connect(function(who,id,purchased)
			if who==player then finish(id,true,purchased) end
		end)
		sheet.Destroying:Connect(function() onTip:Disconnect() onPass:Disconnect() end)
	end

	-- Invalidate a displayed distribution if a perk or limited boost changes
	-- while the player is reading it. Never authorize a purchase from stale odds.
	local generation,lastQuery,odds,expires=0,-1,nil,0
	local function signature(p)
		local b=p.shop.boosts
		return table.concat({p.revision,p.equippedGpu,p.luck or 0,p.perks and p.perks.luck or 1,p.passes.luck,p.passes.rainbow,
			(b.potion>0 and 1 or 0),(b.mega>0 and 1 or 0),(b.server>0 and 1 or 0),b.throws},"|")
	end
	local function cancel()
		generation+=1 selected=nil odds=nil
		if opened then ui.details(nil) end
	end
	local function loadOdds(zone)
		local item=selected
		if not item or item.hidden or not item.offer.random then return end
		item.zone=zone item.oddsFailed=false odds=nil
		generation+=1
		local token=generation
		ui.details(item)
		task.delay(math.max(0,lastQuery+.45-time()),function()
			if generation~=token then return end
			lastQuery=time()
			local ok,data=pcall(function()
				return Shared.Net.ShopOdds:InvokeServer(item.offer.key,zone)
			end)
			if generation~=token then return end
			if not ok or not data or not data.rows or #data.rows==0 then
				item.oddsFailed=true
			else
				item.zone=data.zone
				odds=data
				expires=math.huge
				for _,key in {"potion","mega","server"} do
					local seconds=snapshot.shop.boosts[key]
					if seconds>0 then expires=math.min(expires,time()+seconds) end
				end
			end
			ui.details(item,odds)
		end)
	end
	local function checkout(item)
		if not opened or not sheet.Visible or prompt.active or item.hidden then return end
		if item.readOnly then return end
		local _,kind=action(item,time())
		if kind=="retry" then loadPrice(item,true) return end
		if kind=="toggle" then send("AutoArrange",not snapshot.autoArrange) cancel() return end
		if kind~="purchase" then return end
		if item.offer.random then
			if not odds or item~=selected then return end
			if time()>=expires then loadOdds(item.zone) return end
		end
		if not preview and time()-item.loadedAt>60 then
			loadPrice(item,true)
			message("Updating price. Check it before buying.")
			return
		end
		local id=item.offer.id
		if not prompt:begin(id,item.isPass,time(),selected==item and item.delayed) then return end
		cancel() render()
		if preview then
			send("RobuxTest",item.offer.key)
			finish(id,item.isPass,true)
			return
		end
		local ok=pcall(function()
			if item.isPass then Market:PromptGamePassPurchase(player,id)
			else Market:PromptProductPurchase(player,id) end
		end)
		if not ok then
			finish(id,item.isPass,false)
			message("Roblox checkout is unavailable. Try again.")
		end
	end
	local function choose(item,details)
		if not opened or not sheet.Visible or selected or prompt.active or item.hidden then return end
		local _,kind=action(item,time())
		if not details and kind~="purchase" then checkout(item) return end
		item.delayed=not item.isPass and prompt:status(item.offer.id,time())=="delayed"
		if preview or details or item.delayed or item.offer.random then
			selected=item
			if item.offer.random then loadOdds() else ui.details(item) end
		else checkout(item) end
	end

	ui=ShopView(sheet,items,preview,{
		choose=choose,visible=loadPrice,cancel=cancel,zone=loadOdds,
		confirm=function() if selected then checkout(selected) end end,
		back=back,close=function()
			shop.hide()
			if close then close() else back() end
		end,
	})
	function shop.open()
		if opened or not snapshot then return end
		if preview then
			for _,item in items do item.price=item.offer.price item.loadedAt=time() end
		end
		render()
		opened=true ui.open()
	end
	function shop.hide()
		if not opened then return end
		opened=false cancel() ui.hide()
	end
	function shop.refresh(p)
		local changed=selected and selected.offer.random and snapshot and signature(snapshot)~=signature(p)
		snapshot=p
		for _,item in items do
			if item.verifying and ownership(item)~="available" then item.verifying=nil end
		end
		render()
		if selected and selected.hidden then cancel()
		elseif changed then loadOdds(selected.zone) end
	end
	function shop.donation(data)
		if prompt:receipt(data.productId,data.purchaseId) then
			local item=products[data.productId]
			local text=if item and item.offer.section=="Support" then "❤️ Спасибо за поддержку Grow AI!"
				else data.message or "Purchase confirmed"
			table.insert(messages,text)
			render()
			task.defer(thank)
		end
	end
	sheet:GetPropertyChangedSignal("Visible"):Connect(function()
		if not sheet.Visible then shop.hide() end
	end)
	return shop
end
