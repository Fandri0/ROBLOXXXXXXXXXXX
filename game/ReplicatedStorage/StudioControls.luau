-- Mounted inside the HUD so flight, placement and PC screens hide it normally.
local Run = game:GetService("RunService")
local Input = game:GetService("UserInputService")
return function(parent, send, onDrop, getProfile)
	if not Run:IsStudio() then return nil end
	local function make(class, name, pos, size, text)
		local o = Instance.new(class)
		o.Name, o.Position, o.Size = name, pos, size
		o.BorderSizePixel = 0
		o.BackgroundColor3 = Color3.fromHex("142653")
		if o:IsA("TextLabel") or o:IsA("TextButton") then
			o.Font = Enum.Font.GothamBold
			o.TextSize = 14
			o.TextColor3 = Color3.new(1, 1, 1)
			o.Text = text or ""
		end
		o.ZIndex = 8
		o.Parent = parent
		local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0, 8) c.Parent = o
		return o
	end
	local U = UDim2.fromOffset
	local panel = make("Frame", "StudioTests", U(12, 100), U(276, 268))
	panel.Active = true
	local scale = Instance.new("UIScale") scale.Parent = panel
	local expanded=false
	local head
	local function layout()
		local v=parent.AbsoluteSize
		local mobile=Input.PreferredInput==Enum.PreferredInput.Touch or v.X<660 or v.Y<480
		local compact=not expanded and mobile
		local width=compact and 70 or 276
		scale.Scale = compact and 1 or math.min(1,(v.X-24)/276,(v.Y-12)/430)
		panel.AnchorPoint=if compact then Vector2.new(1,0) elseif mobile then Vector2.new(.5,.5) else Vector2.zero
		panel.Position=if compact then UDim2.new(1,-10,0,6) elseif mobile then UDim2.fromScale(.5,.5) else U(12,math.max(6,math.min(100,v.Y-442)))
		panel.Size=U(width,expanded and 430 or 34)
		if head then
			head.Size=U(width,34)
			head.Text=compact and "TEST +" or expanded and "STUDIO TESTS   −" or "STUDIO TESTS   +"
		end
	end
	parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	Input:GetPropertyChangedSignal("PreferredInput"):Connect(layout)
	local function child(class, name, x, y, w, h, text)
		local o = make(class, name, U(x, y), U(w, h), text)
		o.Parent = panel
		o.ZIndex = 9
		return o
	end
	head = child("TextButton", "Toggle", 0, 0, 276, 34, "STUDIO TESTS   −")
	head.Font=Enum.Font.GothamBlack
	head.BackgroundColor3=Color3.new(1,1,1)
	head.UICorner.CornerRadius=UDim.new(0,4)
	local gradient=Instance.new("UIGradient")
	gradient.Rotation=90
	gradient.Color=ColorSequence.new(Color3.fromHex("9585BA"),Color3.fromHex("524473"))
	gradient.Parent=head
	for _,mode in {Enum.ApplyStrokeMode.Border,Enum.ApplyStrokeMode.Contextual} do
		local edge=Instance.new("UIStroke")
		edge.ApplyStrokeMode=mode
		edge.Color=Color3.fromHex("0B0B13")
		edge.Thickness=2
		edge.Parent=head
	end
	local body = {}
	local function control(class, name, x, y, w, h, text)
		local o = child(class, name, x, y, w, h, text)
		table.insert(body, o)
		return o
	end
	local grant = control("TextButton", "Max", 10, 40, 256, 34, "MAX UPGRADES")
	grant.BackgroundColor3 = Color3.fromHex("278F55")
	grant.Activated:Connect(function() send("StudioTest", {mode = "Max"}) end)
	local toggle = control("TextButton", "Manual", 10, 80, 256, 32, "Manual power: OFF")
	local label = control("TextLabel", "Value", 10, 114, 256, 26, "")
	local track = control("TextButton", "Slider", 18, 147, 240, 24, "")
	track.BackgroundColor3 = Color3.fromHex("334C76")
	local fill = make("Frame", "Fill", U(0, 0), UDim2.fromScale(1, 1))
	fill.BackgroundColor3 = Color3.fromHex("5DDCFF") fill.Parent = track fill.ZIndex = 10
	local presets = {0,.01,.03,.04,.06,.09,.11,.14,.17,.20,.24,.27,.32,.36,.40,.45,.49,.61,.76,1}
	local step = math.floor(260 / 10)
	for i, strength in presets do
		local b = control("TextButton", "Zone" .. i, 10 + (i-1)%10 * step, 181 + math.floor((i-1)/10)*32, step - 2, 30, "Z" .. i)
		b.TextSize = 10
		b.Activated:Connect(function() send("StudioTest", {mode = "Power", value = strength}) end)
	end
	local help = control("TextLabel", "Help", 10, 245, 256, 18, "Set power, then tap outside this panel / F")
	help.TextSize = 10
	local manual, power, dragging = false, 1, nil
	local function showValue()
		fill.Size = UDim2.fromScale(power, 1)
		label.Text = "Power  " .. math.round(power * 100) .. "%"
	end
	local function position(x)
		power = math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
		showValue()
	end
	track.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = input position(input.Position.X)
		end
	end)
	Input.InputChanged:Connect(function(input)
		if dragging and (input == dragging or input.UserInputType == Enum.UserInputType.MouseMovement) then position(input.Position.X) end
	end)
	Input.InputEnded:Connect(function(input)
		if dragging and (input == dragging or input.UserInputType == Enum.UserInputType.MouseButton1) then
			dragging = nil send("StudioTest", {mode = "Power", value = power})
		end
	end)
	toggle.Activated:Connect(function()
		send("StudioTest", manual and {mode = "Auto"} or {mode = "Power", value = power})
	end)
	local preview=control("TextButton","Comets",10,271,124,32,"Try comets")
	preview.BackgroundColor3=Color3.fromHex("684BCC")
	preview.Activated:Connect(function() send("StudioTest",{mode="Preview"}) end)
	local demo=control("TextButton","Pairs",140,271,125,32,"Try pairs")
	demo.Activated:Connect(function() send("StudioTest",{mode="Demo"}) end)
	local kit=control("TextButton","ClubKit",10,309,124,32,"Club kit")
	kit.BackgroundColor3=Color3.fromHex("267C78")
	kit.Activated:Connect(function() send("StudioTest",{mode="ClubKit"}) end)
	local finish=control("TextButton","FinishTrip",140,309,125,32,"Finish trip")
	finish.Activated:Connect(function() send("StudioTest",{mode="FinishTrip"}) end)
	local palette=require(script.Parent.RevealPalette)
	local previous=control("TextButton","PrevDrop",10,347,34,33,"‹")
	local play=control("TextButton","PreviewDrop",49,347,178,33,"")
	local advance=control("TextButton","NextDrop",232,347,34,33,"›")
	previous.TextSize=25 advance.TextSize=25
	local selection=5
	local function selectDrop(index)
		selection=(index-1)%palette.count+1
		play.Text="Preview    "..palette.name(selection)
		play.BackgroundColor3=palette.make({row={},rarity=palette.name(selection)}).ink
	end
	selectDrop(selection)
	previous.Activated:Connect(function() selectDrop(selection-1) end)
	advance.Activated:Connect(function() selectDrop(selection+1) end)
	play.Activated:Connect(function() onDrop(selection,selectDrop) end)
	local gallery=control("TextButton","Gallery",10,386,256,34,"AI Gallery    237 models")
	gallery.BackgroundColor3=Color3.fromHex("10756F")
	gallery.Activated:Connect(function()
		require(script.Parent.ArtifactGallery)(parent,getProfile())
	end)
	layout()
	for _,o in body do o.Visible=false end
	head.Activated:Connect(function()
		expanded = not expanded
		layout()
		for _,o in body do o.Visible = expanded end
	end)
	return function(state)
		if not state or dragging then return end
		manual = state.power ~= nil
		power = state.power or power
		showValue()
		toggle.Text = "Manual power: " .. (manual and "ON" or "OFF   timing meter")
		if manual then label.Text ..= "       " .. state.distance .. "m / Z" .. state.zone end
		preview.Text = state.preview and "Comets ON" or "Try comets"
		grant.Text = state.maxed and "MAX UPGRADES ✓" or "MAX UPGRADES"
	end
end
