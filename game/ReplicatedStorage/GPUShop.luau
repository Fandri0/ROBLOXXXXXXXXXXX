local motionSettings=require(game:GetService("ReplicatedStorage"):WaitForChild("MotionSettings"))
-- All prices, ownership, base luck and example odds come from the server.
local display = require(script.Parent.DisplayNames)
local compact = require(script.Parent.Protocol).compact
local art = require(script.Parent.GPUArt)
local offersFor = require(script.Parent.GPUOffers)
local W = require(script.Parent.ClubWidgets)
local U,V,C = UDim2.fromOffset,Vector3.new,Color3.fromHex

local function preview(parent,card,x,y,w,h,still)
	local view,camera=W.viewport(parent,"Card",x,y,w,h)
	local model=art.build(card)
	model:PivotTo(CFrame.identity)
	model.Parent=view
	local spin=not still and art.rotor(model)
	local target=V(0,-.09,.32)
	local radius=math.max(3.7,6.1*h/w)/.51
	local function step(t)
		local yaw=.24+.21*math.sin(t*1.25)
		camera.CFrame=CFrame.lookAt(target+V(math.sin(yaw),.14,math.cos(yaw))*radius,target)*CFrame.Angles(0,0,-.075)
		if spin then spin(t*5) end
	end
	step(0)
	return {view=view,step=step}
end

local function duration(seconds)
	if seconds<60 then return seconds.."s" end
	if seconds<600 then return string.format("%dm %02ds",math.floor(seconds/60),seconds%60) end
	if seconds<3600 then return math.ceil(seconds/60).."m" end
	if seconds<86400 then return math.ceil(seconds/3600).."h" end
	return compact(math.ceil(seconds/86400)).."d"
end

return function(sheet,send,back,launch)
	local panel=W.box(sheet,"GpuShop",10,54,406,268)
	panel.Visible=false
	local balance=W.wallet(panel,"Balance",205,-50,149,25,20)
	local income=W.label(panel,"GardenIncome",205,-25,149,18,"",W.soft,13,"right",true)

	local rowHeight=49
	local pageHeight=rowHeight*4
	W.card(panel,"Shelf",0,0,195,208)
	local pages=W.scroll(panel,"Catalog",0,6,192,pageHeight,0)
	local feature=W.box(panel,"Spotlight",0,216,195,52,"E7DFFF",15,true)
	local star=W.label(feature,"NameTag",84,4,105,24,"",W.ink,17)
	local boost=W.label(feature,"Luck",84,26,105,20,"","59469C",15)

	W.card(panel,"Details",203,0,203,268)
	local stage=W.box(panel,"Stage",211,8,187,74,"E1F7EE",12)
	local name=W.label(panel,"NameTag",211,84,187,23,"",W.ink,18)
	local luck=W.label(panel,"Luck",211,107,187,19,"",W.mint,16)
	local odds=W.label(panel,"RareOdds",211,126,187,18,"",W.soft,13,nil,true)
	local note=W.label(panel,"Hint",211,146,187,18,"",W.gold,14)
	local track=W.box(panel,"Progress",214,167,181,5,"DCE6F2",3)
	local fill=W.box(track,"Saved",0,0,0,5,"FFD660",3)
	local action=W.button(panel,"Purchase",211,179,187,39,"","green",nil,17)
	local caption=action.Caption
	local nextStep=W.label(action,"RainbowStep",4,21,179,16,"Then equip Rainbow",W.soft,12)
	W.button(panel,"Back",211,225,89,35,"Shop","blue",back,16)
	W.button(panel,"Launch",308,225,90,35,"Throw","gold",launch,16)
	local state,selected,hero,teaser,offers
	local entries={}
	local api={}

	-- Only the visible catalog rows need static miniatures. The selected card
	-- and Black Hole are the only two models animated each frame.
	local function thumbnails()
		if not panel.Visible then return end
		local height=pages.AbsoluteWindowSize.Y
		if height<=0 then return end
		local top=pages.CanvasPosition.Y*pageHeight/height
		for i,row in entries do
			local y=(i-1)*rowHeight-top
			if y>-rowHeight and y<pageHeight then
				if not row.image then
					row.image=preview(row.button,state.gpus[i],3,1,55,41,true).view
				end
			elseif row.image then
				row.image:Destroy()
				row.image=nil
			end
		end
	end
	pages:GetPropertyChangedSignal("CanvasPosition"):Connect(thumbnails)
	-- Absolute canvas coordinates change when the device rotates. Use the
	-- selected row's index to restore its place once the new bounds settle.
	local function scrollToSelection()
		if not panel.Visible or not selected then return end
		local h=pages.AbsoluteWindowSize.Y
		local maxY=math.max(0,pages.AbsoluteCanvasSize.Y-h)
		pages.CanvasPosition=Vector2.new(0,math.clamp((selected-2)*rowHeight*h/pageHeight,0,maxY))
		thumbnails()
	end
	pages:GetPropertyChangedSignal("AbsoluteWindowSize"):Connect(function()
		task.defer(scrollToSelection)
	end)
	local function setPreview(id,jump)
		selected=id
		if jump then
			scrollToSelection()
			task.defer(scrollToSelection)
		end
		if hero then hero.view:Destroy() end
		local card=state.gpus[id]
		hero=preview(stage,card,0,0,187,74)
		local main=art.colors(card)
		stage.BackgroundColor3=main:Lerp(C(W.white),.81)
	end

	local function selectCard(id,jump)
		setPreview(id,jump)
		api.refresh(state)
	end

	local function build(p)
		for i,card in ipairs(p.gpus) do
			local row=W.box(pages,"GPU"..i,6,(i-1)*rowHeight+3,178,rowHeight-6,"EFF4FA",11,true)
			W.edge(row,W.ink,2.1)
			W.label(row,"Series",61,2,110,21,display(card.name),W.ink,16,"left")
			local multiplier=W.label(row,"Luck",125,22,46,18,"","385994",14,"right")
			local status=W.label(row,"Price",61,22,63,18,"",W.gold,14,"left")
			entries[i]={button=row,status=status,multiplier=multiplier}
			row.Activated:Connect(function() selectCard(i,false) end)
		end
		pages.CanvasSize=U(0,#entries*rowHeight)
		local rare=p.gpus[14]
		star.Text=display(rare.name)
		boost.Text="×"..rare.luck.." Luck   ›"
		teaser=preview(feature,rare,4,0,80,52)
		feature.Activated:Connect(function() selectCard(14,true) end)
	end

	-- Payouts leave the selection alone. Only a confirmed purchase that
	-- strengthened Rainbow takes the player to its free Equip button.
	function api.refresh(p)
		state=p
		local previous=offers and offers[selected]
		offers=offersFor(p)
		if previous and previous.rainbowLuck and selected==p.equippedGpu then
			setPreview(15,true)
		end
		balance.Text="$"..compact(p.coins)
		income.Text="Garden +$"..compact(p.rate).."/s"
		for i,row in entries do
			local card,offer=p.gpus[i],offers[i]
			row.button.BackgroundColor3=C(i==selected and "D8E9FC" or "EFF4FA")
			row.button.Edge.Enabled=i==selected
			row.multiplier.Text="×"..offer.luck
			row.status.Text=if offer.active then "Equipped" elseif offer.owned then "Owned"
				elseif offer.reward then "Reward" else "$"..compact(card.price)
			row.status.TextColor3=C(offer.owned and W.mint or offer.reward and "59469C"
				or offer.action and W.mint or W.gold)
		end
		local card,offer=p.gpus[selected],offers[selected]
		local boostsRainbow=offer.rainbowLuck~=nil
		local current=offers[boostsRainbow and 15 or p.equippedGpu]
		local targetChance=offer.rainbowRareChance or offer.rareChance
		nextStep.Visible=boostsRainbow
		caption.Size=U(179,boostsRainbow and 22 or 39)
		if boostsRainbow then
			name.Text=display(card.name).."   ×"..offer.luck
			luck.Text="Rainbow  ×"..current.luck.." → ×"..offer.rainbowLuck
		else
			name.Text=display(card.series).."    "..display(card.name)
			luck.Text="Luck   ×"..current.luck..(offer.active and "" or "  →  ×"..offer.luck)
		end
		if current.rareChance and targetChance then
			if p.count==0 and not boostsRainbow then
				odds.Text=string.format("After tutorial    Z1 Rare+ %.2f%%",offer.rareChance*100)
			elseif offer.active then
				odds.Text=string.format("Zone 1 Rare+   %.2f%% avg",offer.rareChance*100)
			else
				odds.Text=string.format("Z1 Rare+ avg   %.2f%% → %.2f%%",current.rareChance*100,targetChance*100)
			end
		else
			odds.Text="Luck improves rare AI odds"
		end
		track.Visible=not offer.owned
		fill.Visible=offer.progress>0
		fill.Size=UDim2.fromScale(offer.progress,1)
		fill.BackgroundColor3=C(offer.action and "54D9A6" or offer.reward and "B49AE8" or "FFBD50")
		if offer.owned then
			note.Text=offer.reward and "1.5× your best standard GPU" or "Returns after every throw"
			caption.Text=offer.active and "Equipped" or offer.reward and "Equip Rainbow" or "Equip"
		elseif offer.reward then
			note.Text=offer.action and "All rarities found!" or "Discover all AI rarities"
			caption.Text=offer.action and "Claim reward" or (p.rarityCount or 0).." / 12 rarities"
		else
			if offer.action and boostsRainbow then
				note.Text=display(card.name).." equips first"
			elseif offer.action then
				note.Text=offer.luck<p.luck and "Lower luck than equipped" or "Keep it after every throw"
			elseif offer.seconds then
				local eta=if offer.seconds<=365*86400 then "    ~"..duration(offer.seconds) else ""
				note.Text="$"..compact(offer.missing).." left"..eta
			else
				note.Text="Place an AI to earn coins"
			end
			caption.Text=(offer.action and "Buy & equip   $" or "Price   $")..compact(card.price)
		end
		local enabled=offer.action~=nil
		action.Interactable=enabled
		W.tint(action,enabled and "green" or "dim")
		nextStep.TextColor3=caption.TextColor3
	end

	local nextTap=0
	action.Activated:Connect(function()
		if not panel.Visible or time()<nextTap then return end
		local verb=offers[selected].action
		if not verb then return end
		nextTap=time()+.45
		send(verb,{id=selected,revision=state.revision})
	end)
	function api.open(p)
		state=p
		if not teaser then build(p) end
		panel.Visible=true
		local _,recommended=offersFor(p)
		selectCard(recommended,true)
	end
	function api.hide()
		panel.Visible=false
	end
	function api.step(t)
		if not panel.Visible or motionSettings.limited() then return end
		hero.step(t)
		teaser.step(t)
	end
	return api
end
