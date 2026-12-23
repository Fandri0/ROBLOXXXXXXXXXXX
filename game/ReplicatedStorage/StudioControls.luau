-- Mounted inside the HUD so flight, placement and PC screens hide it normally.
local Run = game:GetService("RunService")
local Input = game:GetService("UserInputService")
return function(parent, send)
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
	local panel = make("Frame", "StudioTests", U(12, 100), U(276, 236))
	panel.Active = true
	local scale = Instance.new("UIScale") scale.Parent = panel
	local function layout()
		scale.Scale = math.min(1, (parent.AbsoluteSize.X - 24) / 276, parent.AbsoluteSize.Y / 650)
	end
	parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout) layout()
	local function child(class, name, x, y, w, h, text)
		local o = make(class, name, U(x, y), U(w, h), text)
		o.Parent = panel
		o.ZIndex = 9
		return o
	end
	local head = child("TextButton", "Toggle", 0, 0, 276, 34, "STUDIO TESTS   −")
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
	local presets = {0, .06, .13, .22, .32, .44, 1}
	local step = math.floor(260 / #presets)
	for i, strength in presets do
		local b = control("TextButton", "Zone" .. i, 8 + (i - 1) * step, 181, step - 2, 30, "Zone " .. i)
		b.TextSize = 10
		b.Activated:Connect(function() send("StudioTest", {mode = "Power", value = strength}) end)
	end
	local help = control("TextLabel", "Help", 10, 213, 256, 18, "Set power, then tap outside this panel / F")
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
	local expanded = true
	head.Activated:Connect(function()
		expanded = not expanded
		panel.Size = U(276, expanded and 236 or 34)
		head.Text = "STUDIO TESTS   " .. (expanded and "−" or "+")
		for _,o in body do o.Visible = expanded end
	end)
	return function(state)
		if not state or dragging then return end
		manual = state.power ~= nil
		power = state.power or power
		showValue()
		toggle.Text = "Manual power: " .. (manual and "ON" or "OFF · timing meter")
		if manual then label.Text ..= "   ·   " .. state.distance .. "m / Z" .. state.zone end
		grant.Text = state.maxed and "MAX UPGRADES ✓" or "MAX UPGRADES"
	end
end
