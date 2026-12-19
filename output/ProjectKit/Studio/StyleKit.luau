-- ModuleScript: ServerStorage.StyleKit. No project changes on require.
-- Each constructor uses a local X/Z plane. The supplied CFrame is at floor height.
local Kit = {}
local CF, V3, rgb = CFrame.new, Vector3.new, Color3.fromRGB
local SMOOTH, NEON = Enum.Material.SmoothPlastic, Enum.Material.Neon
local NAVY, GOLD = rgb(27, 48, 109), rgb(255, 186, 18)
local CYAN, MINT = rgb(68, 231, 255), rgb(82, 251, 84)
local colors = {
	Meadow = {rgb(121, 226, 37), rgb(135, 236, 47)},
	Coolant = {rgb(38, 212, 208), rgb(59, 224, 214)},
	Glitch = {rgb(162, 81, 233), rgb(176, 94, 243)},
	Garden = {rgb(35, 89, 217), rgb(40, 99, 228)},
}

local function group(name, origin)
	local model = Instance.new("Model")
	model.Name = name
	model.WorldPivot = origin
	return model
end

local function block(parent, name, pose, size, color, material, solid, query)
	local p = Instance.new("Part")
	p.Name, p.Anchored = name, true
	p.CanCollide, p.CanTouch = solid == true, false
	p.CanQuery = solid == true or query == true
	p.CastShadow = false
	p.CFrame, p.Size, p.Color = pose, size, color
	p.Material = material or SMOOTH
	p.Parent = parent
	return p
end

-- The optional uploaded image is a seamless transparent tile, not a game script.
-- Studs is a legacy visual fallback only. Smooth tiles remain playable without it.
local legacy = true
local function textureTop(p, image)
	if image then
		local texture = Instance.new("Texture")
		texture.Name = "SquareRelief"
		texture.Face = Enum.NormalId.Top
		texture.StudsPerTileU, texture.StudsPerTileV = 2, 2
		texture.ColorMapContent = Content.fromUri(image)
		texture.Parent = p
	elseif legacy then
		legacy = pcall(function()
			p.TopSurface = Enum.SurfaceType.Studs
		end)
	end
end

-- Centre of the TOP face. Build several small modules, not a single giant floor.
-- For adjacent modules with an odd number of rows use parity = rowOffset % 2.
function Kit.Floor(parent, origin, width, depth, theme, step, image, parity)
	step = step or 8
	local palette = assert(colors[theme], "Use Meadow, Coolant, Glitch or Garden")
	assert(step >= 2 and width > 0 and depth > 0 and width % step == 0 and depth % step == 0, "Invalid floor grid")
	assert(not image or (type(image) == "string" and image:match("^rbxassetid://[1-9]%d*$")), "Use a valid uploaded image URI or nil")
	local cols, rows = width / step, depth / step
	assert(cols * rows <= 256, "Split the floor into smaller modules")
	local floor = group("Board_" .. theme, origin)
	for z = 0, rows - 1 do
		for x = 0, cols - 1 do
			local cf = origin * CF((x + 0.5) * step - width / 2, -0.5, (z + 0.5) * step - depth / 2)
			local color = palette[(x + z + (parity or 0)) % 2 + 1]
			local p = block(floor, "Tile", cf, V3(step, 1, step), color, SMOOTH, true)
			textureTop(p, image)
		end
	end
	floor.Parent = parent
	return floor
end

-- Vector2.X = local X. Vector2.Y = local Z. Use straight lines and 45 degree bends.
function Kit.Trace(parent, origin, points, color, width)
	local w = width or 0.24
	assert(w >= 0.08 and w <= 2 and #points >= 2 and #points <= 32, "Invalid trace")
	local model = group("Trace", origin)
	for i, p in ipairs(points) do
		local nextPoint = points[i + 1]
		if nextPoint then
			local delta = nextPoint - p
			local len = delta.Magnitude
			assert(len >= w and len < 512, "Trace has duplicate, too near or distant vertices")
			local middle = (p + nextPoint) * 0.5
			local angle = math.atan2(-delta.Y, delta.X)
			local cf = origin * CF(middle.X, 0.047, middle.Y) * CFrame.Angles(0, angle, 0)
			block(model, "Line", cf, V3(len, 0.06, w), color or CYAN, NEON)
		end
		local d = (i == 1 or nextPoint == nil) and w * 2.5 or w * 1.2
		block(model, "Contact", origin * CF(p.X, 0.075, p.Y), V3(d, 0.075, d), color or CYAN, NEON)
	end
	model.Parent = parent
	return model
end

-- Paint a view of existing server state. No rewards, network messages or player data.
function Kit.SetSocket(socket, color)
	assert(color == nil or typeof(color) == "Color3", "Expected a Color3 or nil")
	local empty = color == nil
	local rim = assert(socket:FindFirstChild("Rim"), "Missing Rim")
	local plate = assert(socket:FindFirstChild("Plate"), "Missing Plate")
	rim.Color = color or MINT
	plate.Color = empty and rgb(45, 202, 65) or NAVY
	for _, item in ipairs(socket:GetChildren()) do
		if item.Name == "Plus" then
			item.Transparency = empty and 0 or 1
		end
	end
	socket:SetAttribute("Occupied", not empty)
end

-- 7x7 socket inside a 12x12 cell. Positive Z points at the entrance.
function Kit.Socket(parent, origin, slotId)
	assert(type(slotId) == "number" and slotId > 0 and slotId % 1 == 0, "Expected a positive integer slot")
	local model = group("Socket_" .. slotId, origin)
	model:SetAttribute("SlotId", slotId)
	local base = block(model, "Base", origin * CF(0, 0.55, -0.35), V3(7, 1.1, 6.3), NAVY, SMOOTH, false, true)
	for i = 1, 4 do
		block(model, "Pin", origin * CF((i - 2.5) * 1.42, 0.44, 3.15), V3(0.72, 0.88, 0.7), GOLD)
	end
	block(model, "Rim", origin * CF(0, 1.16, -0.35), V3(6.45, 0.12, 5.8), MINT, NEON)
	block(model, "Plate", origin * CF(0, 1.29, -0.35), V3(6, 0.14, 5.35), NAVY, SMOOTH, false, true)
	for axis = 0, 1 do
		local cf = origin * CF(0, 1.4 + axis * 0.006, -0.35) * CFrame.Angles(0, axis * math.pi / 2, 0)
		block(model, "Plus", cf, V3(2.2, 0.08, 0.62), rgb(250, 255, 255), NEON)
	end
	local marker = Instance.new("Attachment")
	marker.Name = "Display"
	marker.Position = V3(0, 3.95, 0)
	marker.Parent = base
	Kit.SetSocket(model, nil)
	model.Parent = parent
	return model
end

function Kit.LED(parent, origin, color)
	local model = group("LED", origin)
	block(model, "Foot", origin * CF(0, 0.65, 0), V3(1.35, 1.3, 1.35), NAVY)
	block(model, "Contact", origin * CF(0, 1.4, 0), V3(1.15, 0.2, 1.15), GOLD)
	block(model, "Lens", origin * CF(0, 1.96, 0), V3(0.92, 0.92, 0.92), color or CYAN, NEON)
	model.Parent = parent
	return model
end

-- One demonstration garden. Pass nil as parent for an isolated, off-world test.
function Kit.Demo(parent, origin, image)
	origin = origin or CF()
	local plot = group("StyleKitDemo", origin)
	Kit.Floor(plot, origin, 48, 24, "Garden", 8, image)
	for i = 1, 3 do
		local x = (i - 2) * 12
		Kit.Socket(plot, origin * CF(x, 0, 2), i)
		local line = x == 0 and { Vector2.new(0, -1.5), Vector2.new(0, -10) }
			or { Vector2.new(x, -1.5), Vector2.new(x, -4), Vector2.new(x / 2, -10), Vector2.new(x / 6, -10) }
		Kit.Trace(plot, origin, line, CYAN)
	end
	for _, x in ipairs({ -22, 22 }) do
		for _, z in ipairs({ -10, 0, 10 }) do
			Kit.LED(plot, origin * CF(x, 0, z), CYAN)
		end
	end
	plot.Parent = parent
	return plot
end

function Kit.SelfTest()
	local origin = CF(10, 20, 30) * CFrame.Angles(0, math.pi / 2, 0)
	local plot = Kit.Demo(nil, origin)
	local ok, result = pcall(function()
		local total, solid = 0, 0
		for _, item in ipairs(plot:GetDescendants()) do
			if item:IsA("BasePart") then
				total += 1
				assert(item.Anchored and not item.CanTouch)
				if item.CanCollide then
					solid += 1
					assert(item.Name == "Tile")
				end
			end
		end
		assert(solid == 18 and total == 80, "Unexpected demo geometry count")
		local socket = assert(plot:FindFirstChild("Socket_1"))
		local anchor = socket.Base.Display.WorldPosition
		local expected = origin:PointToWorldSpace(V3(-12, 4.5, 1.65))
		assert((anchor - expected).Magnitude < 0.001, "Misaligned display attachment")
		Kit.SetSocket(socket, GOLD)
		assert(socket:GetAttribute("Occupied") and socket.Plus.Transparency == 1)
		Kit.SetSocket(socket, nil)
		assert(not socket:GetAttribute("Occupied") and socket.Plus.Transparency == 0)
		return total
	end)
	plot:Destroy()
	assert(ok, result)
	return result
end

return table.freeze(Kit)
