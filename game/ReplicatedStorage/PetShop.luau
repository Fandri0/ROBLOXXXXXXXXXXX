local motionSettings=require(game:GetService("ReplicatedStorage"):WaitForChild("MotionSettings"))
-- All seven pets are selectable without scrolling. Landscape uses one rail,
-- portrait moves the details below the animal and splits the rail into 4 + 3.
local W = require(script.Parent.ClubWidgets)
local Run = game:GetService("RunService")
local art = require(script.Parent.PetArt)
local catalog = require(script.Parent.PetCatalog)
local club = require(script.Parent.ClubCatalog)
local compact = require(script.Parent.Protocol).compact
local Money = require(script.Parent.Money)
local U, C, V = UDim2.fromOffset, Color3.fromHex, Vector3.new

local function preview(parent, id, hero, form)
	local view, camera = W.viewport(parent,"Preview",0,0,1,1)
	view.Position = U(3,hero and 39 or 1)
	view.Size = UDim2.new(1,-6,1,hero and -44 or -22)
	local model, pose = art.build(id,form)
	model.Parent = view
	local function step(t, spin)
		local size = view.AbsoluteSize
		local aspect = if hero then math.max(1, size.X / math.max(1,size.Y)) else 1.1
		local distance, center = art.portrait(id,form,aspect)
		-- Let tails swing through the foreground during the tap-to-spin turn.
		distance *= 1 + .22*math.sin(spin*.5)
		local yaw = if hero then .18+.32*math.sin(1.21*t)+spin else .21
		local focus = V(0,center-.053*math.sin(3*t),0)
		camera.CFrame = CFrame.lookAt(focus + V(math.sin(yaw),.139,math.cos(yaw))*distance,focus)
		pose(CFrame.identity,t)
	end
	step(0,0)
	return {view=view, step=step}
end

return function(gui, send, close, openCare)
	local backdrop = W.backdrop(gui,"PetShopBackdrop")
	local root = W.box(gui,"PetShop",0,0,1,1)
	root.Visible, root.Active, root.ZIndex = false, true, 9
	root.Size = UDim2.fromScale(1,1)
	local panel = W.window(root,"Window",716,396)
	local scale = W.new("UIScale",panel,{})
	local header = W.box(panel,"Header",0,0,716,58)
	local bunny = W.icon(header,11,18,12,34,34)
	local title = W.label(header,"Title",60,0,120,58,"Pet Shop",W.ink,30,"left")
	local count = W.label(header,"Collection",184,0,134,58,"",W.soft,16,"left",true)
	local balance = W.wallet(header,"Balance",470,9,176,40,20)
	local exit = W.close(header,658,9,close)

	local stage = W.box(panel,"Showcase",18,148,342,230,W.white,16,true)
	stage.AutoButtonColor = false
	W.edge(stage,"BCCDE2",1,.53)
	for i, point in {{.12,.34,7},{.21,.73,4},{.8,.29,5},{.89,.57,8},{.76,.83,4},{.1,.85,5}} do
		local star = W.box(stage,"Star"..i,0,0,point[3],point[3],W.white,1)
		star.Position, star.Rotation = UDim2.fromScale(point[1],point[2]),45
	end
	local name = W.label(stage,"NameTag",14,8,226,32,"",W.ink,22,"left")
	local turn = W.box(stage,"Turn",0,0,66,33,"A1DEFF",14)
	turn.Position = UDim2.new(1,-77,0,8)
	W.label(turn,"Caption",0,0,66,33,"Turn","194975",15)

	local details = W.card(panel,"Details",372,148,326,230)
	local power = W.label(details,"Power",14,9,192,27,"",W.ink,20,"left")
	local formLabel = W.pill(details,"Form",209,10,104,25,"",W.ink)
	local effect = W.label(details,"Effect",14,36,298,23,"",W.soft,15,"left",true)
	local training = W.box(details,"Training",12,65,302,38,"E1F7EE",12)
	W.icon(training,19,10,6,26,26)
	W.label(training,"Label",44,0,128,38,"Training bonus",W.ink,16,"left")
	local bonus = W.label(training,"TrainingBonus",179,0,111,38,"",W.mint,18,"right")
	local note = W.label(details,"Status",10,106,306,23,"",W.soft,14,nil,true)
	local state, selected, hero, animation
	local care = W.button(details,"Care",12,132,302,39,"","purple",function()
		if openCare and selected then openCare(selected) end
	end,16)
	local action = W.button(details,"Purchase",12,178,302,41,"","dim",nil,19)
	local caption = action.Caption
	local tiles, api = {}, {}
	local spinAt, nextTap = nil, 0
	local function layout()
		local size = gui.AbsoluteSize
		local tall = size.X < size.Y*1.11
		local w,h = tall and 350 or 716, tall and 664 or 396
		scale.Scale = math.max(.02,math.min(1.19,(size.X-26)/w,(size.Y-20)/h))
		panel.Size = U(w,h)
		header.Size = U(w,58)
		bunny.Position = U(tall and 12 or 18,12)
		local closeX = w-(tall and 52 or 58)
		local walletWidth = tall and 114 or 176
		W.place(balance,closeX-walletWidth-12,9,walletWidth,40)
		exit.Position = U(closeX,9)
		if tall then
			W.place(title,53,4,112,30)
			W.place(count,53,33,112,19)
			W.place(stage,12,228,326,184)
			details.Position = U(12,422)
		else
			W.place(title,60,0,120,58)
			W.place(count,184,0,134,58)
			W.place(stage,18,148,342,230)
			details.Position = U(372,148)
		end
		local span = tall and 326 or 680
		local columns = tall and 4 or #catalog
		local width = (span+8)/columns-8
		for i, tile in ipairs(tiles) do
			local second = i > columns
			local slot = second and i-columns-1+.5 or i-1
			W.place(tile.button,(w-span)/2+slot*(width+8),second and 142 or 58,width,tall and 76 or 78)
		end
		if hero then hero.step(0,0) end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)

	local function owns(id)
		return bit32.btest(state.pets.mask, 2^(id-1))
	end
	local function growth(id)
		return club.growth(state.club and state.club.journal.levels[id] or 0)
	end
	local function away(id)
		local trip=state.club and state.club.journal.trip
		return trip and trip.id==id
	end

	local lastMessage,messageUntil
	function api.status(message)
		lastMessage=message
		messageUntil=time()+2
		note.Text=message
		task.delay(2.1,function()
			if root.Visible and lastMessage and time()>=messageUntil then
				lastMessage=nil api.refresh(state)
			end
		end)
	end
	function api.refresh(info)
		if not root.Visible then return end
		state = info
		local active = info.pets.equipped
		local collected = 0
		for i, tile in ipairs(tiles) do
			local owned = owns(i)
			if owned then collected += 1 end
			tile.price.Text = if away(i) then "On trip" elseif active == i then "Active" elseif owned then "Lv "..growth(i) else "$"..compact(catalog[i].price)
			tile.price.TextColor3 = C(if away(i) or not owned then W.gold elseif active==i then W.mint else W.soft)
			tile.button.Edge.Enabled = selected == i
			tile.button.BackgroundColor3 = if selected == i then tile.tone else C(W.white)
		end
		count.Text = collected.." / "..#catalog.." owned"
		balance.Text = "$"..compact(info.coins)
		local pet = catalog[selected]
		local owned = owns(selected)
		local enough = Money.compare(info.coins,pet.price) >= 0
		name.Text = pet.name
		local level,form=growth(selected)
		local ability=club.abilities[selected]
		power.Text = ability.label
		effect.Text = "+"..ability.amount[form]..ability.unit
		formLabel.Text = (owned and "Lv "..level.."   " or "")..club.stages[form]
		formLabel.Parent.BackgroundColor3 = tiles[selected].tone
		bonus.Text = "+"..(pet.bonus+form-1).."% PC XP"
		care.Caption.Text=owned and "Levels & trips   ›" or "See all forms   ›"
		turn.Visible = not motionSettings.limited()
		if away(selected) then
			note.Text,caption.Text="On expedition","View trip"
			W.tint(action,"gold")
		elseif active == selected then
			note.Text, caption.Text = "Following you", "Unequip"
			W.tint(action,"blue")
		elseif owned then
			note.Text, caption.Text = "One pet can follow you", "Equip"
			W.tint(action,"green")
		else
			note.Text = if enough then "Equips on purchase" else "Need $"..compact(Money.sub(pet.price,info.coins)).." more"
			caption.Text = "Buy   $"..compact(pet.price)
			W.tint(action,enough and "green" or "dim")
		end
		if lastMessage and time()<messageUntil then note.Text=lastMessage end
	end

	local function selectPet(id)
		lastMessage=nil
		selected, spinAt = id, nil
		if hero then hero.view:Destroy() end
		local _,form=growth(id)
		hero = preview(stage,id,true,form)
		stage.BackgroundColor3 = tiles[id].tone
		api.refresh(state)
	end

	local function buildTiles()
		for i,pet in ipairs(catalog) do
			local b = W.box(panel,"Pet"..i,0,0,76,76,W.white,12,true)
			W.edge(b,W.ink,2.4)
			local _,form=growth(i)
			preview(b,i,false,form)
			local price = W.label(b,"Price",0,0,1,19,"",W.gold,15)
			price.Size, price.Position = UDim2.new(1,-4,0,19), UDim2.new(0,2,1,-21)
			tiles[i] = {button=b,price=price,tone=C(pet.tone):Lerp(C(W.white),.74)}
			b.Activated:Connect(function() selectPet(i) end)
		end
	end

	action.Activated:Connect(function()
		if not root.Visible or time() < nextTap then return end
		if away(selected) and openCare then openCare(selected) return end
		local owned = owns(selected)
		if not owned and Money.compare(state.coins,catalog[selected].price)<0 then return end
		nextTap = time() + .55
		local id = if state.pets.equipped == selected then 0 else selected
		send(owned and "EquipPet" or "BuyPet", {id=id, revision=state.revision})
	end)
	stage.Activated:Connect(function()
		if not spinAt and not motionSettings.limited() then spinAt = time() end
	end)

	function api.hide()
		root.Visible = false
		if backdrop.Parent then backdrop.Enabled = false end
		if animation then animation:Disconnect() animation = nil end
		if hero then hero.view:Destroy() hero = nil end
		for _,tile in ipairs(tiles) do tile.button:Destroy() end
		table.clear(tiles)
	end
	root.Destroying:Connect(api.hide)

	function api.open(info,preferred)
		if root.Visible then api.refresh(info) return end
		state, root.Visible = info, true
		backdrop.Enabled = true
		buildTiles()
		layout()
		selectPet(preferred or (if info.pets.equipped > 0 then info.pets.equipped else 1))
		local elapsed = 0
		animation = Run.Heartbeat:Connect(function(dt)
			elapsed += dt
			if not hero or elapsed < 1/30 or motionSettings.limited() then return end
			elapsed = 0
			local t, spin = time(), 0
			if spinAt then
				local a = math.min((t-spinAt)/1.15,1)
				spin = math.pi*2*a*a*(3-2*a)
				if a >= 1 then spinAt = nil end
			end
			hero.step(t,spin)
		end)
	end
	return api
end
