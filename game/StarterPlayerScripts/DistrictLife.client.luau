-- Cosmetic motion for late-zone movers (fans, gears, hover crystals, balloons, sky islands).
-- Direct part CFrames from fixed home offsets; tolerant to streaming/replication order.
local Run = game:GetService("RunService")
local Gui = game:GetService("GuiService")
local world = workspace:WaitForChild("NeuroGarden")
local festival = world:WaitForChild("Festival")
local moversRoot = festival:WaitForChild("DistrictMovers", 20)

local movers = {}

local function watch(model)
	if not model:IsA("Model") then return end
	local spin = model:GetAttribute("LZUSpin")
	local flt = model:GetAttribute("LZUFloat")
	if type(spin) ~= "number" and type(flt) ~= "number" then return end

	local info = movers[model]
	if not info then
		info = {
			center = model:GetPivot(),
			parts = {},
			offsets = {},
			rate = type(spin) == "number" and spin or (flt or 1),
			float = type(spin) ~= "number",
			range = (type(spin) ~= "number") and 110 or 190,
		}
		movers[model] = info
	end
	-- Add any parts that arrived later; never recompute existing offsets after motion starts.
	local alive = {}
	local n = 0
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Name ~= "PivotHub" then
			if info.offsets[d] == nil then
				info.offsets[d] = info.center:ToObjectSpace(d.CFrame)
			end
			n += 1
			alive[n] = d
		end
	end
	info.parts = alive
	info.count = n
end

local function unwatch(obj)
	if obj:IsA("Model") then
		movers[obj] = nil
	end
end

local function scanAll()
	if not moversRoot then return end
	for _, d in moversRoot:GetDescendants() do
		if d:IsA("Model") then watch(d) end
	end
end

if moversRoot then
	moversRoot.DescendantAdded:Connect(function(obj)
		task.defer(function()
			if obj:IsA("Model") then
				watch(obj)
			elseif obj.Parent and obj.Parent:IsA("Model") then
				watch(obj.Parent)
			end
		end)
	end)
	moversRoot.DescendantRemoving:Connect(unwatch)
	scanAll()
	task.delay(2, scanAll)
end

local acc, rescanAcc = 0, 0
Run.Heartbeat:Connect(function(dt)
	acc += dt
	rescanAcc += dt
	if rescanAcc >= 2 then
		rescanAcc = 0
		scanAll()
	end
	if acc < 1 / 30 then return end
	acc = 0
	if Gui.ReducedMotionEnabled then return end
	local cam = workspace.CurrentCamera
	if not cam then return end
	local camPos = cam.CFrame.Position
	local t = time()
	for m, info in movers do
		if not m.Parent then
			movers[m] = nil
		elseif info.count > 0 then
			local homePos = info.center.Position
			if (homePos - camPos).Magnitude <= info.range then
				if info.float then
					local dy = 0.6 * math.sin(t * 1.35 + info.rate)
					local base = info.center + Vector3.new(0, dy, 0)
					for i = 1, info.count do
						local p = info.parts[i]
						if p and p.Parent then p.CFrame = base * info.offsets[p] end
					end
				else
					local rot = info.center * CFrame.Angles(0, 0, t * info.rate)
					for i = 1, info.count do
						local p = info.parts[i]
						if p and p.Parent then p.CFrame = rot * info.offsets[p] end
					end
				end
			end
		end
	end
end)
