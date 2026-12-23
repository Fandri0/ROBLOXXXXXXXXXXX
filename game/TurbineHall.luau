-- One-time Edit build after GlassCache. Extends the runout to the Turbine Hall
-- finish, shifts the old blue finish forward together with Grid and Terminus,
-- and recolours it to the yellow/amber turbine palette.
local world = workspace.NeuroGarden
local terminal = world.SkyCircuit.Terminus
local lens = terminal:FindFirstChild('PrismLens')
local wall = world.Grid.Sunset
local P = require(game.ReplicatedStorage.Protocol:Clone())
local zone = require(game.ServerStorage.Balance).zones[7]
local first, last = P.trackLength(zone.start), P.trackLength(zone.stop)
local length = last - first
local F, A, V, C = CFrame.new, CFrame.Angles, Vector3.new, Color3.fromHex
local pi = math.pi

assert(world:FindFirstChild('GlassCache') and not world:FindFirstChild('TurbineHall'))
assert(world:FindFirstChild('Valley_5') and world:FindFirstChild('LZU_GlassCache'))
assert(world:FindFirstChild('LZU_Terrain') and lens)
assert(first == 712 and length == 160 and last == 872)
assert(math.abs(terminal:GetPivot().Position.Z + 771.7) < .1, 'Review old Terminus pivot')
assert(math.abs(wall.Position.Z + 730) < .1, 'Review old Grid.Sunset wall')
assert(P.MaxZone == 7, 'Protocol.MaxZone must be 7')
assert(P.TurbineStep == 16 and P.TurbineRailX == 10)
assert(zone.xp == 600000 and zone.nextXP == 5000000 and math.abs(zone.luck - 4.7) < .001)
local pool = {9, 10, 19, 35, 36, 37, 38, 45}
assert(#zone.pool == #pool)
for i, id in ipairs(pool) do assert(zone.pool[i] == id) end

local district = world.Festival:FindFirstChild('DistrictMovers')
assert(district and not district:FindFirstChild('Movers_Z7'), 'Review DistrictMovers')

local floorColors = {
	['569dee'] = 'F2B632', ['67b1f8'] = 'FFD65C',
	['2f459e'] = '8A4A16', ['283b8c'] = '6B3612',
	['1b2556'] = '2B1D2A', ['8577f5'] = 'FFB52E',
	['6b5ce7'] = 'FF9F1C', ['182048'] = '3A2412',
	['222c63'] = '4D3018', ['141b3e'] = '24160E',
	['1b2452'] = '33200F', ['dbffff'] = 'FFF3C4',
	['49eaff'] = 'FFD22E',
}
local finishColors = {
	['49eaff'] = 'FFD22E', ['9bf4ff'] = 'FFF0A8', ['dbffff'] = 'FFFBE0',
	['9d8cff'] = 'FFB52E', ['785cff'] = 'FF9F1C', ['2b2e6e'] = '54300F',
	['172554'] = '3A220E', ['141c42'] = '1E1208', ['172050'] = '2A1808',
	['1b2860'] = '3B240F', ['22307a'] = '6B3A12', ['2c3e8c'] = '8A4A16',
	['ffcc4d'] = 'FF8C1A', ['1e2a5e'] = '3A220E', ['28377a'] = '6B3A12',
	['35459e'] = 'A8621C',
}
local terminalColors = {
	['148af7'] = 'FFB52E', ['172554'] = '3A220E', ['2498ff'] = 'FF8A1F',
	['34ecff'] = 'FFE16B', ['423797'] = '8A4A16', ['49eaff'] = 'FFD22E',
	['785cff'] = 'FF9F1C', ['a585ff'] = 'FFC24A', ['aa66ff'] = 'FF7A1A',
	['dbffff'] = 'FFFBE0', ['fdfbff'] = 'FFF7D6',
}

-- ===== BUILDERS =====
local SM = Enum.Material.SmoothPlastic
local NE = Enum.Material.Neon
local MET = Enum.Material.Metal
local GL = Enum.Material.Glass
local pi = math.pi
local tau = 2 * pi

local function mk(parent, name, cf, x, y, z, color, style)
	local p = Instance.new('Part')
	p.Name = name
	p.CFrame = cf
	p.Size = Vector3.new(x, y, z)
	p.Color = Color3.fromHex(color)
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Material = style or SM
	if style == GL then
		p.Transparency = .23
		p.Reflectance = .1
	end
	p.Parent = parent
	return p
end

local function cylZ(parent, name, base, x, y, z, depth, diam, color, style)
	local p = mk(parent, name, base * CFrame.new(x, y, z) * CFrame.Angles(0, pi / 2, 0), depth, diam, diam, color, style)
	p.Shape = Enum.PartType.Cylinder
	return p
end

local function ring(parent, name, base, radius, count, thick, depth, colors, styles, phase)
	phase = phase or .37
	local arc = tau * radius / count * .86
	for i = 0, count - 1 do
		local a = (i + phase) * tau / count
		local cf = base * CFrame.Angles(0, 0, a) * CFrame.new(0, radius, 0)
		mk(parent, name, cf, arc, thick, depth, colors[i % #colors + 1], styles[i % #styles + 1])
	end
end

local function staticFan(parent, cx, cy, cz, radius, opts)
	opts = opts or {}
	local segs = opts.segments or 12
	local ringR = opts.ringRadius or (radius + .85)
	local ringT = opts.ringThick or 1.0
	local ringD = opts.ringDepth or 2.2
	local discD = opts.discDiam or (ringR * 2 + 1.0)
	local discCol = opts.disc or '24160E'
	local c1, c2 = opts.c1 or 'FFD22E', opts.c2 or 'FF9F1C'
	cylZ(parent, 'FanBack', CFrame.new(cx, cy, cz), 0, 0, -1.55, 1.0, discD, discCol, SM)
	ring(parent, 'FanRim', CFrame.new(cx, cy, cz - .15), ringR, segs, ringT, ringD, { c1, c2 }, { NE, NE }, .37)
end

local function fanMover(folder, name, pos, radius, speed, cols, blades)
	local m = Instance.new('Model')
	m.Name = name
	local base = CFrame.new(pos)
	m.WorldPivot = base
	local ph = mk(m, 'PivotHub', base, .2, .2, .2, 'FFFFFF')
	ph.Transparency = 1
	m.PrimaryPart = ph
	cylZ(m, 'FanHub', base, 0, 0, 0, 1.4, radius * .70, cols.hub, MET)
	cylZ(m, 'FanCap', base, 0, 0, .85, .7, radius * .36, cols.glow, NE)
	blades = blades or 5
	for i = 1, blades do
		local a = (i - 1) * tau / blades
		local bb = base * CFrame.Angles(0, 0, a) * CFrame.new(radius * .56, 0, 0) * CFrame.Angles(.42, 0, 0)
		mk(m, 'FanBlade', bb, radius * .66, radius * .28, .5, cols.blade, SM)
		local tb = base * CFrame.Angles(0, 0, a) * CFrame.new(radius * .85, 0, 0) * CFrame.Angles(.42, 0, 0)
		mk(m, 'FanTip', tb, radius * .14, radius * .29, .54, cols.glow, NE)
	end
	m:SetAttribute('LZUSpin', speed)
	m.Parent = folder
	return m
end

local function strutXY(parent, name, x1, y1, x2, y2, z, width, depth, color, style)
	local dx, dy = x2 - x1, y2 - y1
	local len = math.sqrt(dx * dx + dy * dy)
	local angle = math.atan2(dy, dx)
	return mk(parent, name, CFrame.new((x1 + x2) * .5, (y1 + y2) * .5, z) * CFrame.Angles(0, 0, angle), len, width, depth, color, style)
end

local function sideStation(parent, side, zc, index)
	local x = side * 33
	mk(parent, 'StationPlinth', CFrame.new(x, -20.9, zc), 10, 2.2, 8, '2A180C', SM)
	mk(parent, 'StationTrim', CFrame.new(x, -19.5, zc), 10.4, .6, 8.4, 'FF9F1C', NE)
	mk(parent, 'StationPedestal', CFrame.new(x, -12.0, zc), 4.6, 14.4, 4.6, '3A220E', SM)
	mk(parent, 'PedestalBand', CFrame.new(x, -5.45, zc), 5.4, 1.1, 5.4, 'FFB52E', NE)
	staticFan(parent, x, 0, zc, 4.0, {
		segments = 12, ringRadius = 4.85, ringThick = 1.0, ringDepth = 2.2,
		discDiam = 10.2, disc = '24160E', c1 = 'FFD22E', c2 = 'FF9F1C',
	})
	local duct = mk(parent, 'Duct', CFrame.new(side * 43.2, 0, zc), 10, 3.4, 3.4, '6B3A12', MET)
	duct.Shape = Enum.PartType.Cylinder
	for _, dx in { 40.6, 46.2 } do
		local band = mk(parent, 'DuctBand', CFrame.new(side * dx, 0, zc), .6, 4.4, 4.4, 'FFB52E', NE)
		band.Shape = Enum.PartType.Cylinder
	end
	local sx, sz = side * 41.5, zc + 5.3
	local h = 11 + (index % 3) * 3.5
	mk(parent, 'StackBase', CFrame.new(sx, -21.3, sz), 3.8, 1.4, 3.8, '2A180C', SM)
	mk(parent, 'StackBody', CFrame.new(sx, -20.6 + h * .5, sz), 2.6, h, 2.6, '54300F', SM)
	mk(parent, 'StackBand', CFrame.new(sx, -20.6 + h * .33, sz), 3.1, .7, 3.1, 'FF9F1C', NE)
	mk(parent, 'StackBand', CFrame.new(sx, -20.6 + h * .66, sz), 3.1, .7, 3.1, 'FFB52E', NE)
	mk(parent, 'StackCap', CFrame.new(sx, -20.6 + h + .5, sz), 3.2, 1.0, 3.2, '3A220E', SM)
	mk(parent, 'StackGlow', CFrame.new(sx, -20.6 + h + 1.2, sz), 1.6, .4, 1.6, 'FFF7C2', NE)
end

local function upperTower(parent, side, zc, index)
	local x = side * 74
	mk(parent, 'TowerBase', CFrame.new(x, 38.3, zc), 5.8, 1.6, 5.8, '3A220E', SM)
	mk(parent, 'TowerMast', CFrame.new(x, 42.9, zc), 3.4, 7.6, 3.4, '4D3018', SM)
	mk(parent, 'TowerMastGlow', CFrame.new(x, 42.9, zc + 1.8), .7, 6.2, .2, 'FFD22E', NE)
	mk(parent, 'TowerHead', CFrame.new(x, 47.5, zc), 5.2, 1.6, 5.2, '2A180C', SM)
	staticFan(parent, x, 50.2, zc, 2.8, {
		segments = 10, ringRadius = 3.55, ringThick = .85, ringDepth = 1.8,
		discDiam = 7.4, disc = '24160E', c1 = 'FFD22E', c2 = 'FFB52E',
	})
end

local function arch(parent, zc)
	for _, side in { -1, 1 } do
		local x = side * 56
		mk(parent, 'ArchBase', CFrame.new(x, 30.3, zc), 4.8, 1.6, 4.8, '3A220E', SM)
		mk(parent, 'ArchPost', CFrame.new(x, 37.8, zc), 4.0, 13.4, 4.0, '2A180C', SM)
		mk(parent, 'ArchPostGlow', CFrame.new(x, 37.8, zc + 2.1), .8, 10, .2, 'FFD22E', NE)
	end
	mk(parent, 'ArchBeam', CFrame.new(0, 45.2, zc), 108, 1.4, 4, '54300F', SM)
	for k = 0, 4 do
		local x = -40 + k * 20
		mk(parent, 'ArchLight', CFrame.new(x, 45.2, zc + 2.1), 14, .5, .2, k % 2 == 0 and 'FFD22E' or 'FFF7C2', NE)
	end
end

local function gateStation(parent, side, zc)
	local x = side * 42
	mk(parent, 'GateBase', CFrame.new(x, -20.8, zc), 10, 2.4, 7, '2A180C', SM)
	mk(parent, 'GateTrim', CFrame.new(x, -19.25, zc), 10.4, .7, 7.4, 'FF9F1C', NE)
	mk(parent, 'GatePedestal', CFrame.new(x, -11.9, zc), 4.8, 14, 4.8, '3A220E', SM)
	mk(parent, 'GateBand', CFrame.new(x, -5.3, zc), 5.6, 1.1, 5.6, 'FFB52E', NE)
	staticFan(parent, x, -1, zc, 4.6, {
		segments = 12, ringRadius = 5.55, ringThick = 1.05, ringDepth = 2.4,
		discDiam = 11.8, disc = '24160E', c1 = 'FFD22E', c2 = 'FF9F1C',
	})
end

local function buildWakeRotor(parent)
	local center = CFrame.new(0, 18, -824)
	local m = Instance.new('Model')
	m.Name = 'WakeRotor'
	m.WorldPivot = center
	local hub = mk(m, 'WakeHub', center, 3.4, 3.4, 3.4, 'FFF7C2', NE)
	hub.Shape = Enum.PartType.Ball
	cylZ(m, 'WakeHubRing', center, 0, 0, 0, 1.6, 4.8, 'FF9F1C', MET)
	cylZ(m, 'WakeCap', center, 0, 0, 1.0, .6, 2.4, 'FFFBE0', NE)
	for i = 0, 11 do
		local a = i * tau / 12
		local skew = .28
		mk(m, 'WakeBlade', center * CFrame.Angles(0, 0, a) * CFrame.new(5.0, 0, 0) * CFrame.Angles(0, 0, skew),
			5.2, 2.0, .55, i % 2 == 0 and 'FFD22E' or 'FFE16B', NE)
		mk(m, 'WakeBladeTip', center * CFrame.Angles(0, 0, a) * CFrame.new(9.9, 0, 0) * CFrame.Angles(0, 0, skew + .16),
			4.6, 3.0, .5, i % 3 == 0 and 'FFF7C2' or 'FF9F1C', NE)
	end
	ring(m, 'WakeRim', center, 13.6, 24, 1.4, 1.4, { 'FFD22E', 'FF9F1C' }, { NE, NE }, .5)
	m.PrimaryPart = hub
	m.Parent = parent
	return m
end

local function buildTurbineHall(parent, movers)
	for index = 1, 10 do
		local zc = -720 - (index - 1) * 16
		for _, side in { -1, 1 } do
			sideStation(parent, side, zc, index)
			local tag = (side < 0 and 'L' or 'R') .. '_' .. index
			fanMover(movers, 'HallFan_' .. tag, Vector3.new(side * 33, 0, zc), 4.0, side * (2.2 + (index % 3) * .25),
				{ hub = 'FF9F1C', blade = 'FFD22E', glow = 'FFF7C2' })
			if index % 2 == 1 then
				upperTower(parent, side, zc, index)
				fanMover(movers, 'TowerFan_' .. tag, Vector3.new(side * 74, 50.2, zc), 2.8, -side * (2.7 + (index % 3) * .2),
					{ hub = 'FFB52E', blade = 'FFD22E', glow = 'FFFBE0' })
			end
		end
		if index % 2 == 0 then arch(parent, zc) end
	end
	for _, side in { -1, 1 } do
		mk(parent, 'RoofRail', CFrame.new(side * 56, 40.8, -792), 1.0, 1.0, 160, 'FFB52E', NE)
	end
	-- Wake rotor dock: twin pylons frame the open ring above the track.
	for _, side in { -1, 1 } do
		local x = side * 21.5
		mk(parent, 'DockPlinth', CFrame.new(x, -20.8, -824), 5.8, 2.4, 5.8, '2A180C', SM)
		mk(parent, 'DockTrim', CFrame.new(x, -19.3, -824), 6.2, .6, 6.2, 'FF9F1C', NE)
		mk(parent, 'DockColumn', CFrame.new(x, 8.25, -824), 3.4, 54.5, 3.8, '3A220E', SM)
		mk(parent, 'DockColumnGlow', CFrame.new(x, 9.0, -822.0), .7, 48, .2, 'FFD22E', NE)
		strutXY(parent, 'DockStrut', side * 10.0, 30.3, side * 19.8, 28.5, -824, 1.4, 1.8, '7A3E10', MET)
		strutXY(parent, 'DockStrut', side * 10.0, 5.7, side * 19.8, 7.5, -824, 1.4, 1.8, '7A3E10', MET)
	end
	mk(parent, 'DockBeam', CFrame.new(0, 37.3, -824), 39.6, 3.6, 4.4, '54300F', SM)
	mk(parent, 'DockBeamGlow', CFrame.new(0, 38.3, -821.7), 28, .5, .2, 'FFD22E', NE)
	local dockBase = CFrame.new(0, 18, -824)
	ring(parent, 'DockRim', dockBase, 15.6, 24, 1.5, 2.4, { 'FFD22E', '54300F' }, { NE, SM }, .37)
	for i = 0, 7 do
		local a = (i + .5) * tau / 8
		mk(parent, 'DockStud', dockBase * CFrame.Angles(0, 0, a) * CFrame.new(0, 16.55, 0), 1.4, 1.4, 1.6, 'FFF7C2', NE)
	end
	local wake = buildWakeRotor(parent)
	-- Grand fans at the finish forecourt.
	for _, side in { -1, 1 } do
		gateStation(parent, side, -880)
		fanMover(movers, 'GateFan_' .. (side < 0 and 'L' or 'R'), Vector3.new(side * 42, -1, -880), 4.6, -side * 1.9,
			{ hub = 'FFD22E', blade = 'FF9F1C', glow = 'FFF7C2' }, 6)
	end
	return wake
end
-- ===== RUN =====
local cache = world.GlassCache
local tail = {}
for _, p in cache:GetChildren() do
	if p:IsA('BasePart') and p.Position.Z <= -712 and p.Position.Z > -728.01 then
		table.insert(tail, p)
	end
end
assert(#tail == 62, 'Review GlassCache last tile')

local hall = Instance.new('Model')
hall.Name = 'TurbineHall'
hall.WorldPivot = F(0, -22, -800)
for j = 1, 10 do
	for _, p in tail do
		local key = p.Color:ToHex():lower()
		local color = floorColors[key]
		assert(color, 'Unmapped floor colour ' .. key)
		local q = p:Clone()
		q.Position = p.Position - V(0, 0, 16 * j)
		q.Color = C(color)
		q.Parent = hall
	end
end
local movers = Instance.new('Folder')
movers.Name = 'Movers_Z7'
local wake = buildTurbineHall(hall, movers)
assert(#hall:GetChildren() > 1000 and wake.PrimaryPart == wake.WakeHub)

-- Recolour the shared seam tile in GlassCache so the floor is continuous.
for _, p in tail do
	local key = p.Color:ToHex():lower()
	local color = floorColors[key]
	assert(color, 'Unmapped seam tile colour ' .. key)
	p.Color = C(color)
end

-- Shift and recolour all old GlassCache finish groups.
local outer = world.LZU_GlassCache.Outer
local finishNames = {
	FinishCrystal = 20, FinishDome = 2,
	TerminusBackdrop0 = 4, TerminusBackdrop1 = 4, TerminusBackdrop2 = 4,
}
local finishCounts = {}
local finishModels = {}
local finishParts = 0
for _, obj in outer:GetChildren() do
	if obj:IsA('Model') and finishNames[obj.Name] then
		table.insert(finishModels, obj)
		finishCounts[obj.Name] = (finishCounts[obj.Name] or 0) + 1
		for _, d in obj:GetDescendants() do
			if d:IsA('BasePart') then
				finishParts += 1
				local key = d.Color:ToHex():lower()
				local color = finishColors[key]
				assert(color, 'Unmapped finish colour ' .. key)
				d.Color = C(color)
			end
		end
	end
end
for name, count in finishNames do
	assert(finishCounts[name] == count, 'Review ' .. name .. ' count')
end
assert(finishParts == 510, 'Review finish part count')
for _, m in finishModels do
	m:PivotTo(m:GetPivot() - V(0, 0, 160))
end

local terrainFinish = {}
for _, p in world.LZU_Terrain.Terrain_Z6:GetChildren() do
	if p:IsA('BasePart') and p.Position.Z < -728 then
		table.insert(terrainFinish, p)
		local key = p.Color:ToHex():lower()
		local color = finishColors[key]
		assert(color, 'Unmapped terrain finish colour ' .. key)
		p.Color = C(color)
		p.Position = p.Position - V(0, 0, 160)
	end
end
assert(#terrainFinish == 60, 'Review terrain finish parts')

-- Recolour and move the terminal, its lens and the barrier together.
local terminalParts = 0
for _, d in terminal:GetDescendants() do
	if d:IsA('BasePart') then
		terminalParts += 1
		local key = d.Color:ToHex():lower()
		local color = terminalColors[key]
		assert(color, 'Unmapped terminal colour ' .. key)
		d.Color = C(color)
	end
end
assert(terminalParts == 163, 'Review terminal part count')
local shift = V(0, 0, 160)
terminal:PivotTo(terminal:GetPivot() - shift)
world.Grid:PivotTo(world.Grid:GetPivot() - shift)

movers.Parent = district
hall.Parent = world

local parts, models = 0, 0
for _, d in hall:GetDescendants() do
	if d:IsA('BasePart') then parts += 1 elseif d:IsA('Model') then models += 1 end
end
return {
	floor = #tail * 10,
	parts = parts,
	models = models,
	finish = finishParts + #terrainFinish,
	moverseven = #movers:GetChildren(),
	terminal = terminal:GetPivot().Position.Z,
	lens = lens:GetPivot().Position.Z,
	wall = wall.Position.Z,
	wake = wake:GetPivot().Position.Z,
}
