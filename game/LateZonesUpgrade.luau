-- One-time Edit command: expansion and variety pass for late zones (Laser Bus 4, Copper Forge 5, Glass Cache 6),
-- plus outer terrain & scenery for Coolant/Glitch beyond X = +-80 and DistrictLife animation script.
-- Already applied in Grow AI Team Create (placeId 75976558391798), saved as version 59 on 23 Dec 2026. Do NOT run again on v59+.
-- Prerequisite: Play stopped, workspace.NeuroGarden already contains LaserBus, CopperForge, GlassCache (v39+ geometry).
-- Run from Studio Command Bar or execute_luau in Edit mode. Does not publish.

do
local Run = game:GetService("RunService")
assert(Run:IsEdit(), "Run in Edit mode only")
local world = workspace:FindFirstChild("NeuroGarden")
assert(world, "NeuroGarden missing")
assert(world:FindFirstChild("LaserBus") and world:FindFirstChild("CopperForge") and world:FindFirstChild("GlassCache"), "Expected zones 4-6 already built")

local F, A, V, C = CFrame.new, CFrame.Angles, Vector3.new, Color3.fromHex
local pi = math.pi
local SM, NE, GL, MET = Enum.Material.SmoothPlastic, Enum.Material.Neon, Enum.Material.Glass, Enum.Material.Metal

local ctx = _G.__LZU
if not ctx then
	local festival = world:FindFirstChild("Festival")
	local moversRoot = festival:FindFirstChild("DistrictMovers")
	if not moversRoot then
		moversRoot = Instance.new("Folder")
		moversRoot.Name = "DistrictMovers"
		moversRoot.Parent = festival
	end
	local terrainRoot = world:FindFirstChild("LZU_Terrain")
	if not terrainRoot then
		terrainRoot = Instance.new("Model")
		terrainRoot.Name = "LZU_Terrain"
		terrainRoot.Parent = world
	end
	ctx = {
		F = F, A = A, V = V, C = C, pi = pi,
		SM = SM, NE = NE, GL = GL, MET = MET,
		world = world, festival = festival,
		moversRoot = moversRoot, terrainRoot = terrainRoot,
		counts = {}, missed = {}, built = 0, partsTotal = 0,
		tag = "setup", cell = 16,
		grid = {}, blockers = {},
		rows = {}, rowsByK = {}, islets = {},
	}
	_G.__LZU = ctx
end

-- @HELPERS_START
local F, A, V, C, pi = ctx.F, ctx.A, ctx.V, ctx.C, ctx.pi
local SM, NE, GL, MET = ctx.SM, ctx.NE, ctx.GL, ctx.MET

local function toCol(v)
	if typeof(v) == "Color3" then return v end
	return C((tostring(v):gsub("#", "")))
end
ctx.toCol = toCol

local ignoreIdxNames = {Grass = true, Clay = true, Undercut = true, Fringe = true, Measure = true, Lagoon = true, Cloud = true, Drift = true}
ctx.computeAABB = function(cf, s)
	local xv, yv, zv = cf.XVector, cf.YVector, cf.ZVector
	local hx, hy, hz = s.X * 0.5, s.Y * 0.5, s.Z * 0.5
	local ex = math.abs(xv.X) * hx + math.abs(yv.X) * hy + math.abs(zv.X) * hz
	local ey = math.abs(xv.Y) * hx + math.abs(yv.Y) * hy + math.abs(zv.Y) * hz
	local ez = math.abs(xv.Z) * hx + math.abs(yv.Z) * hy + math.abs(zv.Z) * hz
	local p = cf.Position
	return p.X - ex, p.X + ex, p.Y - ey, p.Y + ey, p.Z - ez, p.Z + ez
end

function ctx.addBlocker(x1, x2, y1, y2, z1, z2)
	local b = {x1, x2, y1, y2, z1, z2}
	local id = #ctx.blockers + 1
	ctx.blockers[id] = b
	local cxa, cxb = math.floor(x1 / 16), math.floor(x2 / 16)
	local cza, czb = math.floor(z1 / 16), math.floor(z2 / 16)
	for cx = cxa, cxb do
		for cz = cza, czb do
			local key = cx * 1000 + cz
			local bucket = ctx.grid[key]
			if not bucket then bucket = {} ctx.grid[key] = bucket end
			bucket[#bucket + 1] = id
		end
	end
end

function ctx.shouldIgnoreObstacle(q)
	if q:GetAttribute("LZUGround") then return true end
	if q.Transparency >= 1 then return true end
	if ignoreIdxNames[q.Name] then return true end
	if q.Position.Y < -21.3 and q.Size.Y < 0.8 then return true end
	if ctx.world.IslandBounds and q:IsDescendantOf(ctx.world.IslandBounds) then return true end
	return false
end

local seen = {}
local stamp = 0
function ctx.clearBounds(x1, x2, y1, y2, z1, z2, pad)
	pad = pad or 0
	local ax1, ax2, az1, az2 = x1 - pad, x2 + pad, z1 - pad, z2 + pad
	stamp += 1
	local cxa, cxb = math.floor(ax1 / 16), math.floor(ax2 / 16)
	local cza, czb = math.floor(az1 / 16), math.floor(az2 / 16)
	for cx = cxa, cxb do
		for cz = cza, czb do
			local bucket = ctx.grid[cx * 1000 + cz]
			if bucket then
				for i = 1, #bucket do
					local id = bucket[i]
					if seen[id] ~= stamp then
						seen[id] = stamp
						local b = ctx.blockers[id]
						if b and b[1] < ax2 and b[2] > ax1 and b[3] < y2 and b[4] > y1 and b[5] < az2 and b[6] > az1 then
							return false
						end
					end
				end
			end
		end
	end
	return true
end

function ctx.rebuildIndex()
	ctx.blockers = {}
	ctx.grid = {}
	local n = 0
	for _, q in ctx.world:GetDescendants() do
		if q:IsA("BasePart") and not ctx.shouldIgnoreObstacle(q) then
			if not (ctx.terrainRoot and q:IsDescendantOf(ctx.terrainRoot)) then
				local x1, x2, y1, y2, z1, z2 = ctx.computeAABB(q.CFrame, q.Size)
				ctx.addBlocker(x1, x2, y1, y2, z1, z2)
				n += 1
			end
		end
	end
	return n
end

function ctx.p(m, name, cf, x, y, z, color, mat, shape, alpha)
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CFrame = cf
	part.Size = V(x, y, z)
	part.Color = toCol(color)
	part.Material = mat or SM
	if shape then part.Shape = shape end
	if alpha ~= nil then part.Transparency = alpha elseif mat == GL then part.Transparency = 0.22 part.Reflectance = 0.08 end
	if mat == NE or mat == GL then
		part.CastShadow = false
	else
		part.CastShadow = math.max(x, y, z) >= 7 and math.min(x, y, z) >= 1.5
	end
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = m
	ctx.partsTotal += 1
	ctx.counts[ctx.tag] = (ctx.counts[ctx.tag] or 0) + 1
	return part
end

function ctx.cylY(m, name, base, lx, ly, lz, len, d, color, mat, alpha)
	return ctx.p(m, name, base * F(lx, ly, lz), d, len, d, color, mat, Enum.PartType.Cylinder, alpha)
end
function ctx.cylZ(m, name, base, lx, ly, lz, len, d, color, mat, alpha)
	return ctx.p(m, name, base * F(lx, ly, lz) * A(pi / 2, 0, 0), d, len, d, color, mat, Enum.PartType.Cylinder, alpha)
end
function ctx.cylX(m, name, base, lx, ly, lz, len, d, color, mat, alpha)
	return ctx.p(m, name, base * F(lx, ly, lz) * A(0, 0, pi / 2), d, len, d, color, mat, Enum.PartType.Cylinder, alpha)
end

function ctx.bar(m, name, a, b, w, color, mat, h)
	local delta = b - a
	local len = delta.Magnitude
	if len < 0.05 then return nil end
	return ctx.p(m, name, CFrame.lookAt((a + b) * 0.5, b), w, h or w, len, color, mat)
end

function ctx.traces(m, base, yOff, pts, color, w, lit)
	w = w or 0.55
	local mat = lit == false and SM or NE
	local lineH = 0.09
	for i = 1, #pts - 1 do
		local p1, p2 = pts[i], pts[i + 1]
		local delta = p2 - p1
		local len = delta.Magnitude
		if len >= w then
			local mid = (p1 + p2) * 0.5
			local angle = math.atan2(-delta.Y, delta.X)
			local line = ctx.p(m, "TraceLine", base * F(mid.X, yOff + 0.045, mid.Y) * A(0, angle, 0), len, lineH, w, color, mat)
			line:SetAttribute("LZUGround", true)
		end
	end
	for i, pt in ipairs(pts) do
		local d = (i == 1 or i == #pts) and w * 2.6 or w * 1.5
		local node = ctx.p(m, "TraceNode", base * F(pt.X, yOff + 0.09, pt.Y), d, 0.1, d, color, mat)
		node:SetAttribute("LZUGround", true)
	end
end

function ctx.groundBox(m, name, cf, x, y, z, color, mat)
	local part = ctx.p(m, name, cf, x, y, z, color, mat)
	part:SetAttribute("LZUGround", true)
	return part
end

function ctx.placeBounds(parent, name, b, pad, buildFn)
	pad = pad or 0.25
	local x1, x2, y1, y2, z1, z2 = b[1], b[2], b[3], b[4], b[5], b[6]
	if ctx.clearBounds(x1, x2, y1, y2, z1, z2, pad) then
		local m = Instance.new("Model")
		m.Name = name
		buildFn(m)
		ctx.addBlocker(x1, x2, y1, y2, z1, z2)
		m.Parent = parent
		ctx.built += 1
		return m
	end
	ctx.missed[name] = (ctx.missed[name] or 0) + 1
	return nil
end

-- Place a prop within physical AABB limits [minX,maxX] x [minZ,maxZ] (defaults: local box of +-searchR around o.x, o.z).
-- Candidate centers span the whole valid center range, closest to (o.x, o.z) first.
function ctx.place(parent, name, o, buildFn)
	local bw, bd, bh = o.bw, o.bd, o.bh
	local y = o.y or -22
	local pad = o.pad or 0.35
	local sr = o.searchR or 14
	local minX = o.minX or (o.x - sr)
	local maxX = o.maxX or (o.x + sr)
	local minZ = o.minZ or (o.z - sr)
	local maxZ = o.maxZ or (o.z + sr)
	local lx, lz = o.lx or 0, o.lz or -1
	local yawList = o.yaws or {o.yaw or 0}
	local cands = {}
	for _, yaw in ipairs(yawList) do
		local rot = CFrame.lookAt(V(0, y, 0), V(lx, y, lz)) * A(0, yaw, 0)
		local xv, zv = rot.XVector, rot.ZVector
		local ex = (bw * math.abs(xv.X) + bd * math.abs(zv.X)) * 0.5
		local ez = (bw * math.abs(xv.Z) + bd * math.abs(zv.Z)) * 0.5
		local loX, hiX = minX + ex, maxX - ex
		local loZ, hiZ = minZ + ez, maxZ - ez
		if loX <= hiX + 0.02 and loZ <= hiZ + 0.02 then
			local gx = o.gx or 7
			local gz = o.gz or 12
			for ix = 0, gx do
				for iz = 0, gz do
					local cx = loX + (hiX - loX) * (ix / gx)
					local cz = loZ + (hiZ - loZ) * (iz / gz)
					local dx, dz = cx - o.x, cz - o.z
					cands[#cands + 1] = {cx, cz, dx * dx + dz * dz, yaw, ex, ez}
				end
			end
		end
	end
	table.sort(cands, function(a, b) return a[3] < b[3] end)
	for i = 1, #cands do
		local c = cands[i]
		local px, pz = c[1], c[2]
		local cf = CFrame.lookAt(V(px, y, pz), V(px + lx, y, pz + lz)) * A(0, c[4], 0)
		if ctx.clearBounds(px - c[5], px + c[5], y + 0.06, y + bh, pz - c[6], pz + c[6], pad) then
			local m = Instance.new("Model")
			m.Name = name
			buildFn(m, cf, o)
			ctx.addBlocker(px - c[5], px + c[5], y + 0.06, y + bh, pz - c[6], pz + c[6])
			m.Parent = parent
			ctx.built += 1
			return m, cf
		end
	end
	if not o.silent then ctx.missed[name] = (ctx.missed[name] or 0) + 1 end
	return nil
end

function ctx.rowAtZ(z)
	local k = math.floor((-z) / 16 + 0.5)
	return ctx.rowsByK[k]
end

function ctx.groundAt(x, z)
	local ax = math.abs(x)
	local s = x >= 0 and 1 or -1
	local r = ctx.rowAtZ(z)
	if r and r.sides then
		local sideInfo = r.sides[s]
		if sideInfo then
			if ax >= 80 and ax < 120 then return sideInfo.topA end
			if sideInfo.hasB and ax >= 120 and ax <= sideInfo.bEnd then return sideInfo.topB end
		end
	elseif r then
		if ax >= 80 and ax < 120 then return r.topA end
		if r.hasB and ax >= 120 and ax <= r.bEnd then return r.topB end
	end
	for _, isl in ipairs(ctx.islets) do
		if math.abs(x - isl.x) <= isl.w * 0.5 and math.abs(z - isl.z) <= isl.d * 0.5 then
			return isl.y
		end
	end
	return nil
end

function ctx.placeOuter(parent, name, o, buildFn)
	local bw, bd, bh = o.bw, o.bd, o.bh
	local pad = o.pad or 0.4
	local minX = o.minX or (o.x - 10)
	local maxX = o.maxX or (o.x + 10)
	local minZ = o.minZ or (o.z - 10)
	local maxZ = o.maxZ or (o.z + 10)
	local lx, lz = o.lx or 0, o.lz or -1
	local yawList = o.yaws or {o.yaw or 0}
	local cands = {}
	for _, yaw in ipairs(yawList) do
		local rot = CFrame.lookAt(V(0, 0, 0), V(lx, 0, lz)) * A(0, yaw, 0)
		local xv, zv = rot.XVector, rot.ZVector
		local ex = (bw * math.abs(xv.X) + bd * math.abs(zv.X)) * 0.5
		local ez = (bw * math.abs(xv.Z) + bd * math.abs(zv.Z)) * 0.5
		local loX, hiX = minX + ex, maxX - ex
		local loZ, hiZ = minZ + ez, maxZ - ez
		if loX <= hiX + 0.01 and loZ <= hiZ + 0.01 then
			for ix = 0, 8 do
				for iz = 0, 10 do
					local px = loX + (hiX - loX) * (ix / 8)
					local pz = loZ + (hiZ - loZ) * (iz / 10)
					local dx, dz = px - o.x, pz - o.z
					cands[#cands + 1] = {px, pz, dx * dx + dz * dz, yaw, ex, ez}
				end
			end
		end
	end
	table.sort(cands, function(a, b) return a[3] < b[3] end)
	for _, c in ipairs(cands) do
		local px, pz = c[1], c[2]
		local gy = ctx.groundAt(px, pz)
		if gy then
			local flat = true
			for _, ox in ipairs({-c[5] * 0.9, c[5] * 0.9}) do
				for _, oz in ipairs({-c[6] * 0.9, c[6] * 0.9}) do
					if ctx.groundAt(px + ox, pz + oz) ~= gy then flat = false end
				end
			end
			if flat and ctx.clearBounds(px - c[5], px + c[5], gy + 0.06, gy + bh, pz - c[6], pz + c[6], pad) then
				local cf = CFrame.lookAt(V(px, gy, pz), V(px + lx, gy, pz + lz)) * A(0, c[4], 0)
				local m = Instance.new("Model")
				m.Name = name
				buildFn(m, cf, o)
				ctx.addBlocker(px - c[5], px + c[5], gy + 0.06, gy + bh, pz - c[6], pz + c[6])
				m.Parent = parent
				ctx.built += 1
				return m, cf
			end
		end
	end
	ctx.missed[name] = (ctx.missed[name] or 0) + 1
	return nil
end


-- Find a clear position for footprint (bw, bd, bh) inside limits without creating a Model.
function ctx.findSpot(o)
	local bw, bd, bh = o.bw, o.bd, o.bh
	local y = o.y or -22
	local pad = o.pad or 0.35
	local sr = o.searchR or 14
	local minX = o.minX or (o.x - sr)
	local maxX = o.maxX or (o.x + sr)
	local minZ = o.minZ or (o.z - sr)
	local maxZ = o.maxZ or (o.z + sr)
	local lx, lz = o.lx or 0, o.lz or -1
	local rot = CFrame.lookAt(V(0, y, 0), V(lx, y, lz))
	local xv, zv = rot.XVector, rot.ZVector
	local ex = (bw * math.abs(xv.X) + bd * math.abs(zv.X)) * 0.5
	local ez = (bw * math.abs(xv.Z) + bd * math.abs(zv.Z)) * 0.5
	local loX, hiX = minX + ex, maxX - ex
	local loZ, hiZ = minZ + ez, maxZ - ez
	if loX > hiX or loZ > hiZ then return nil end
	local cands = {}
	for ix = 0, 8 do
		for iz = 0, 10 do
			local cx = loX + (hiX - loX) * (ix / 8)
			local cz = loZ + (hiZ - loZ) * (iz / 10)
			local dx, dz = cx - o.x, cz - o.z
			cands[#cands + 1] = {cx, cz, dx * dx + dz * dz}
		end
	end
	table.sort(cands, function(a, b) return a[3] < b[3] end)
	for _, c in ipairs(cands) do
		if ctx.clearBounds(c[1] - ex, c[1] + ex, y + 0.06, y + bh, c[2] - ez, c[2] + ez, pad) then
			if o.block ~= false then ctx.addBlocker(c[1] - ex, c[1] + ex, y + 0.06, y + bh, c[2] - ez, c[2] + ez) end
			return c[1], c[2], y
		end
	end
	return nil
end

-- Exact-AABB placement: build prototype once at local origin, then position where exact geometry fits.
local function buildProtoAABB(buildFn, o)
	local proto = Instance.new("Model")
	buildFn(proto, CFrame.new(0, 0, 0), o)
	local localCfs, parts = {}, {}
	local lx1, lx2, ly1, ly2, lz1, lz2 = math.huge, -math.huge, math.huge, -math.huge, math.huge, -math.huge
	for _, d in proto:GetDescendants() do
		if d:IsA("BasePart") then
			parts[#parts + 1] = d
			localCfs[d] = d.CFrame
			local x1, x2, y1, y2, z1, z2 = ctx.computeAABB(d.CFrame, d.Size)
			if x1 < lx1 then lx1 = x1 end
			if x2 > lx2 then lx2 = x2 end
			if y1 < ly1 then ly1 = y1 end
			if y2 > ly2 then ly2 = y2 end
			if z1 < lz1 then lz1 = z1 end
			if z2 > lz2 then lz2 = z2 end
		end
	end
	if #parts == 0 then
		proto:Destroy()
		return nil
	end
	return proto, parts, localCfs, lx1, lx2, ly1, ly2, lz1, lz2
end

local function commitProto(parent, name, proto, parts, localCfs, cf, wx1, wx2, wy1, wy2, wz1, wz2)
	for _, part in ipairs(parts) do
		part.CFrame = cf * localCfs[part]
	end
	proto.Name = name
	proto.WorldPivot = cf
	proto.Parent = parent
	ctx.addBlocker(wx1, wx2, wy1, wy2, wz1, wz2)
	ctx.built += 1
	return proto, cf
end

local function rotOffsets(rot, lx1, lx2, lz1, lz2)
	local minX, maxX, minZ, maxZ = math.huge, -math.huge, math.huge, -math.huge
	for _, cx in ipairs({lx1, lx2}) do
		for _, cz in ipairs({lz1, lz2}) do
			local v = rot * V(cx, 0, cz)
			if v.X < minX then minX = v.X end
			if v.X > maxX then maxX = v.X end
			if v.Z < minZ then minZ = v.Z end
			if v.Z > maxZ then maxZ = v.Z end
		end
	end
	return minX, maxX, minZ, maxZ
end

function ctx.placeReal(parent, name, o, buildFn)
	local proto, parts, localCfs, lx1, lx2, ly1, ly2, lz1, lz2 = buildProtoAABB(buildFn, o)
	if not proto then return nil end
	local y = o.y or -22
	local pad = o.pad or 0.3
	local sr = o.searchR or 14
	local minX = o.minX or (o.x - sr)
	local maxX = o.maxX or (o.x + sr)
	local minZ = o.minZ or (o.z - sr)
	local maxZ = o.maxZ or (o.z + sr)
	local lx, lz = o.lx or 0, o.lz or -1
	local yawList
	if o.align == false then
		yawList = o.yaws or {o.yaw or 0}
	else
		if math.abs(lx) >= math.abs(lz) then lz = 0 lx = lx >= 0 and 1 or -1 else lx = 0 lz = lz >= 0 and 1 or -1 end
		yawList = o.yaws or {0, 0.16, -0.16}
	end
	local cands = {}
	for _, yaw in ipairs(yawList) do
		local rot = (CFrame.lookAt(V(0, 0, 0), V(lx, 0, lz)) * A(0, yaw, 0)).Rotation
		local ox1, ox2, oz1, oz2 = rotOffsets(rot, lx1, lx2, lz1, lz2)
		local loX, hiX = minX - ox1, maxX - ox2
		local loZ, hiZ = minZ - oz1, maxZ - oz2
		if loX <= hiX + 0.01 and loZ <= hiZ + 0.01 then
			local gx = o.gx or math.clamp(math.ceil((hiX - loX) / 2.2), 1, 26)
			local gz = o.gz or math.clamp(math.ceil((hiZ - loZ) / 2.2), 1, 48)
			for ix = 0, gx do
				for iz = 0, gz do
					local px = loX + (hiX - loX) * (ix / gx)
					local pz = loZ + (hiZ - loZ) * (iz / gz)
					local dx, dz = px - o.x, pz - o.z
					cands[#cands + 1] = {px, pz, dx * dx + dz * dz + math.abs(yaw) * 45, yaw, ox1, ox2, oz1, oz2, lx, lz}
				end
			end
		end
	end
	table.sort(cands, function(a, b) return a[3] < b[3] end)
	for _, c in ipairs(cands) do
		local wx1, wx2 = c[1] + c[5], c[1] + c[6]
		local wz1, wz2 = c[2] + c[7], c[2] + c[8]
		local wy2 = y + ly2
		local wyLow = o.air and (y + ly1) or math.max(y + 0.15, y + ly1)
		if ctx.clearBounds(wx1, wx2, wyLow, wy2, wz1, wz2, pad) then
			local rot = (CFrame.lookAt(V(0, 0, 0), V(c[9] or lx, 0, c[10] or lz)) * A(0, c[4], 0)).Rotation
			local cf = CFrame.new(c[1], y, c[2]) * rot
			local placed = commitProto(parent, name, proto, parts, localCfs, cf, wx1, wx2, wyLow, wy2, wz1, wz2)
			return placed
		end
	end
	proto:Destroy()
	ctx.missed[name] = (ctx.missed[name] or 0) + 1
	return nil
end

function ctx.placeOuterReal(parent, name, o, buildFn)
	local proto, parts, localCfs, lx1, lx2, ly1, ly2, lz1, lz2 = buildProtoAABB(buildFn, o)
	if not proto then return nil end
	local pad = o.pad or 0.35
	local minX = o.minX or (o.x - 14)
	local maxX = o.maxX or (o.x + 14)
	local minZ = o.minZ or (o.z - 12)
	local maxZ = o.maxZ or (o.z + 12)
	local lx, lz = o.lx or 0, o.lz or -1
	local yawList
	if o.align == false then
		yawList = o.yaws or {o.yaw or 0}
	else
		if math.abs(lx) >= math.abs(lz) then lz = 0 lx = lx >= 0 and 1 or -1 else lx = 0 lz = lz >= 0 and 1 or -1 end
		yawList = o.yaws or {0, pi / 2, -pi / 2}
	end
	local cands = {}
	for _, yaw in ipairs(yawList) do
		local rot = (CFrame.lookAt(V(0, 0, 0), V(lx, 0, lz)) * A(0, yaw, 0)).Rotation
		local ox1, ox2, oz1, oz2 = rotOffsets(rot, lx1, lx2, lz1, lz2)
		local loX, hiX = minX - ox1, maxX - ox2
		local loZ, hiZ = minZ - oz1, maxZ - oz2
		if loX <= hiX + 0.01 and loZ <= hiZ + 0.01 then
			local gx = math.clamp(math.ceil((hiX - loX) / 2.4), 1, 22)
			local gz = math.clamp(math.ceil((hiZ - loZ) / 2.4), 1, 40)
			for ix = 0, gx do
				for iz = 0, gz do
					local px = loX + (hiX - loX) * (ix / gx)
					local pz = loZ + (hiZ - loZ) * (iz / gz)
					local dx, dz = px - o.x, pz - o.z
					cands[#cands + 1] = {px, pz, dx * dx + dz * dz + (yaw ~= 0 and math.abs(yaw) * 10 or 0), yaw, ox1, ox2, oz1, oz2, lx, lz}
				end
			end
		end
	end
	table.sort(cands, function(a, b) return a[3] < b[3] end)
	for _, c in ipairs(cands) do
		local wx1, wx2 = c[1] + c[5], c[1] + c[6]
		local wz1, wz2 = c[2] + c[7], c[2] + c[8]
		local gy = ctx.groundAt(wx1, wz1) or ctx.groundAt(c[1], c[2])
		if gy then
			local flat = true
			for _, xx in ipairs({wx1 + 0.4, wx2 - 0.4}) do
				for _, zz in ipairs({wz1 + 0.4, wz2 - 0.4}) do
					if ctx.groundAt(xx, zz) ~= gy then flat = false end
				end
			end
			if flat and ctx.clearBounds(wx1, wx2, math.max(gy + 0.15, gy + ly1), gy + ly2, wz1, wz2, pad) then
				local rot = (CFrame.lookAt(V(0, 0, 0), V(c[9] or lx, 0, c[10] or lz)) * A(0, c[4], 0)).Rotation
				local cf = CFrame.new(c[1], gy, c[2]) * rot
				proto.WorldPivot = cf
				local placed = commitProto(parent, name, proto, parts, localCfs, cf, wx1, wx2, math.max(gy + 0.15, gy + ly1), gy + ly2, wz1, wz2)
				return placed
			end
		end
	end
	proto:Destroy()
	ctx.missed[name] = (ctx.missed[name] or 0) + 1
	return nil
end

function ctx.gridTries(xs, zs)
	local list = {}
	for ix = -4, 4 do
		for iz = -4, 4 do
			local dx, dz = ix * (xs or 2), iz * (zs or 2.5)
			list[#list + 1] = {dx, dz, dx * dx + dz * dz}
		end
	end
	table.sort(list, function(a, b) return a[3] < b[3] end)
	local out = {}
	for _, item in ipairs(list) do out[#out + 1] = {item[1], item[2]} end
	return out
end

function ctx.moverFolder(zoneName)
	local f = ctx.moversRoot:FindFirstChild(zoneName)
	if f then f:Destroy() end
	f = Instance.new("Folder")
	f.Name = zoneName
	f.Parent = ctx.moversRoot
	return f
end

function ctx.spinModel(folder, name, spinCf, speed, buildFn)
	local m = Instance.new("Model")
	m.Name = name
	local hub = ctx.p(m, "PivotHub", spinCf, 0.4, 0.4, 0.4, "FFFFFF", SM, nil, 1)
	buildFn(m, spinCf)
	m.PrimaryPart = hub
	m.WorldPivot = spinCf
	m:SetAttribute("Spin", speed)
	m.Parent = folder
	return m
end

function ctx.floatModel(folder, name, pos, phase, buildFn)
	local m = Instance.new("Model")
	m.Name = name
	local home = F(pos)
	local hub = ctx.p(m, "PivotHub", home, 0.4, 0.4, 0.4, "FFFFFF", SM, nil, 1)
	buildFn(m, home)
	m.PrimaryPart = hub
	m.WorldPivot = home
	m:SetAttribute("Float", phase or 1)
	m.Parent = folder
	return m
end

function ctx.ensureZoneContainer(name)
	local m = ctx.world:FindFirstChild(name)
	if m then m:Destroy() end
	m = Instance.new("Model")
	m.Name = name
	m.Parent = ctx.world
	return m
end

function ctx.smokeEmitter(host, colorA, colorB, sizeMin, sizeMax)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(toCol(colorA), toCol(colorB))
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.42),
		NumberSequenceKeypoint.new(0.6, 0.62),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.Size = NumberSequence.new(sizeMin or 5, sizeMax or 12)
	e.EmissionDirection = Enum.NormalId.Top
	e.Lifetime = NumberRange.new(2.8, 4.2)
	e.Rate = 3.5
	e.Speed = NumberRange.new(5, 8)
	e.SpreadAngle = Vector2.new(12, 12)
	e.Acceleration = V(1.2, 2, -0.8)
	e.RotSpeed = NumberRange.new(-18, 18)
	e.Parent = host
	return e
end

function ctx.sparkEmitter(host, colorA, colorB, rate, speed)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(toCol(colorA), toCol(colorB))
	e.LightEmission = 0.85
	e.LightInfluence = 0
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.45),
		NumberSequenceKeypoint.new(1, 0.05),
	})
	e.Lifetime = NumberRange.new(0.7, 1.5)
	e.Rate = rate or 8
	e.Speed = NumberRange.new((speed or 7) * 0.5, speed or 7)
	e.SpreadAngle = Vector2.new(55, 55)
	e.Acceleration = V(0, -8, 0)
	e.Parent = host
	return e
end

function ctx.moteEmitter(pos, colorA, colorB, size, rate, span)
	local parent = Instance.new("Part")
	parent.Name = "MoteCloud"
	parent.Anchored = true
	parent.CanCollide = false
	parent.CanTouch = false
	parent.CanQuery = false
	parent.CastShadow = false
	parent.Transparency = 1
	parent.Size = V(span or 22, (span or 22) * 0.6, span or 22)
	parent.Position = pos
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(toCol(colorA), toCol(colorB))
	e.LightEmission = 0.9
	e.LightInfluence = 0
	e.Size = NumberSequence.new(size * 0.5, size * 1.2)
	e.Lifetime = NumberRange.new(2.5, 4.5)
	e.Rate = rate or 5
	e.Speed = NumberRange.new(0.6, 1.8)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Rotation = NumberRange.new(0, 360)
	e.Parent = parent
	return parent
end

-- Monotonic push-apart pass to remove coplanar outward Block faces on our new parts.
function ctx.fixCoplanar(extraRoots)
	local roots = {ctx.terrainRoot, ctx.moversRoot}
	for _, m in ctx.world:GetChildren() do
		if m.Name:sub(1, 4) == "LZU_" and m ~= ctx.terrainRoot then table.insert(roots, m) end
	end
	if extraRoots then for _, r in ipairs(extraRoots) do table.insert(roots, r) end end
	local function isOurs(q)
		for _, r in ipairs(roots) do
			if r and (q == r or q:IsDescendantOf(r)) then return true end
		end
		return false
	end
	local shiftDir = {}
	local totalFixed = 0
	for pass = 1, 8 do
		local bins = {}
		local moves = {}
		for _, q in ctx.world:GetDescendants() do
			if q:IsA("BasePart") and q.Transparency < 1 and q.Shape == Enum.PartType.Block then
				local x, y, z = q.CFrame.XVector, q.CFrame.YVector, q.CFrame.ZVector
				local function aligned(v) return math.max(math.abs(v.X), math.abs(v.Y), math.abs(v.Z)) > .999999 end
				if aligned(x) and aligned(y) and aligned(z) then
					local s = q.Size
					local h = (x:Abs() * s.X + y:Abs() * s.Y + z:Abs() * s.Z) * .5
					local o = q.Position
					for _, spec in ipairs({{"X", "Y", "Z"}, {"Y", "X", "Z"}, {"Z", "X", "Y"}}) do
						local axis, i, j = spec[1], spec[2], spec[3]
						local axNum = (axis == "X") and 1 or (axis == "Y" and 2 or 3)
						for _, d in ipairs({-1, 1}) do
							local at = o[axis] + h[axis] * d
							local key = axis .. d .. "/" .. math.round(at * 100)
							local bin = bins[key]
							if not bin then bin = {} bins[key] = bin end
							local low, high = o[i] - h[i], o[i] + h[i]
							local bot, top = o[j] - h[j], o[j] + h[j]
							for _, entry in ipairs(bin) do
								local dx = math.min(high, entry[2]) - math.max(low, entry[1])
								local dy = math.min(top, entry[4]) - math.max(bot, entry[3])
								if dx > .007 and dy > .007 then
									local other = entry[5]
									local pOurs, oOurs = isOurs(q), isOurs(other)
									if pOurs or oOurs then
										local target = (pOurs and q) or other
										local dir = (target == q) and d or -d
										local keyP = target
										shiftDir[keyP] = shiftDir[keyP] or {}
										shiftDir[keyP][axNum] = shiftDir[keyP][axNum] or dir
										moves[target] = moves[target] or {0, 0, 0}
										moves[target][axNum] = moves[target][axNum] + shiftDir[keyP][axNum] * 0.09
									end
								end
							end
							bin[#bin + 1] = {low, high, bot, top, q}
						end
					end
				end
			end
		end
		local n = 0
		for part, off in moves do
			if part.Parent then
				part.Position = part.Position + V(off[1], off[2], off[3])
				n += 1
			end
		end
		totalFixed += n
		if n == 0 then break end
		task.wait()
	end
	return totalFixed
end
-- @HELPERS_END

if ctx.blockers and #ctx.blockers == 0 then ctx.rebuildIndex() end
game:GetService("Selection"):Set({})
end

do
local ctx = _G.__LZU
assert(ctx, "Run setup first")
local F, A, V, C, pi = ctx.F, ctx.A, ctx.V, ctx.C, ctx.pi
local SM, NE, GL, MET = ctx.SM, ctx.NE, ctx.GL, ctx.MET
local p, cylY, cylZ, cylX, bar = ctx.p, ctx.cylY, ctx.cylZ, ctx.cylX, ctx.bar
local lib = {}
ctx.lib = lib
ctx.tag = "lib"

-- Faceted diamond-cross-section spire with glowing corner edges and stepped tip.
function lib.crystalSpire(m, base, h, w, bodyCol, tipCol, edgeCol, glassBody)
	local shaftH = h * 0.76
	local d = base * A(0, pi / 4, 0)
	p(m, "CrystalCollar", d * F(0, 0.55, 0), w * 1.24, 1.3, w * 1.24, tipCol, SM)
	p(m, "CrystalShaft", d * F(0, shaftH * 0.5 + 0.2, 0), w, shaftH - 0.2, w, bodyCol, glassBody and GL or SM, nil, glassBody and 0.26 or nil)
	if glassBody then
		p(m, "CrystalCore", base * F(0, shaftH * 0.45, 0), w * 0.26, shaftH * 0.8, w * 0.26, edgeCol, NE)
	end
	for _, sx in ipairs({-1, 1}) do
		for _, sz in ipairs({-1, 1}) do
			p(m, "CrystalEdge", d * F(sx * w * 0.5, shaftH * 0.47 + 0.2, sz * w * 0.5), 0.28, shaftH * 0.9, 0.28, edgeCol, NE)
		end
	end
	local y = shaftH
	local stages = {{0.84, 0.07}, {0.6, 0.06}, {0.38, 0.05}, {0.18, 0.06}}
	for _, st in ipairs(stages) do
		local sh = h * st[2]
		p(m, "CrystalTip", d * F(0, y + sh * 0.5, 0), w * st[1], sh, w * st[1], tipCol, glassBody and GL or SM, nil, glassBody and 0.3 or nil)
		y += sh
	end
end

-- Organic cluster of tilted crystals on a low rock base. pal = {b1, b2, tip, edge, baseCol}.
function lib.crystalCluster(m, base, rng, pal, scale)
	scale = scale or 1
	p(m, "ClusterRock", base * F(0, 0.9 * scale, 0), 10 * scale, 2 * scale, 8 * scale, pal.baseCol or "1B2556", SM)
	p(m, "ClusterRock", base * A(0, 0.6, 0) * F(1.5 * scale, 1.1 * scale, -0.5 * scale), 7 * scale, 2.4 * scale, 7 * scale, pal.baseCol2 or "28377A", SM)
	local count = rng:NextInteger(4, 6)
	for i = 1, count do
		local a = (i / count) * pi * 2 + rng:NextNumber(-0.3, 0.3)
		local r = (i == 1 and 0 or rng:NextNumber(2.2, 4.6)) * scale
		local dx, dz = math.cos(a) * r, math.sin(a) * r
		local h = (i == 1 and rng:NextNumber(24, 36) or rng:NextNumber(10, 25)) * scale
		local w = (i == 1 and rng:NextNumber(3.6, 5.2) or rng:NextNumber(2.4, 4)) * scale
		local tiltOut = i == 1 and 0.06 or rng:NextNumber(0.1, 0.24)
		local sb = base * F(dx, 1.2 * scale, dz) * A(math.sin(a) * tiltOut, rng:NextNumber(0, 1.2), -math.cos(a) * tiltOut)
		local body = i % 2 == 1 and pal.b1 or pal.b2
		lib.crystalSpire(m, sb, h, w, body, pal.tip, pal.edge, pal.glass and i % 2 == 0)
	end
end

-- Capacitor bank with metallic tops and copper/gold busbars.
function lib.capacitorBank(m, base, rng, bodyCol, trimCol, glowCol, metalTop)
	p(m, "CapBase", base * F(0, 0.6, 0), 11, 1.4, 8, "232033", SM)
	p(m, "CapTrim", base * F(0, 1.4, 0), 11.3, 0.45, 8.3, trimCol, SM)
	local tops = {}
	for i = 1, 4 do
		local x = (i - 2.5) * 2.55
		local h = rng:NextNumber(4.5, 8.5)
		cylY(m, "CapBody", base, x, 1.6 + h * 0.5, 0, h, 2.2, bodyCol, SM)
		cylY(m, "CapRing", base, x, 1.6 + h * 0.62, 0, 0.5, 2.36, trimCol, SM)
		cylY(m, "CapCap", base, x, 1.6 + h + 0.3, 0, 0.65, 2.3, metalTop or "D8D4E8", MET)
		cylY(m, "CapGlow", base, x, 1.6 + h + 0.72, 0, 0.22, 1.5, glowCol, NE)
		table.insert(tops, {x, 1.6 + h + 1.05})
	end
	for i = 1, 3 do
		local y1, y2 = tops[i][2], tops[i + 1][2]
		p(m, "Busbar", base * F((tops[i][1] + tops[i + 1][1]) * 0.5, math.min(y1, y2) + 0.25, 0), 2.7, 0.35, 0.7, trimCol, MET)
	end
end

-- Roadside holographic/tech sign facing local -Z (viewer side).
function lib.holoSign(m, base, frameCol, panelCol, motifCol, motif)
	p(m, "SignFoot", base * F(0, 0.5, 0), 4.4, 1.2, 3.2, frameCol, SM)
	p(m, "SignPost", base * F(0, 2.8, 0), 0.9, 4, 0.9, frameCol, SM)
	local board = base * F(0, 6.4, 0) * A(-0.08, 0, 0)
	p(m, "SignBoard", board, 7.6, 4.6, 0.7, frameCol, SM)
	p(m, "SignPanel", board * F(0, 0, -0.42), 6.6, 3.6, 0.14, panelCol, SM)
	p(m, "SignTopBar", board * F(0, 2.45, -0.1), 7.9, 0.35, 0.85, motifCol, NE)
	if motif == "bars" then
		for i = 1, 3 do
			local w = ({3.8, 5.0, 2.8})[i]
			p(m, "SignGlyph", board * F(0, (2 - i) * 1.05, -0.56), w, 0.55, 0.12, motifCol, NE)
		end
	elseif motif == "chevron" then
		for _, s in ipairs({-1, 1}) do
			bar(m, "SignGlyph", (board * F(s * 1.1, 0.85, -0.56)).Position, (board * F(0, 0, -0.56)).Position, 0.42, motifCol, NE)
			bar(m, "SignGlyph", (board * F(s * 1.1, -0.85, -0.56)).Position, (board * F(0, 0, -0.56)).Position, 0.42, motifCol, NE)
		end
	else
		local d = board * F(0, 0, -0.56) * A(0, 0, pi / 4)
		for _, a in ipairs({0, pi / 2, pi, 3 * pi / 2}) do
			local seg = d * A(0, 0, a) * F(1.25, 0, 0) * A(0, 0, pi / 2)
			p(m, "SignGlyph", seg, 1.8, 0.36, 0.14, motifCol, NE)
		end
	end
end

function lib.lampPost(m, base, postCol, glowCol, accentCol, h)
	h = h or 11
	p(m, "LampBase", base * F(0, 0.6, 0), 2, 1.4, 2, accentCol, SM)
	p(m, "LampPost", base * F(0, h * 0.5 + 0.8, 0), 0.6, h, 0.6, postCol, SM)
	p(m, "LampCollar", base * F(0, h * 0.55, 0), 0.9, 0.5, 0.9, accentCol, SM)
	p(m, "LampArm", base * F(0, h + 0.7, -1.15), 0.5, 0.45, 2.5, postCol, SM)
	p(m, "LampShade", base * F(0, h + 0.3, -2.2), 1.9, 0.55, 1.9, postCol, SM)
	p(m, "LampLens", base * F(0, h - 0.25, -2.2), 1.35, 0.75, 1.35, glowCol, NE)
end

function lib.ingotStack(m, base, rng, copperCol, goldCol)
	p(m, "Pallet", base * F(0, 0.4, 0), 8.5, 0.9, 6.5, "3B2B26", SM)
	for layer = 1, 3 do
		local n = 4 - layer
		for i = 1, n do
			local x = (i - (n + 1) * 0.5) * 2.05
			local c = (layer == 3 or (i + layer) % 4 == 0) and goldCol or copperCol
			local b = base * F(x, 0.85 + (layer - 1) * 1.05, 0) * A(0, (layer % 2 == 0) and 0.06 or -0.05, 0)
			p(m, "Ingot", b * F(0, 0.42, 0), 1.85, 0.9, 5.2, c, MET)
			p(m, "IngotRidge", b * F(0, 0.98, 0), 1.45, 0.32, 4.6, c, MET)
		end
	end
end

function lib.crateStack(m, base, rng, bodyCol, trimCol, glowCol)
	local sizes = {{5.2, 4.2, 5.2, -1.2, 0}, {4.2, 3.4, 4.2, 3.2, 0.6}, {3.4, 2.8, 3.4, -0.8, 0.2}}
	for i, s in ipairs(sizes) do
		if i == 3 then
			local b = base * F(s[4], 4.1 + s[2] * 0.5, s[5]) * A(0, 0.22, 0)
			p(m, "Crate", b, s[1], s[2], s[3], bodyCol, SM)
			p(m, "CrateBand", b * F(0, s[2] * 0.2, 0), s[1] + 0.12, 0.45, s[3] + 0.12, trimCol, SM)
			p(m, "CrateLED", b * F(0, 0, -s[3] * 0.5 - 0.06), 1.4, 0.4, 0.12, glowCol, NE)
		else
			local b = base * F(s[4], s[2] * 0.5 - 0.1, s[5])
			p(m, "Crate", b, s[1], s[2], s[3], bodyCol, SM)
			p(m, "CrateBand", b * F(0, s[2] * 0.22, 0), s[1] + 0.14, 0.45, s[3] + 0.14, trimCol, SM)
			p(m, "CrateLED", b * F(0, 0, -s[3] * 0.5 - 0.06), 1.4, 0.4, 0.12, glowCol, NE)
		end
	end
end

-- Giant RAM stick standing upright. Length along local X, front = -Z.
function lib.ramModule(m, base, rng, pcbCol, chipCol, traceCol, len, pinCol)
	len = len or 26
	local T, H = 1.7, 8.5
	local y0 = 1.2
	pinCol = pinCol or "FFCC4D"
	-- Connector slot with latches.
	p(m, "SlotBase", base * F(0, 0.65, 0), len + 3, 1.6, 4.6, "141A3D", SM)
	p(m, "SlotGlow", base * F(0, 0.85, -2.36), len - 2, 0.32, 0.14, traceCol, NE)
	for _, s in ipairs({-1, 1}) do
		p(m, "Latch", base * F(s * (len * 0.5 + 0.9), 2.1, 0), 1.6, 2.6, 3.6, pinCol, MET)
	end
	-- PCB with bottom center notch (two lower wings + upper bridge).
	local wingW = (len - 1.6) * 0.5
	for _, s in ipairs({-1, 1}) do
		local cx = s * (0.8 + wingW * 0.5)
		p(m, "PCBWing", base * F(cx, y0 + 0.85, 0), wingW, 1.7, T, pcbCol, SM)
		for side = -1, 1 do
			for k = -3, 3 do
				local gx = cx + k * 1.35
				if math.abs(gx - cx) < wingW * 0.46 and math.abs(gx) > 1.25 then
					p(m, "GoldPin", base * F(gx, y0 + 1.15, side * (T * 0.5 + 0.08)), 0.78, 2.1, 0.14, pinCol, MET)
				end
			end
		end
	end
	local bridgeH = H - 1.7
	p(m, "PCBBridge", base * F(0, y0 + 1.7 + bridgeH * 0.5, 0), len, bridgeH, T, pcbCol, SM)
	-- Chips and pin ticks on both faces.
	local chips = 5
	local span = len - 5
	for side = -1, 1 do
		for i = 1, chips do
			local cx = (i - (chips + 1) * 0.5) * (span / chips)
			if math.abs(cx) > 1.6 then
				local cb = base * F(cx, y0 + 1.7 + bridgeH * 0.46, side * (T * 0.5 + 0.3))
				p(m, "RamChip", cb, 3.5, 3.6, 0.6, chipCol, SM)
				p(m, "ChipTick", base * F(cx, y0 + 1.7 + bridgeH * 0.46 + 2.05, side * (T * 0.5 + 0.25)), 3.6, 0.25, 0.5, pinCol, SM)
				p(m, "ChipLED", cb * F(1.15, -1.2, side * 0.36), 0.4, 0.32, 0.12, traceCol, NE)
			end
		end
		-- Circuit traces between chips and top spreader (thin, proud of PCB, recessed behind chips).
		local tz = side * (T * 0.5 + 0.05)
		p(m, "RamTrace", base * F(0, y0 + H - 0.85, tz), len - 2.5, 0.24, 0.1, traceCol, NE)
		for i = 0, chips do
			local cx = (i - chips * 0.5) * (span / chips) + 1.2
			p(m, "RamTraceV", base * F(cx, y0 + H - 1.62, tz), 0.22, 0.72, 0.1, traceCol, NE)
		end
	end
	-- Top glass spreader strip.
	p(m, "Spreader", base * F(0, y0 + H + 0.55, 0), len * 0.94, 1.2, 2.5, traceCol, GL, nil, 0.28)
	p(m, "SpreaderEdge", base * F(0, y0 + H + 0.55, -1.28), len * 0.92, 0.32, 0.14, traceCol, NE)
end

-- Glass-front server cabinet with glowing blades inside.
function lib.glassVault(m, base, rng, frameCol, glassCol, glowCol, h, accentCol)
	local w, d = 10, 7.5
	p(m, "VaultBase", base * F(0, 0.8, 0), w + 1.4, 1.8, d + 1.4, frameCol, SM)
	p(m, "VaultCap", base * F(0, h + 0.6, 0), w + 1.4, 1.4, d + 1.4, frameCol, SM)
	p(m, "VaultRim", base * F(0, h + 1.42, 0), w + 1.5, 0.32, d + 1.5, glowCol, NE)
	for _, sx in ipairs({-1, 1}) do
		for _, sz in ipairs({-1, 1}) do
			p(m, "VaultPost", base * F(sx * w * 0.5, h * 0.5 + 1, sz * d * 0.5), 1, h, 1, frameCol, SM)
		end
	end
	-- Glass front and sides (slightly inset from posts).
	p(m, "VaultGlassFront", base * F(0, h * 0.5 + 1, -d * 0.5 + 0.25), w - 1, h - 0.6, 0.32, glassCol, GL, nil, 0.2)
	for _, sx in ipairs({-1, 1}) do
		p(m, "VaultGlassSide", base * F(sx * (w * 0.5 - 0.25), h * 0.5 + 1, 0), 0.32, h - 0.6, d - 1, glassCol, GL, nil, 0.22)
	end
	p(m, "VaultBack", base * F(0, h * 0.5 + 1, d * 0.5 - 0.2), w - 1, h - 0.6, 0.6, frameCol, SM)
	local rows = math.floor((h - 2) / 2.3)
	local tones = {frameCol, accentCol or "2B3E8F", frameCol}
	for i = 1, rows do
		local y = 2.4 + (i - 1) * 2.3
		p(m, "ServerBlade", base * F(0, y, 0.2), w - 2.2, 1.45, d - 2.4, tones[(i - 1) % 3 + 1], SM)
		p(m, "BladeLED", base * F(-w * 0.14, y, -(d - 2.4) * 0.5 + 0.12), w * 0.36, 0.3, 0.16, glowCol, NE)
		p(m, "BladeDot", base * F(w * 0.3, y, -(d - 2.4) * 0.5 + 0.12), 0.45, 0.45, 0.18, i % 3 == 0 and "FFCC4D" or glowCol, NE)
	end
end

-- Giant CPU package with gold pins and glowing glass die.
function lib.cpuChip(m, base, rng, bodyCol, dieCol, traceCol, size, pinCol)
	size = size or 22
	pinCol = pinCol or "FFCC4D"
	p(m, "ChipSocket", base * F(0, 0.6, 0), size + 3.5, 1.4, size + 3.5, "141B3E", SM)
	p(m, "ChipBody", base * F(0, 2, 0), size, 2.4, size, bodyCol, SM)
	local pins = math.floor(size / 1.8)
	for i = 1, pins do
		local off = -size * 0.5 + (i - 0.5) * (size / pins) + 0.5
		for _, s in ipairs({-1, 1}) do
			p(m, "PinRow", base * F(off, 1.45, s * (size * 0.5 + 0.7)), 0.62, 0.5, 1.4, pinCol, MET)
			p(m, "PinRow", base * F(s * (size * 0.5 + 0.7), 1.45, off), 1.4, 0.5, 0.62, pinCol, MET)
		end
	end
	-- Rim frame and radiating traces.
	local topY = 3.2
	for _, s in ipairs({-1, 1}) do
		p(m, "ChipRim", base * F(0, topY + 0.25, s * (size * 0.5 - 0.7)), size, 0.5, 1.4, "AEB8D8", MET)
		p(m, "ChipRim", base * F(s * (size * 0.5 - 0.7), topY + 0.25, 0), 1.4, 0.5, size - 2.8, "AEB8D8", MET)
		for k = -1, 1 do
			local off = k * size * 0.24
			p(m, "ChipTrace", base * F(off, topY + 0.06, s * size * 0.3), 0.34, 0.12, size * 0.24, traceCol, NE)
			p(m, "ChipTrace", base * F(s * size * 0.3, topY + 0.06, off), size * 0.24, 0.12, 0.34, traceCol, NE)
		end
	end
	local d = size * 0.38
	p(m, "DieBezel", base * F(0, topY + 0.45, 0), d + 1.6, 0.9, d + 1.6, "1A2558", SM)
	p(m, "DieGlass", base * F(0, topY + 1.4, 0), d, 1.2, d, dieCol, GL, nil, 0.24)
	p(m, "DieCore", base * F(0, topY + 1.05, 0), d * 0.62, 0.6, d * 0.62, traceCol, NE)
end

-- Striped block hot air balloon. Local origin = bottom of basket.
function lib.balloon(m, base, cols, scale)
	scale = scale or 1
	local function s(n, x, y, z, w, h, d, col, mat)
		return p(m, n, base * F(x * scale, y * scale, z * scale), w * scale, h * scale, d * scale, col, mat or SM)
	end
	s("Basket", 0, 1.5, 0, 4.4, 3, 4.4, cols.basket or "8C4A24")
	s("BasketRim", 0, 2.85, 0, 4.7, 0.6, 4.7, cols.basketRim or "5C2E16")
	s("Burner", 0, 6.4, 0, 2.4, 1.2, 2.4, cols.burner or "FFB13B", NE)
	for _, sx in ipairs({-1, 1}) do
		for _, sz in ipairs({-1, 1}) do
			s("Rope", sx * 1.8, 4.5, sz * 1.8, 0.28, 3.6, 0.28, cols.rope or "4C3550")
		end
	end
	local widths = {4.8, 8.8, 11.6, 13.4, 13.4, 11.6, 8.8, 4.8}
	local stripe = cols.stripes
	for i, w in ipairs(widths) do
		local y = 8.4 + (i - 0.5) * 2.28
		local col = stripe[((i - 1) % #stripe) + 1]
		s("Sail", 0, y, 0, w, 2.28, w, col)
	end
	s("Crown", 0, 27.09, 0, 3, 0.9, 3, stripe[1])
end

function lib.cloudPuff(m, base, rng, scale, tint)
	scale = scale or 1
	local specs = {
		{0, 0, 0, 22, 9, 14},
		{-10, -1.5, 2, 14, 7, 11},
		{10.5, -1, -2, 15, 8, 12},
		{-3, 5, -1, 13, 6, 10},
		{6, 4, 3, 10, 5, 9},
	}
	for _, sp in ipairs(specs) do
		local part = p(m, "Cloud", base * F(sp[1] * scale, sp[2] * scale, sp[3] * scale), sp[4] * scale, sp[5] * scale, sp[6] * scale, tint or "F4FFFF", SM)
		part.CastShadow = false
	end
end

-- Spoked/segmented mechanical gear. base local Z = axle axis.
function lib.gearBody(m, base, radius, teeth, bodyCol, rimCol, hubCol, glowCol)
	cylZ(m, "GearDisc", base, 0, 0, 0, 2.6, radius * 1.82, bodyCol, SM)
	cylZ(m, "GearInner", base, 0, 0, 0, 3.2, radius * 1.26, rimCol, SM)
	cylZ(m, "GearHub", base, 0, 0, 0, 4.4, radius * 0.56, bodyCol, SM)
	cylZ(m, "GearAxle", base, 0, 0, 0, 5.2, radius * 0.24, hubCol, SM)
	if glowCol then
		for i = 1, 6 do
			local a = i * pi / 3
			cylZ(m, "GearBolt", base * A(0, 0, a), radius * 0.44, 0, -1.85, 0.7, radius * 0.13, glowCol, NE)
		end
	end
	for i = 1, teeth do
		local a = i * 2 * pi / teeth
		local tb = base * A(0, 0, a) * F(radius * 0.97, 0, 0)
		p(m, "GearTooth", tb, radius * 0.18, (2 * pi * radius * 0.9) / teeth * 0.72, 2.7, rimCol, SM)
	end
end

function ctx.spinGear(folder, name, centerCf, radius, speed, cols)
	local m
	ctx.spinModel(folder, name, centerCf, speed, function(mod, cf)
		lib.gearBody(mod, cf, radius, math.max(10, math.floor(radius * 0.85)), cols.body, cols.rim, cols.hub, cols.glow)
	end)
end

function ctx.spinFan(folder, name, centerCf, radius, speed, cols)
	ctx.spinModel(folder, name, centerCf, speed, function(m, base)
		cylZ(m, "FanHub", base, 0, 0, 0, 3.4, radius * 0.36, cols.hub, SM)
		cylZ(m, "FanCap", base, 0, 0, -1.9, 0.8, radius * 0.2, cols.glow, NE)
		local blades = 5
		for i = 1, blades do
			local a = (i - 1) * 2 * pi / blades
			local bb = base * A(0, 0, a) * F(radius * 0.56, 0, 0) * A(0.42, 0, 0)
			p(m, "FanBlade", bb, radius * 0.66, radius * 0.28, 0.5, cols.blade, SM)
			p(m, "FanTip", base * A(0, 0, a) * F(radius * 0.85, 0, 0) * A(0.42, 0, 0), radius * 0.14, radius * 0.29, 0.54, cols.glow, NE)
		end
	end)
end

-- Mount bezel behind a spinning rotor (place at rotorCf * F(0, 0, 1.8)). Local Z = axle.
function lib.fanFrame(m, frameCf, radius, ringCol, trimCol)
	local r = radius
	for _, sx in ipairs({-1, 1}) do
		p(m, "FanBezel", frameCf * F(sx * (r + 0.8), 0, 1.6), 1.8, 2 * r + 3.2, 3.4, ringCol, SM)
		p(m, "FanBezel", frameCf * F(0, sx * (r + 0.8), 1.6), 2 * r - 0.4, 1.8, 3.4, ringCol, SM)
	end
	p(m, "FanTrim", frameCf * F(0, r + 1.75, 1.6), r * 1.4, 0.3, 3.5, trimCol, NE)
end

end

do
local ctx = _G.__LZU
assert(ctx and ctx.lib, "Run lib first")
local F, A, V, pi = ctx.F, ctx.A, ctx.V, ctx.pi
local SM, NE, GL, MET = ctx.SM, ctx.NE, ctx.GL, ctx.MET
local p, cylY, cylZ, cylX, bar = ctx.p, ctx.cylY, ctx.cylZ, ctx.cylX, ctx.bar
local lib = ctx.lib

-- Blocky stylized tree like Zone 1 canyon trees.
function lib.blockTree(m, base, trunkCol, leaf1, leaf2, scale)
	scale = scale or 1
	local function t(n, x, y, z, w, h, d, c)
		p(m, n, base * F(x * scale, y * scale, z * scale), w * scale, h * scale, d * scale, c, SM)
	end
	t("Trunk", 0, 3.6, 0, 1.8, 7.6, 1.8, trunkCol or "7D4328")
	t("Leaves", 0, 7.4, 0, 7.6, 2.4, 7.2, leaf1)
	t("Leaves", 0, 9.4, 0, 9.2, 2.6, 8.6, leaf1)
	t("Leaves", 0.6, 11.6, -0.4, 6.4, 2.2, 6.2, leaf2)
	t("Crown", 0.3, 13.2, -0.2, 4.2, 1.6, 4.2, leaf2)
	t("Branch", 3.1, 8.2, 1.4, 4.2, 3.2, 4, leaf2)
end

-- Pipe manifold with valves and gauge on a base pad.
function lib.pipeRig(m, base, pipeCol, frameCol, valveCol, glowCol)
	p(m, "PipePad", base * F(0, 0.6, 0), 13, 1.4, 10, frameCol, SM)
	-- Two horizontal pipes running along local X with elbow risers.
	for _, zoff in ipairs({-2.4, 2.4}) do
		cylX(m, "MainPipe", base, 0, 3.6, zoff, 11, 2.6, pipeCol, SM)
		for _, xoff in ipairs({-3.6, 3.6}) do
			cylY(m, "PipeCollar", base, xoff, 3.6, zoff, 2.9, 3.1, valveCol, SM)
		end
		-- Valve wheel on top (vertical cylinder ring + spokes).
		cylY(m, "ValveStem", base, 0, 5.6, zoff, 2.2, 0.7, frameCol, MET)
		cylY(m, "ValveWheel", base, 0, 6.8, zoff, 0.5, 2.6, valveCol, SM)
	end
	-- Pressure tank & gauge box on side.
	cylY(m, "AirTank", base, 4.2, 4.8, 0, 6.4, 3.4, pipeCol, SM)
	p(m, "GaugeBox", base * F(-4.6, 3.6, 0), 2.2, 3.2, 2.4, frameCol, SM)
	p(m, "GaugeGlow", base * F(-4.6, 3.8, -1.25), 1.4, 1.4, 0.16, glowCol, NE)
end

-- Cooling tower with top basin; returns horizontal fan CFrame (local Z up) for spinFan mover.
function lib.coolingTowerStatic(m, base, h, bodyCol, trimCol, glowCol)
	local tiers = {{0, 0.2, 11.5, bodyCol}, {0.2, 0.45, 10.4, bodyCol}, {0.45, 0.7, 9.4, bodyCol}, {0.7, 1, 10.8, bodyCol}}
	for i, tr in ipairs(tiers) do
		local y1, y2 = h * tr[1], h * tr[2]
		local d = tr[3]
		cylY(m, "TowerTier", base, 0, (y1 + y2) * 0.5, 0, y2 - y1 + 0.2, d, tr[4], SM)
	end
	cylY(m, "TowerLip", base, 0, h - 0.4, 0, 1.6, 11.6, trimCol, SM)
	cylY(m, "TowerBasin", base, 0, h + 0.15, 0, 0.4, 9.4, "153A5E", SM)
	p(m, "TowerBand", base * F(0, h * 0.32, -5.2), 3.4, 0.7, 0.3, glowCol, NE)
	p(m, "TowerBand", base * F(0, h * 0.32, 5.2), 3.4, 0.7, 0.3, glowCol, NE)
	local topPos = (base * F(0, h + 1.35, 0)).Position
	return CFrame.new(topPos) * A(-pi / 2, 0, 0)
end

-- OS window billboard with titlebar, buttons, geometric warning triangle and bars.
function lib.pixelWindow(m, base, w, h, bodyCol, frameCol, warnCol, accentCol)
	local hw = w * 0.5
	for _, sx in ipairs({-1, 1}) do
		p(m, "WinLeg", base * F(sx * hw * 0.55, 3, 0), 1.6, 6.2, 1.6, frameCol, SM)
	end
	p(m, "WinBase", base * F(0, 0.7, 0), w * 0.75, 1.6, 4.5, frameCol, SM)
	local board = base * F(0, h * 0.5 + 5.5, 0)
	p(m, "WinBody", board, w, h, 1.6, bodyCol, SM)
	p(m, "Titlebar", board * F(0, h * 0.5 - 1.6, -0.92), w + 0.2, 3.2, 0.3, accentCol, SM)
	for i = 0, 2 do
		p(m, "WinDot", board * F(w * 0.5 - 2 - i * 2, h * 0.5 - 1.6, -1.12), 1.1, 1.1, 0.14, i == 2 and warnCol or "FFF6C8", NE)
	end
	-- Warning triangle from 3 bars on front panel.
	local top = (board * F(0, 1.6, -1)).Position
	local left = (board * F(-3.6, -2.6, -1)).Position
	local right = (board * F(3.6, -2.6, -1)).Position
	bar(m, "TriEdge", top, left, 0.65, warnCol, NE)
	bar(m, "TriEdge", top, right, 0.65, warnCol, NE)
	bar(m, "TriEdge", left, right, 0.65, warnCol, NE)
	p(m, "TriMark", board * F(0, -1, -1.05), 0.65, 2.4, 0.2, warnCol, NE)
	p(m, "TriDot", board * F(0, -2.6, -1.05), 0.65, 0.65, 0.2, warnCol, NE)
	p(m, "WinCodeBar", board * F(-w * 0.32, -h * 0.28, -0.95), w * 0.18, 0.8, 0.2, accentCol, SM)
	p(m, "WinCodeBar", board * F(w * 0.32, -h * 0.28, -0.95), w * 0.18, 0.8, 0.2, accentCol, SM)
end

end

do
local ctx = _G.__LZU
assert(ctx, "Run setup first")
local C = ctx.C
ctx.tag = "recolor"
local world = ctx.world

-- Restore any previously recolored parts so this step is idempotent.
for _, q in world:GetDescendants() do
	if q:IsA("BasePart") then
		local old = q:GetAttribute("PreLZUColor")
		if old then q.Color = C(old) end
	end
end

local function setCol(q, hex)
	if q.Color:ToHex():lower() ~= hex:lower() then
		if not q:GetAttribute("PreLZUColor") then q:SetAttribute("PreLZUColor", q.Color:ToHex()) end
		q.Color = C(hex)
	end
end

local bankTouched, towerTouched = 0, 0
for _, q in world:GetDescendants() do
	if q:IsA("BasePart") then
		local zp = -q.Position.Z
		local n = q.Name
		local xSide = q.Position.X > 0 and 1 or -1
		local isBank = (n == "Clay" or n == "Undercut" or n == "Fringe" or n == "Upper bank" or n == "Upper turf" or (n == "Grass" and q.Position.Y > 20))
		if isBank and not q:IsDescendantOf(ctx.terrainRoot) then
			if zp >= 328 and zp < 440 then
				if n == "Clay" then
					setCol(q, (math.floor(q.Position.Y / 4) + math.floor(zp / 4) + (xSide > 0 and 0 or 1)) % 2 == 0 and "2D1B3D" or "3B224D")
				elseif n == "Undercut" then
					setCol(q, math.floor(zp / 8) % 2 == 0 and "261736" or "352044")
				elseif n == "Grass" then
					setCol(q, "E5233D")
				elseif n == "Fringe" then
					setCol(q, math.floor(q.Position.Z / 4) % 2 == 0 and "FF3B55" or "FF7847")
				elseif n == "Upper bank" then
					setCol(q, "291837")
				elseif n == "Upper turf" then
					setCol(q, "FF6A3D")
				end
				bankTouched += 1
			elseif zp >= 440 and zp < 568 then
				if n == "Clay" then
					setCol(q, (math.floor(q.Position.Y / 4) + math.floor(zp / 4) + (xSide > 0 and 0 or 1)) % 2 == 0 and "2A2530" or "332B38")
				elseif n == "Undercut" then
					setCol(q, math.floor(zp / 8) % 2 == 0 and "241F2A" or "2D2632")
				elseif n == "Grass" then
					setCol(q, math.floor((zp + 8) / 16) % 2 == 0 and "2F2A38" or "3A3344")
				elseif n == "Fringe" then
					setCol(q, math.floor(q.Position.Z / 4) % 2 == 0 and "FFAC23" or "EF7423")
				elseif n == "Upper bank" then
					setCol(q, "241F2B")
				elseif n == "Upper turf" then
					setCol(q, math.floor(zp / 16) % 2 == 0 and "B86824" or "D47E2C")
				end
				bankTouched += 1
			elseif zp >= 568 and zp < 728 then
				if n == "Clay" then
					setCol(q, (math.floor(q.Position.Y / 4) + math.floor(zp / 4) + (xSide > 0 and 0 or 1)) % 2 == 0 and "182048" or "222C63")
				elseif n == "Undercut" then
					setCol(q, math.floor(zp / 8) % 2 == 0 and "141B3E" or "1B2452")
				elseif n == "Grass" then
					setCol(q, math.floor((zp + 8) / 16) % 2 == 0 and "283B8C" or "2F459E")
				elseif n == "Fringe" then
					setCol(q, math.floor(q.Position.Z / 4) % 2 == 0 and "49EAFF" or "DBFFFF")
				elseif n == "Upper bank" then
					setCol(q, "1B2556")
				elseif n == "Upper turf" then
					setCol(q, math.floor(zp / 16) % 2 == 0 and "6B5CE7" or "8577F5")
				end
				bankTouched += 1
			end
		end
		-- Harmonise leftover city towers inside Laser Bus to graphite with red/gold LEDs.
		if n == "Tile" and zp >= 328 and zp < 440 and (q:IsDescendantOf(world.Festival.WestCity) or q:IsDescendantOf(world.Festival.EastCity)) then
			if q.Size.Y > 3.5 then
				setCol(q, math.floor(zp / 8) % 2 == 0 and "231D36" or "2D2242")
			else
				setCol(q, math.floor(q.Position.Y / 3) % 2 == 0 and "FFB525" or "FF4735")
			end
			towerTouched += 1
		end
	end
end

task.wait()
end

do
local ctx = _G.__LZU
assert(ctx and ctx.rowsByK, "Run setup first")
local F, V = ctx.F, ctx.V
local SM, NE = ctx.SM, ctx.NE
local p = ctx.p
ctx.tag = "terrain"

local pal = {
	[2] = {cA = {"1B6B8C", "2182A8"}, cB = {"175B7A", "1C6F92"}, rock = "2A4666", rock2 = "356188", band = "2C6F99", trace = "7CF5FF", accent = "FFCF5A", topA = 26},
	[3] = {cA = {"5B34A6", "6D40C2"}, cB = {"4F2B94", "5E35AD"}, rock = "362062", rock2 = "462B7A", band = "7B3CC2", trace = "FF5BE1", accent = "63F6FF", topA = 25},
	[4] = {cA = {"4A1F3D", "5B2548"}, cB = {"3E1934", "4D1E3F"}, rock = "2A1838", rock2 = "382046", band = "7E2344", trace = "FF3B4E", accent = "FFB525", topA = 27},
	[5] = {cA = {"3B2F35", "4A383C"}, cB = {"322830", "3F3138"}, rock = "25202B", rock2 = "312832", band = "7A4422", trace = "FF9E2C", accent = "FFC84D", topA = 25},
	[6] = {cA = {"1E2A5E", "28377A"}, cB = {"1A244F", "222E66"}, rock = "141C42", rock2 = "1C2759", band = "35459E", trace = "49EAFF", accent = "9D8CFF", topA = 27},
}

local function zoneOf(zp)
	if zp < 232 then return 2 elseif zp < 328 then return 3 elseif zp < 440 then return 4 elseif zp < 568 then return 5 else return 6 end
end

-- Container models per zone inside LZU_Terrain (idempotent rebuild).
for z = 2, 6 do
	local old = ctx.terrainRoot:FindFirstChild("Terrain_Z" .. z)
	if old then old:Destroy() end
	local m = Instance.new("Model")
	m.Name = "Terrain_Z" .. z
	m.Parent = ctx.terrainRoot
end

-- Precompute run layout per side for k = 10..45 (zc = -16k covers -152..-728).
ctx.rows = {}
ctx.rowsByK = {}
local runsBySide = {}
for _, s in ipairs({-1, 1}) do
	local rng = Random.new(s > 0 and 4021 or 9043)
	local layout = {}
	local k = 10
	local runIdx = 0
	while k <= 45 do
		runIdx += 1
		local len = rng:NextInteger(3, 6)
		local hasB = (runIdx % 5 ~= 4)
		local bEnd = ({144, 152, 160, 168})[rng:NextInteger(1, 4)]
		local drop = ({11, 13, 15})[rng:NextInteger(1, 3)]
		for kk = k, math.min(45, k + len - 1) do
			layout[kk] = {hasB = hasB, bEnd = bEnd, drop = drop, runId = runIdx}
		end
		k += len
	end
	runsBySide[s] = layout
end

local rng = Random.new(7788)
local traceGroup = Instance.new("Model")
traceGroup.Name = "OuterTraces"

local bottomA, bottomB, bottomIslet = -43.2, -43.8, -43.4
for s = -1, 1, 2 do
	local layout = runsBySide[s]
	for k = 10, 45 do
		local zc = -16 * k
		local zp = -zc
		local z = zoneOf(zp)
		local cfg = pal[z]
		local L = layout[k]
		local topA = cfg.topA
		local topB = topA - L.drop
		local m = ctx.terrainRoot:FindFirstChild("Terrain_Z" .. z)
		local sideTag = s > 0 and "E" or "W"

		-- Store row info once (outer bounds = max of both sides later for lookup; store per-side table).
		local rowInfo = ctx.rowsByK[k]
		if not rowInfo then
			rowInfo = {k = k, zc = zc, z = z, topA = topA, sides = {}}
			ctx.rowsByK[k] = rowInfo
			ctx.rows[#ctx.rows + 1] = rowInfo
		end
		rowInfo.sides[s] = {topA = topA, hasB = L.hasB, bEnd = L.bEnd, topB = topB, runId = L.runId}

		-- Terrace A caps (X 80..120, 5 tiles of 8 wide x 2 tiles deep).
		for xi = 0, 4 do
			local xc = s * (84 + xi * 8)
			for zi = 0, 1 do
				local zt = zc + (zi == 0 and 4 or -4)
				ctx.groundBox(m, "CapA", F(xc, topA - 1.1, zt), 8, 2.2, 8, cfg.cA[(xi + zi + k) % 2 + 1], SM)
			end
		end
		-- Terrace A core and strata band (touching opposite faces, never same-plane overlap).
		local coreTop = topA - 2.2
		local aRockTop = coreTop - 3.5
		local coreH = aRockTop - bottomA
		ctx.groundBox(m, "CoreA", F(s * 100, bottomA + coreH * 0.5, zc), 39, coreH, 16, k % 2 == 0 and cfg.rock or cfg.rock2, SM)
		ctx.groundBox(m, "BandA", F(s * 100, coreTop - 1.75, zc), 40, 3.5, 16, cfg.band, SM)

		-- Outer edge dashed accent trim on Terrace A.
		ctx.groundBox(m, "TrimA", F(s * 119.55, topA + 0.05, zc), 0.42, 0.1, 14.8, cfg.trace, NE)

		if L.hasB then
			local nTiles = math.floor((L.bEnd - 120) / 8)
			for xi = 0, nTiles - 1 do
				local xc = s * (124 + xi * 8)
				for zi = 0, 1 do
					local zt = zc + (zi == 0 and 4 or -4)
					ctx.groundBox(m, "CapB", F(xc, topB - 1.1, zt), 8, 2.2, 8, cfg.cB[(xi + zi + k + 1) % 2 + 1], SM)
				end
			end
			local bCoreTop = topB - 2.2
			local bRockTop = bCoreTop - 3
			local bCoreH = bRockTop - bottomB
			-- Core B overlaps slightly under Terrace A so there is no seam at X=120.
			local xInner = 118
			local xOuter = L.bEnd - 0.5
			local cxMid = (xInner + xOuter) * 0.5
			ctx.groundBox(m, "CoreB", F(s * cxMid, bottomB + bCoreH * 0.5, zc), xOuter - xInner, bCoreH, 15.6, k % 2 == 0 and cfg.rock2 or cfg.rock, SM)
			local bandInner, bandOuter = 119.8, L.bEnd
			local bBandW = bandOuter - bandInner
			ctx.groundBox(m, "BandB", F(s * (bandInner + bandOuter) * 0.5, bCoreTop - 1.5, zc), bBandW, 3, 16, cfg.band, SM)
			ctx.groundBox(m, "TrimB", F(s * (L.bEnd - 0.45), topB + 0.05, zc), 0.42, 0.1, 14.8, cfg.accent, NE)
		else
			-- Exposed outer cliff of Terrace A gets vertical strata ribs.
			for r = -1, 1 do
				local zr = zc + r * 5
				local h = topA - 6
				p(m, "CliffRib", F(s * 120.15, 2 + h * 0.5, zr), 0.6, h, 2.2, cfg.band, SM)
			end
		end
	end

	-- Tag all plain part() objects above (ribs) as ground so props ignore them, and clean helper flag.
	task.wait()
end

-- Fix any ribs accidentally created without LZUGround flag.
for _, q in ctx.terrainRoot:GetDescendants() do
	if q:IsA("BasePart") and not q:GetAttribute("LZUGround") then q:SetAttribute("LZUGround", true) end
end

-- Detached islets in B-gaps and beyond B runs (ground for extra props).
ctx.islets = {}
for _, s in ipairs({-1, 1}) do
	local candidates = {}
	for k = 10, 45, 2 do
		local r = ctx.rowsByK[k].sides[s]
		if not r.hasB then
			table.insert(candidates, {x = s * (144 + (k % 3) * 4), z = -16 * k, w = 24, d = 24, y = 16 + (k % 4), maxB = r.bEnd})
		else
			table.insert(candidates, {x = s * (r.bEnd + 20), z = -16 * k + 4, w = 24, d = 24, y = r.topB + 2, maxB = r.bEnd})
		end
	end
	local made = 0
	for i, c in ipairs(candidates) do
		if made >= 4 then break end
		local ok = true
		-- Check against rows (must not touch Terrace A/B land) and existing islets.
		for k = 10, 45 do
			local rk = ctx.rowsByK[k].sides[s]
			local z1, z2 = c.z - c.d * 0.5, c.z + c.d * 0.5
			local rz1, rz2 = rk and (-16 * k - 8) or 0, (-16 * k + 8)
			if z2 > rz1 - 1 and z1 < rz2 + 1 then
				local maxLand = 120
				if rk.hasB then maxLand = rk.bEnd end
				local cInner = math.abs(c.x) - c.w * 0.5
				if cInner < maxLand + 2 then ok = false break end
			end
		end
		for _, isl in ipairs(ctx.islets) do
			if math.abs(isl.x - c.x) < (isl.w + c.w) * 0.5 + 4 and math.abs(isl.z - c.z) < (isl.d + c.d) * 0.5 + 4 then ok = false break end
		end
		if ok then
			local z = zoneOf(-c.z)
			local cfg = pal[z]
			local m = ctx.terrainRoot:FindFirstChild("Terrain_Z" .. z)
			local nTiles = math.floor(c.w / 8)
			for xi = 0, nTiles - 1 do
				for zi = 0, nTiles - 1 do
					local xt = c.x - c.w * 0.5 + 4 + xi * 8
					local zt = c.z - c.d * 0.5 + 4 + zi * 8
					ctx.groundBox(m, "IsletCap", F(xt, c.y - 1.1, zt), 8, 2.2, 8, cfg.cA[(xi + zi) % 2 + 1], SM)
				end
			end
			local ch = (c.y - 5.0) - bottomIslet
			ctx.groundBox(m, "IsletRock", F(c.x, bottomIslet + ch * 0.5, c.z), c.w - 1.2, ch, c.d - 1.2, cfg.rock, SM)
			ctx.groundBox(m, "IsletBand", F(c.x, c.y - 2.2 - 1.4, c.z), c.w - 0.4, 2.8, c.d - 0.4, cfg.band, SM)
			ctx.islets[#ctx.islets + 1] = c
			made += 1
		end
	end
end

-- Ground circuit traces on Terrace A within individual run spans.
for s = -1, 1, 2 do
	local layout = runsBySide[s]
	local k = 10
	while k <= 45 do
		local runId = layout[k].runId
		local startK = k
		while k <= 45 and layout[k].runId == runId do k += 1 end
		local endK = k - 1
		local zTop = -16 * startK + 6
		local zBot = -16 * endK - 6
		local midZ = (zTop + zBot) * 0.5
		local zp = -midZ
		local z = zoneOf(zp)
		local cfg = pal[z]
		local gy = cfg.topA
		local m = traceGroup
		local xLane = s * 87
		local xLane2 = s * 111
		-- Only draw along X strip clear of inner props roughly; traces are LZUGround anyway.
		ctx.traces(m, F(0, gy, 0), 0.05, {
			Vector2.new(xLane, zTop), Vector2.new(xLane, midZ - 4),
			Vector2.new(xLane + s * 6, midZ + 2), Vector2.new(xLane + s * 6, zBot),
		}, cfg.trace, 0.5, true)
		ctx.traces(m, F(0, gy, 0), 0.05, {
			Vector2.new(xLane2, zBot), Vector2.new(xLane2, midZ + 5),
			Vector2.new(xLane2 - s * 5, midZ), Vector2.new(xLane2 - s * 5, zTop),
		}, cfg.accent, 0.45, true)
	end
end
traceGroup.Parent = ctx.terrainRoot

-- Override groundAt to use per-side row data.
function ctx.groundAt(x, z)
	local ax = math.abs(x)
	local s = x >= 0 and 1 or -1
	local r = ctx.rowAtZ(z)
	if r and r.sides then
		local sideInfo = r.sides[s]
		if sideInfo then
			if ax >= 80 and ax < 120 then return sideInfo.topA end
			if sideInfo.hasB and ax >= 120 and ax <= sideInfo.bEnd then return sideInfo.topB end
		end
	end
	for _, isl in ipairs(ctx.islets) do
		if math.abs(x - isl.x) <= isl.w * 0.5 and math.abs(z - isl.z) <= isl.d * 0.5 then
			return isl.y
		end
	end
	return nil
end

end

do
local ctx = _G.__LZU
assert(ctx and ctx.lib and ctx.lib.coolingTowerStatic, "Run lib2 first")
local F, A, V, pi = ctx.F, ctx.A, ctx.V, ctx.pi
local SM, NE, GL, MET = ctx.SM, ctx.NE, ctx.GL, ctx.MET
local lib = ctx.lib
local world = ctx.world

-- Outer props ONLY on outer terrain (X >= 80) and outer sky for Z2 Coolant and Z3 Glitch.
-- Inner canyons of Z1-Z3 are untouched.
for _, spec in ipairs({
	{key = "z2", modelName = "LZU_CoolantRim", moverName = "Movers_Z2", zLo = -231.5, zHi = -152.5, kMin = 10, kMax = 14, zone = 2},
	{key = "z3", modelName = "LZU_GlitchRim", moverName = "Movers_Z3", zLo = -327.5, zHi = -232.5, kMin = 15, kMax = 20, zone = 3},
}) do
	ctx.tag = spec.key
	ctx.counts[spec.key] = 0
	ctx.missed = {}
	local root = ctx.ensureZoneContainer(spec.modelName)
	ctx.rebuildIndex()
	local movers = ctx.moverFolder(spec.moverName)
	local mOuter = Instance.new("Model") mOuter.Name = "Outer" mOuter.Parent = root
	local mSky = Instance.new("Model") mSky.Name = "Sky" mSky.Parent = root
	local rng = Random.new(spec.zone == 2 and 22022 or 33033)

	for _, s in ipairs({-1, 1}) do
		local aMinX = s > 0 and 80.7 or -119.3
		local aMaxX = s > 0 and 119.3 or -80.7
		local lx, lz = -s * 0.86, 0.5

		if spec.zone == 2 then
			-- Coolant outer: cooling towers with spinning fans, pipe rigs, trees, tanks.
			for i = 1, 5 do
				ctx.placeOuterReal(mOuter, "CoolTower", {
					x = s * (i % 2 == 1 and 93 or 108), z = spec.zHi - 8 - (i - 1) * 16,
					lx = lx, lz = lz, minX = aMinX, maxX = aMaxX, minZ = spec.zLo, maxZ = spec.zHi, searchR = 10, pad = 0.8,
				}, function(m, base)
					lib.coolingTowerStatic(m, base, 17 + (i % 3) * 4, "2B8CB8", "DFF6FF", "5CF5FF")
					-- Orange pipe elbow on side.
					ctx.p(m, "SidePipe", base * F(6.2, 5, 0), 2.2, 10, 2.2, "FF8B2E", SM)
				end)
			end
			local coolMed = {
				function(m, base) lib.pipeRig(m, base, "EAFBFF", "29507A", "FF8B2E", "5CF5FF") end,
				function(m, base) lib.blockTree(m, base, "6B4A32", "2BD5C8", "6EF0D8", 1.1) end,
				function(m, base) lib.blockTree(m, base, "FFF0D2", "4DC8E8", "8CE8FF", 1.0) end,
				function(m, base) lib.capacitorBank(m, base, rng, "2479A8", "DFF6FF", "5CF5FF") end,
				function(m, base) lib.pipeRig(m, base, "29C7D4", "24446B", "FFB25A", "A4FFFF") end,
			}
			for i = 1, 26 do
				local fn = coolMed[(i - 1) % #coolMed + 1]
				ctx.placeOuterReal(mOuter, "CoolMed" .. (i % 5), {
					x = s * (88 + (i * 9) % 30), z = spec.zHi - 3 - i * 3.2,
					lx = lx, lz = lz, minX = aMinX, maxX = aMaxX, minZ = spec.zLo, maxZ = spec.zHi, searchR = 12, pad = 0.4,
				}, fn)
			end
			-- Outer B runs for Z2.
			for k = spec.kMin, spec.kMax do
				local row = ctx.rowsByK[k]
				if row.sides[s].hasB then
					local prev = ctx.rowsByK[k - 1]
					if not (prev and prev.sides[s].hasB and prev.sides[s].runId == row.sides[s].runId) then
						local kEnd = k
						while kEnd + 1 <= spec.kMax do
							local nx = ctx.rowsByK[kEnd + 1].sides[s]
							if nx.hasB and nx.runId == row.sides[s].runId then kEnd += 1 else break end
						end
						local si = row.sides[s]
						local zHi = -16 * k + 7.5
						local zLo = -16 * kEnd - 7.5
						local xLo, xHi = 120.6, si.bEnd - 0.6
						if s < 0 then xLo, xHi = -si.bEnd + 0.6, -120.6 end
						for j = 1, 10 do
							local fn = coolMed[(j + k) % #coolMed + 1]
							ctx.placeOuterReal(mOuter, "CoolB" .. (j % 5), {
								x = (xLo + xHi) * 0.5, z = zHi - (j - 1) * ((zHi - zLo) / 9),
								lx = lx, lz = lz, minX = xLo, maxX = xHi, minZ = zLo, maxZ = zHi, pad = 0.5,
							}, fn)
						end
					end
				end
			end
		else
			-- Glitch outer: pixel warning windows, server spires, floating glitch blocks, neon capacitor yards.
			for i = 1, 6 do
				ctx.placeOuterReal(mOuter, "WinBillboard", {
					x = s * (i % 2 == 1 and 92 or 108), z = spec.zHi - 8 - (i - 1) * 15,
					lx = lx, lz = lz, minX = aMinX, maxX = aMaxX, minZ = spec.zLo, maxZ = spec.zHi, searchR = 10, pad = 0.9,
				}, function(m, base)
					lib.pixelWindow(m, base, 16 + (i % 2) * 4, 13 + (i % 3) * 3, "F4EFFF", "261B4D", "FFD029", i % 2 == 0 and "2A6BFF" or "FF3E9D")
				end)
			end
			local glitchMed = {
				function(m, base)
					-- Dark server spire with neon magenta/cyan slots.
					ctx.p(m, "SpireBase", base * F(0, 1.2, 0), 8, 2.6, 8, "261B4D", SM)
					ctx.p(m, "SpireBody", base * F(0, 11, 0), 6, 19, 6, "321F63", SM)
					for k = 1, 5 do
						ctx.p(m, "SpireSlot", base * F(0, 4 + k * 3, -3.05), 4.2, 0.55, 0.14, k % 2 == 0 and "5CF6FF" or "FF4ED2", NE)
					end
					ctx.p(m, "SpireCrown", base * F(0, 21.2, 0), 6.6, 1.2, 6.6, "FF4ED2", SM)
				end,
				function(m, base)
					-- Glitch stack of offset floating-looking slabs on a post.
					ctx.p(m, "GlBase", base * F(0, 0.8, 0), 8, 1.8, 8, "2B1B57", SM)
					for k = 1, 4 do
						local off = (k % 2 == 0 and 1.4 or -1.2)
						ctx.p(m, "GlSlab", base * F(off, 2 + (k - 1) * 3.1, 0), 8 - k * 0.6, 2.2, 6.5, k % 2 == 0 and "8B3DFF" or "D846E8", SM)
						ctx.p(m, "GlEdge", base * F(off, 3.2 + (k - 1) * 3.1, 0), 8.2 - k * 0.6, 0.3, 6.7, k % 2 == 0 and "5CF6FF" or "FF7AEB", NE)
					end
				end,
				function(m, base) lib.blockTree(m, base, "3C276E", "8A42E8", "C95BFF", 1.05) end,
				function(m, base) lib.capacitorBank(m, base, rng, "5B2CA8", "FF4ED2", "5CF6FF") end,
			}
			for i = 1, 28 do
				local fn = glitchMed[(i - 1) % #glitchMed + 1]
				ctx.placeOuterReal(mOuter, "GlitchMed" .. (i % 4), {
					x = s * (88 + (i * 11) % 30), z = spec.zHi - 3 - i * 3.3,
					lx = lx, lz = lz, minX = aMinX, maxX = aMaxX, minZ = spec.zLo, maxZ = spec.zHi, searchR = 12, pad = 0.4,
				}, fn)
			end
			for k = spec.kMin, spec.kMax do
				local row = ctx.rowsByK[k]
				if row.sides[s].hasB then
					local prev = ctx.rowsByK[k - 1]
					if not (prev and prev.sides[s].hasB and prev.sides[s].runId == row.sides[s].runId) then
						local kEnd = k
						while kEnd + 1 <= spec.kMax do
							local nx = ctx.rowsByK[kEnd + 1].sides[s]
							if nx.hasB and nx.runId == row.sides[s].runId then kEnd += 1 else break end
						end
						local si = row.sides[s]
						local zHi = -16 * k + 7.5
						local zLo = -16 * kEnd - 7.5
						local xLo, xHi = 120.6, si.bEnd - 0.6
						if s < 0 then xLo, xHi = -si.bEnd + 0.6, -120.6 end
						for j = 1, 10 do
							local fn = glitchMed[(j + k) % #glitchMed + 1]
							ctx.placeOuterReal(mOuter, "GlB" .. (j % 4), {
								x = (xLo + xHi) * 0.5, z = zHi - (j - 1) * ((zHi - zLo) / 9),
								lx = lx, lz = lz, minX = xLo, maxX = xHi, minZ = zLo, maxZ = zHi, pad = 0.5,
							}, fn)
						end
					end
				end
			end
		end

		-- Landmarks on islets belonging to this zone's Z range.
		for _, isl in ipairs(ctx.islets) do
			if isl.z <= spec.zHi + 6 and isl.z >= spec.zLo - 6 then
				local ix, iz = isl.x, isl.z
				ctx.placeOuterReal(mOuter, "IsletFeature", {
					x = ix, z = iz, lx = -s * 0.85, lz = 0.5,
					minX = ix - 10, maxX = ix + 10, minZ = iz - 10, maxZ = iz + 10, pad = 0.5,
				}, function(m, base)
					if spec.zone == 2 then
						lib.coolingTowerStatic(m, base, 18, "2B8CB8", "DFF6FF", "5CF5FF")
					else
						lib.pixelWindow(m, base, 15, 12, "F4EFFF", "261B4D", "FFD029", "FF3E9D")
					end
				end)
			end
		end

		-- Outer balloons in matching palettes.
		local cols = spec.zone == 2
			and {basket = "8C4A24", stripes = {"29D5E0", "F5FFFF", "2A7CE8", "FFAE34"}}
			or {basket = "5C2A1E", stripes = {"B14CFF", "FF5BD6", "5CF6FF", "F6EEFF"}}
		for b = 1, 3 do
			local bx = s * (96 + b * 24)
			local bz = (spec.zHi + spec.zLo) * 0.5 + (b - 2) * 22
			local by = 58 + b * 6
			if ctx.clearBounds(bx - 8, bx + 8, by, by + 28, bz - 8, bz + 8, 1) then
				ctx.floatModel(movers, spec.key .. "Balloon" .. b, V(bx, by, bz), b * 2.1 + (s > 0 and 0.5 or 0), function(bm, home)
					lib.balloon(bm, home, cols, 0.95)
				end)
				ctx.addBlocker(bx - 8, bx + 8, by, by + 28, bz - 8, bz + 8)
			end
		end
	end

	ctx.fixCoplanar()
	game:GetService("Selection"):Set({})
end

local totalParts = 0
for _, name in ipairs({"LZU_CoolantRim", "LZU_GlitchRim"}) do
	for _, d in world[name]:GetDescendants() do if d:IsA("BasePart") then totalParts += 1 end end
end
end

do
local ctx = _G.__LZU
assert(ctx and ctx.lib, "Run setup and lib first")
local F, A, V, C, pi = ctx.F, ctx.A, ctx.V, ctx.C, ctx.pi
local SM, NE, GL, MET = ctx.SM, ctx.NE, ctx.GL, ctx.MET
local p, cylY, cylZ, cylX, bar = ctx.p, ctx.cylY, ctx.cylZ, ctx.cylX, ctx.bar
local lib = ctx.lib
local world = ctx.world

ctx.tag = "z4"
ctx.counts.z4 = 0
ctx.missed = {}
local root = ctx.ensureZoneContainer("LZU_LaserBus")
ctx.rebuildIndex()
local function sub(name)
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = root
	return m
end
local mWall, mLane, mTerr, mOuter, mSky = sub("Walls"), sub("Lane"), sub("Terraces"), sub("Outer"), sub("Sky")
local movers = ctx.moverFolder("Movers_Z4")

local rng = Random.new(40404)
local C_GRAPH, C_DARK, C_RED, C_HOT, C_GOLD, C_PALE = "252039", "1A1329", "E5233D", "FF6A23", "FFB525", "FFE8A4"

-- =========================================================================
-- Zone-specific builders (local origin = ground contact, front = local -Z).
-- =========================================================================

local function laserPylon(m, base, h, scl)
	scl = scl or 1
	local function q(name, x, y, z, w, hh, d, col, mat)
		return p(m, name, base * F(x * scl, y * scl, z * scl), w * scl, hh * scl, d * scl, col, mat)
	end
	q("PylonFoot", 0, 1.1, 0, 5.6, 2.4, 5.6, C_DARK, SM)
	q("PylonBumper", 0, 2.1, 0, 5.8, 0.6, 5.8, C_GOLD, SM)
	q("PylonBase", 0, 4, 0, 4.2, 3.2, 4.2, C_GRAPH, SM)
	local shaftH = h * 0.4
	q("PylonShaft", 0, 5.6 + shaftH * 0.5, 0, 2.9, shaftH, 2.9, C_GRAPH, SM)
	q("PylonCore", 0, 5.6 + shaftH * 0.5, -1.5, 1.0, shaftH * 0.86, 0.2, C_RED, NE)
	for i = 1, 3 do
		q("PylonBand", 0, 7 + i * shaftH * 0.25, 0, 3.2, 0.5, 3.2, i == 2 and C_GOLD or "D91F36", SM)
	end
	local topY = 5.6 + shaftH
	q("ForkCross", 0, topY + 0.7, 0, 5.0, 1.4, 2.8, C_GRAPH, SM)
	for _, s in ipairs({-1, 1}) do
		q("ForkArm", s * 1.95, topY + 4, 0, 1.1, 5.0, 2.2, C_GRAPH, SM)
		q("ForkTip", s * 1.95, topY + 6.7, 0, 1.2, 0.5, 2.3, C_GOLD, SM)
	end
	p(m, "BladeHalo", base * F(0, (topY + 7.5) * scl, 0), 2.1 * scl, 11 * scl, 2.1 * scl, "FF2838", GL, nil, 0.55)
	p(m, "BladeCore", base * F(0, (topY + 7.5) * scl, 0), 0.8 * scl, 12 * scl, 0.8 * scl, "FF3B35", NE)
	q("BladeHead", 0, topY + 13.6, 0, 1.1, 0.8, 1.1, C_PALE, NE)
end

local function laserRelayTower(m, base, h, rings)
	rings = rings or 2
	p(m, "RelayPlinth", base * F(0, 1.2, 0), 13, 2.6, 12, C_DARK, SM)
	p(m, "RelayGoldBase", base * F(0, 2.4, 0), 13.3, 0.45, 12.3, C_GOLD, SM)
	local bodyH = h * 0.76
	local bodyB = base * F(0, 2.5 + bodyH * 0.5, 2)
	p(m, "RelayBody", bodyB, 8.4, bodyH, 8.6, C_GRAPH, SM)
	p(m, "RelaySpine", bodyB * F(0, 0, 4.36), 2.2, bodyH * 0.9, 0.2, C_RED, SM)
	for i = 1, 4 do
		p(m, "RelayFin", base * F(0, 5 + i * (bodyH / 5), 2), 10.6, 1, 9.4, i % 2 == 0 and C_RED or C_DARK, SM)
	end
	for i = 1, rings do
		local ly = 7 + (i - 1) * ((bodyH - 8) / math.max(1, rings - 1) * 0.78)
		if rings == 1 then ly = 7 + bodyH * 0.3 end
		local lc = base * F(0, ly, -4.4)
		cylZ(m, "CollarHouse", lc, 0, 0, 0, 5.5, 10.6, C_DARK, SM)
		cylZ(m, "CollarRed", lc, 0, 0, -0.3, 5.6, 8.8, "D9233B", SM)
		cylZ(m, "CollarTrim", lc, 0, 0, -2.9, 0.8, 8.9, C_GOLD, SM)
		cylZ(m, "CollarRing", lc, 0, 0, -3, 0.7, 6.8, C_GOLD, SM)
		cylZ(m, "CollarLens", lc, 0, 0, -3.2, 0.7, 5.2, C_PALE, NE)
		cylZ(m, "CollarDot", lc, 0, 0, -3.65, 0.3, 2.2, C_HOT, NE)
	end
	-- Crown beacon and mast.
	local topY = 2.5 + bodyH
	p(m, "CrownBase", base * F(0, topY + 1, 1.5), 9.6, 2, 9.4, C_DARK, SM)
	local gem = base * F(0, topY + 4.2, 1.5) * A(0, 0, pi / 4)
	p(m, "CrownGem", gem, 4.2, 4.2, 2.4, C_GOLD, SM)
	p(m, "CrownGemGlow", gem * F(0, 0, -1.28), 2.6, 2.6, 0.3, C_PALE, NE)
	p(m, "Mast", base * F(0, topY + 9, 2), 0.7, 10, 0.7, C_GRAPH, SM)
	p(m, "MastTip", base * F(0, topY + 14.2, 2), 1.2, 1.2, 1.2, "FF4735", NE)
end

local function laserCannon(m, base, scale)
	scale = scale or 1
	local b = base * CFrame.new(0, 0, 0) * A(0, 0, 0)
	local function s(x, y, z, w, h, d, col, mat) return p(m, "Cannon", base * F(x * scale, y * scale, z * scale), w * scale, h * scale, d * scale, col, mat) end
	cylY(m, "Turntable", base * F(0, 0, 0) * CFrame.new(0, 1.2 * scale, 0), 0, 0, 0, 2.6 * scale, 9.5 * scale, C_DARK, SM)
	s(0, 2.8, 0, 8.6, 0.7, 8.6, C_GOLD)
	s(0, 5.2, 0.5, 6.8, 4.4, 7.2, C_GRAPH)
	s(0, 5.2, 4.2, 5.2, 3.2, 1, C_RED)
	-- Barrel yoke and twin barrels (tilted slightly up).
	local pitch = base * F(0, 7.4 * scale, -0.5 * scale) * A(0.3, 0, 0)
	for _, sx in ipairs({-1, 1}) do
		local bb = pitch * F(sx * 2.1 * scale, 0, 0)
		cylZ(m, "Barrel", bb, 0, 0, -4.2 * scale, 10.5 * scale, 2.5 * scale, C_GRAPH, SM)
		cylZ(m, "BarrelCoil", bb, 0, 0, -2.4 * scale, 0.8 * scale, 2.9 * scale, C_RED, SM)
		cylZ(m, "BarrelCoil", bb, 0, 0, -4.6 * scale, 0.8 * scale, 2.9 * scale, C_GOLD, SM)
		cylZ(m, "BarrelMuzzle", bb, 0, 0, -9.2 * scale, 1.4 * scale, 3 * scale, C_RED, SM)
		cylZ(m, "BarrelGlow", bb, 0, 0, -9.95 * scale, 0.3 * scale, 1.8 * scale, C_PALE, NE)
	end
end

local function resistorStack(m, base, h, c1, c2, band)
	p(m, "ResBase", base * F(0, 0.9, 0), 6.2, 2, 6.2, "1B162B", SM)
	local discs = 5
	local dh = (h - 5) / discs
	for i = 1, discs do
		local y = 2 + (i - 0.5) * dh
		local d = i % 2 == 0 and 4.2 or 5.2
		cylY(m, "ResDisc", base, 0, y, 0, dh * 0.78, d, i % 2 == 0 and c1 or c2, SM)
		cylY(m, "ResGlow", base, 0, y + dh * 0.38, 0, 0.32, 4.4, band, NE)
	end
	cylY(m, "ResPost", base, 0, h - 1.8, 0, 3.8, 1.7, band, MET)
	p(m, "ResTip", base * F(0, h + 0.4, 0), 1.6, 0.9, 1.6, C_PALE, NE)
end

local function emitterPod(m, base)
	p(m, "PodBase", base * F(0, 1, 0), 8, 2.2, 8, C_DARK, SM)
	p(m, "PodTrim", base * F(0, 2.2, 0), 8.2, 0.4, 8.2, C_GOLD, SM)
	p(m, "PodStem", base * F(0, 4.2, 1), 3.6, 3.6, 3.6, C_GRAPH, SM)
	local b = base * F(0, 7.4, -0.6) * A(0.38, 0, 0)
	cylZ(m, "PodHousing", b, 0, 0, 0, 6.5, 8.6, C_GRAPH, SM)
	cylZ(m, "PodRing", b, 0, 0, -2.8, 1.4, 9.2, C_RED, SM)
	cylZ(m, "PodLensOuter", b, 0, 0, -3.4, 0.8, 6.6, C_GOLD, SM)
	cylZ(m, "PodLens", b, 0, 0, -3.85, 0.5, 5, C_PALE, NE)
	for _, s in ipairs({-1, 1}) do
		p(m, "PodFin", base * F(s * 4.1, 3.8, 0.5), 0.8, 4.5, 4.5, C_RED, SM)
	end
end

local function antennaMast(m, base, h)
	p(m, "MastFoot", base * F(0, 0.9, 0), 4.4, 2, 4.4, C_DARK, SM)
	p(m, "MastPole", base * F(0, h * 0.5 + 1, 0), 1.1, h, 1.1, C_GRAPH, SM)
	for i = 1, 3 do
		local y = h * (0.35 + i * 0.18)
		p(m, "Crossbar", base * F(0, y, 0), 7 - i, 0.55, 0.8, C_GRAPH, SM)
		for _, s in ipairs({-1, 1}) do
			p(m, "Insulator", base * F(s * (3.1 - i * 0.4), y - 0.8, 0), 0.7, 1.4, 0.7, C_GOLD, SM)
		end
	end
	p(m, "MastBeacon", base * F(0, h + 1.8, 0), 1.5, 1.5, 1.5, "FF3B35", NE)
end

local function emitterArray(m, base, rng)
	-- Platform with 4 angled sky-pointing laser dishes and thin sky beams.
	p(m, "ArrayPad", base * F(0, 1.2, 0), 22, 2.6, 20, C_DARK, SM)
	p(m, "ArrayRim", base * F(0, 2.5, 0), 22.4, 0.45, 20.4, C_GOLD, SM)
	local slots = {{-5.5, -4.5}, {5.5, -4.5}, {-5.5, 4.5}, {5.5, 4.5}}
	for i, sl in ipairs(slots) do
		local px, pz = sl[1], sl[2]
		local ped = base * F(px, 2.7, pz)
		cylY(m, "DishPed", ped, 0, 2.2, 0, 4.6, 4.6, C_GRAPH, SM)
		local tilt = ped * F(0, 5.6, 0) * A(0.55, (i % 2 == 0 and 0.25 or -0.25), 0)
		cylZ(m, "DishBody", tilt, 0, 0, 0, 4.2, 7.2, C_GRAPH, SM)
		cylZ(m, "DishRed", tilt, 0, 0, -2, 0.9, 7.6, C_RED, SM)
		cylZ(m, "DishLens", tilt, 0, 0, -2.5, 0.5, 5.2, C_PALE, NE)
		-- Vertical sky beam rising from lens position.
		local lensPos = (tilt * F(0, 0, -3)).Position
		local beamH = 34 + (i % 2) * 12
		p(m, "SkyBeam", F(lensPos.X, lensPos.Y + beamH * 0.5 + 1, lensPos.Z), 0.5, beamH, 0.5, "FF3348", NE, nil, 0.15)
		p(m, "SkyBeamCore", F(lensPos.X, lensPos.Y + beamH * 0.4 + 1, lensPos.Z), 0.22, beamH * 0.8, 0.22, "FFD9B0", NE)
	end
	p(m, "ArrayConsole", base * F(0, 4.4, 0), 3.6, 3.6, 3.6, C_RED, SM)
	p(m, "ArrayConsoleTop", base * F(0, 6.4, 0), 3.8, 0.4, 3.8, C_GOLD, NE)
end

local function powerSubstation(m, base)
	p(m, "SubPad", base * F(0, 1, 0), 24, 2.2, 18, C_DARK, SM)
	p(m, "SubTrim", base * F(0, 2.2, 0), 24.3, 0.4, 18.3, C_GOLD, SM)
	for i = -1, 1 do
		local tx = i * 7.5
		local t = base * F(tx, 2.4, 1)
		p(m, "Transformer", t * F(0, 5.5, 0), 5.6, 11, 7.5, C_GRAPH, SM)
		for f = -2, 2 do
			p(m, "TransFin", t * F(f * 1.05, 5.5, -3.9), 0.4, 9.5, 0.6, C_RED, SM)
		end
		cylY(m, "Bushing", t, -1.5, 13, 0, 4.2, 1.5, C_GOLD, SM)
		cylY(m, "Bushing", t, 1.5, 13, 0, 4.2, 1.5, C_GOLD, SM)
		cylY(m, "BushingGlow", t, -1.5, 15.3, 0, 0.6, 1.6, C_PALE, NE)
		cylY(m, "BushingGlow", t, 1.5, 15.3, 0, 0.6, 1.6, C_PALE, NE)
	end
	-- Overhead busbar gantry connecting the three transformers.
	for _, gx in ipairs({-11, 11}) do
		p(m, "GantryPost", base * F(gx, 12, 1), 1.4, 22, 1.4, C_GRAPH, SM)
	end
	p(m, "GantryBeam", base * F(0, 23, 1), 23.4, 1.5, 2, C_GRAPH, SM)
	for _, gx in ipairs({-7.5, 0, 7.5}) do
		p(m, "DropWire", base * F(gx, 19.6, 1), 0.3, 5.6, 0.3, C_GOLD, MET)
	end
end

local function billboardXL(m, base, w, h)
	p(m, "BillFoot", base * F(-w * 0.32, 2, 0), 1.8, 4.2, 1.8, C_GRAPH, SM)
	p(m, "BillFoot", base * F(w * 0.32, 2, 0), 1.8, 4.2, 1.8, C_GRAPH, SM)
	local b = base * F(0, h * 0.5 + 4, 0) * A(-0.1, 0, 0)
	p(m, "BillFrame", b, w, h, 1.4, C_DARK, SM)
	p(m, "BillFace", b * F(0, 0, -0.8), w - 1.8, h - 1.8, 0.2, "3B1536", SM)
	p(m, "BillRimTop", b * F(0, h * 0.5, 0), w + 0.4, 0.6, 1.7, C_GOLD, SM)
	p(m, "BillRimBot", b * F(0, -h * 0.5, 0), w + 0.4, 0.6, 1.7, C_RED, SM)
	-- Big lightning bus emblem: zigzag of 3 angled bars + side chevrons.
	local f = b * F(0, 0, -1)
	bar(m, "BillBolt", (f * F(-1, h * 0.3, 0)).Position, (f * F(1.5, 0.5, 0)).Position, 1.1, C_GOLD, NE)
	bar(m, "BillBolt", (f * F(1.5, 0.5, 0)).Position, (f * F(-1.5, -0.5, 0)).Position, 1.1, C_PALE, NE)
	bar(m, "BillBolt", (f * F(-1.5, -0.5, 0)).Position, (f * F(1, -h * 0.3, 0)).Position, 1.1, C_RED, NE)
	for _, sx in ipairs({-1, 1}) do
		p(m, "BillSideLED", b * F(sx * (w * 0.5 - 0.8), 0, -0.95), 0.5, h * 0.6, 0.3, C_RED, NE)
	end
end

-- Wall-mounted clusters on inner cliff X = +-48 (below Fringe at y=21).
local function wallCluster(mWall, side, z, kind)
	local xInner = side * 47.05
	local xOuter = side * 48.15
	local b = {math.min(xInner, xOuter), math.max(xInner, xOuter), -17.5, 18.5, z - 6.5, z + 6.5}
	local placed = ctx.placeBounds(mWall, "WallUnit", b, 0.35, function(m)
		local function wb(y, zz, wy, wz, depth, col, mat)
			local xi = side * (48 - depth)
			local xo = side * 48.15
			local xc = (xi + xo) * 0.5
			return p(m, "WallPart", F(xc, y, zz), math.abs(xo - xi), wy, wz, col, mat)
		end
		if kind == 1 then
			-- Busbar panel with vertical laser conduits and gold clamps.
			wb(0, z, 32, 12.5, 0.6, "231833", SM)
			for _, dz in ipairs({-3.6, 0, 3.6}) do
				wb(0, z + dz, 27, 0.65, 1.1, "FF3B35", NE)
			end
			for _, yy in ipairs({-10, 0, 10}) do
				wb(yy, z, 1.1, 11, 1.55, C_GOLD, SM)
			end
			wb(15.2, z, 1, 11.5, 1.1, C_HOT, NE)
		elseif kind == 2 then
			-- Louvered laser cooling grille.
			wb(0, z, 26, 13, 0.8, C_DARK, SM)
			wb(0, z, 22, 10.5, 1.0, "FF4A2E", NE)
			for j = -4, 4 do
				wb(j * 2.4, z, 1.2, 11.4, 1.9, C_GRAPH, SM)
			end
			wb(12.2, z, 1.4, 13.4, 1.9, C_GOLD, SM)
			wb(-12.2, z, 1.4, 13.4, 1.9, C_GOLD, SM)
		else
			-- Diode lenses and wall chevrons.
			wb(0, z, 24, 11, 0.7, "2D1B40", SM)
			for _, yy in ipairs({-7, 0, 7}) do
				local xi = side * 47.1
				cylX(m, "WallLensHouse", F(xi, yy, z), 0, 0, 0, 2.4, 4.4, C_DARK, SM)
				cylX(m, "WallLensRing", F(xi - side * 1.25, yy, z), 0, 0, 0, 0.4, 3.6, C_GOLD, SM)
				cylX(m, "WallLensGlow", F(xi - side * 1.5, yy, z), 0, 0, 0, 0.2, 2.4, C_PALE, NE)
			end
			wb(11.8, z, 0.8, 9.5, 1.2, "FF4735", NE)
			wb(-11.8, z, 0.8, 9.5, 1.2, "FF4735", NE)
		end
	end)
	return placed
end

-- High lattice busbar bridge across canyon (bottom >= Y 60, well above flight camera).
local function highBusBridge(m, z, deckY, spanX)
	local g = m
	for _, s in ipairs({-1, 1}) do
		-- Bridgehead tower placed directly (Z chosen clear; verified via clearBounds).
		local bx = s * 58
		local ok = ctx.clearBounds(bx - 6, bx + 6, 29.5, deckY + 4, z - 6, z + 6, 0.5)
		if ok then
			local b = F(bx, 29.5, z)
			p(g, "BridgeFoot", b * F(0, 1.5, 0), 12, 3.4, 12, C_DARK, SM)
			p(g, "BridgeLeg", b * F(0, (deckY - 29.5) * 0.5, 0), 8.5, deckY - 29.5, 8.5, C_GRAPH, SM)
			for yy = 6, deckY - 29.5 - 4, 7 do
				p(g, "BridgeBand", b * F(0, yy, 0), 9.2, 1.2, 9.2, yy % 14 == 0 and C_RED or C_GOLD, SM)
			end
			p(g, "BridgeCap", b * F(0, deckY - 29.5 + 1, 0), 11, 2, 11, C_DARK, SM)
			ctx.addBlocker(bx - 6, bx + 6, 29.5, deckY + 3, z - 6, z + 6)
		end
	end
	local L = spanX * 2
	p(g, "BridgeDeck", F(0, deckY, z), L, 2.2, 5, C_DARK, SM)
	p(g, "BridgeRailTop", F(0, deckY + 5.5, z - 2.2), L, 1, 1, C_RED, SM)
	p(g, "BridgeRailTop", F(0, deckY + 5.5, z + 2.2), L, 1, 1, C_RED, SM)
	p(g, "BridgeLaserLine", F(0, deckY - 1.35, z - 2.6), L - 4, 0.45, 0.45, "FF4735", NE)
	for i = -8, 8 do
		local x = i * (L / 17)
		p(g, "BridgePost", F(x, deckY + 2.8, z - 2.2), 0.8, 5.2, 0.8, C_GRAPH, SM)
		p(g, "BridgePost", F(x, deckY + 2.8, z + 2.2), 0.8, 5.2, 0.8, C_GRAPH, SM)
		if i < 8 then
			local x2 = (i + 1) * (L / 17)
			bar(g, "BridgeDiag", V(x, deckY + 0.8, z - 2.2), V(x2, deckY + 4.8, z - 2.2), 0.55, C_GOLD, SM)
			bar(g, "BridgeDiag", V(x, deckY + 4.8, z + 2.2), V(x2, deckY + 0.8, z + 2.2), 0.55, C_GOLD, SM)
		end
		if i % 2 == 0 then
			cylY(g, "BridgeInsulator", F(x, deckY - 2.8, z), 0, 0, 0, 3, 1.6, C_GOLD, SM)
		end
	end
	local badge = F(0, deckY + 8.6, z) * A(0, 0, pi / 4)
	p(g, "BridgeBadge", badge, 5.4, 5.4, 1.6, C_GRAPH, SM)
	p(g, "BridgeBadgeGlow", badge * F(0, 0, -0.9), 3.4, 3.4, 0.3, C_PALE, NE)
	ctx.addBlocker(-spanX, spanX, deckY - 4, deckY + 12, z - 4, z + 4)
end

-- =========================================================================
-- 1. Inner canyon walls: 14 rich stations + small wall accent strips.
-- =========================================================================
for _, side in ipairs({-1, 1}) do
	for i = 1, 7 do
		local z1 = -329 - (i - 1) * 16
		local z2 = math.max(-440, z1 - 16)
		local zc = (z1 + z2) * 0.5 + (side < 0 and 1.5 or -1.5)
		wallCluster(mWall, side, zc, (i % 3) + 1)
	end
	-- Small diode pips and neon bars along wall bands between main stations (axis-aligned to wall).
	for j = 0, 22 do
		local zw = -331 - j * 5.1
		local yw = (j % 2 == 0 and 17.8 or -19.4)
		local b = {side > 0 and 47.2 or -48.15, side > 0 and 48.15 or -47.2, yw - 0.8, yw + 0.8, zw - 1.2, zw + 1.2}
		ctx.placeBounds(mWall, "WallPip", b, 0.15, function(m)
			local xc = side * 47.75
			p(m, "PipBox", F(xc, yw, zw), 1.1, 1.4, 2.4, C_GRAPH, SM)
			p(m, "PipLight", F(side * 47.15, yw, zw), 0.25, 0.6, 1.5, j % 3 == 0 and C_GOLD or "FF4735", NE)
		end)
	end
end

-- Mid-level cantilevered balconies on inner walls (bring life to eye-level band in chase view).
local balconyFns = {
	function(m, base) laserPylon(m, base, 20, 0.85) end,
	function(m, base) emitterPod(m, base) end,
	function(m, base) laserCannon(m, base, 0.95) end,
	function(m, base) lib.holoSign(m, base, C_GRAPH, "381A38", C_GOLD, "bars") end,
	function(m, base) resistorStack(m, base, 15, C_GRAPH, C_RED, C_GOLD) end,
}
for _, s in ipairs({-1, 1}) do
	local xMin = s > 0 and 41.2 or -48.2
	local xMax = s > 0 and 48.2 or -41.2
	local bCount = 0
	for j = 0, 9 do
		local zb = -333 - j * 11.5 + (s < 0 and 4 or 0)
		local deckY = (j % 2 == 0) and 4 or 9 -- deck top height
		-- Reserve platform box from X inner 41.4..48.1 (wall embedded) and y from deckY-7..deckY+0.2 (supports).
		local bx1, bx2 = s > 0 and 41.4 or -48.1, s > 0 and 48.1 or -41.4
		if ctx.clearBounds(bx1, bx2, deckY - 7.5, deckY + 0.2, zb - 5.5, zb + 5.5, 0.4) then
			local deckModel = Instance.new("Model")
			deckModel.Name = "WallBalcony"
			local midX = s * (48 - 3.3)
			p(deckModel, "Deck", F(midX, deckY - 0.85, zb), 7.2, 1.7, 10.5, C_GRAPH, SM)
			p(deckModel, "DeckLip", F(s * 41.6, deckY - 0.3, zb), 0.8, 0.8, 10.8, C_GOLD, SM)
			p(deckModel, "DeckGlow", F(s * 41.2, deckY - 0.9, zb), 0.25, 0.35, 9.8, "FF4735", NE)
			for _, dz in ipairs({-3.8, 3.8}) do
				bar(deckModel, "Bracket", V(s * 47.8, deckY - 8, zb + dz), V(s * 42, deckY - 1.4, zb + dz), 0.85, C_DARK, SM)
			end
			deckModel.Parent = mWall
			ctx.addBlocker(bx1, bx2, deckY - 7.5, deckY + 0.2, zb - 5.5, zb + 5.5)
			ctx.tag = "z4"
			ctx.counts.z4 = ctx.counts.z4 or 0
			-- Place one prop on top of deck (physical bounds above deckY).
			local fn = balconyFns[(bCount % #balconyFns) + 1]
			bCount += 1
			ctx.placeReal(mWall, "BalconyProp", {
				x = s * 44.4, y = deckY, z = zb, lx = -s * 0.85, lz = 0.5,
				minX = s > 0 and 41.0 or -47.3, maxX = s > 0 and 47.3 or -41.0,
				minZ = zb - 5, maxZ = zb + 5, pad = 0.25,
			}, fn)
		end
	end
	-- Tall floor-wall buttress towers / stacks along base of inner wall (X ~ 44.5..47.3, above low floor).
	local buttressFns = {
		function(m, base) laserPylon(m, base, 24, 0.78) end,
		function(m, base) resistorStack(m, base, 24, C_GRAPH, C_RED, C_GOLD) end,
		function(m, base) emitterPod(m, base) end,
		function(m, base) antennaMast(m, base, 26) end,
	}
	for j = 0, 11 do
		local zb = -331 - j * 9.8 + (s < 0 and 3 or 0)
		local fn = buttressFns[j % #buttressFns + 1]
		ctx.placeReal(mLane, "WallButtress", {
			x = s * 45.2, y = -22, z = zb, lx = -s * 0.92, lz = 0.4,
			minX = s > 0 and 43.4 or -47.4, maxX = s > 0 and 47.4 or -43.4,
			minZ = -438, maxZ = -330, searchR = 5, pad = 0.3,
		}, fn)
	end
end

-- Floor traces along clean strip beside rails (LZUGround).
for _, s in ipairs({-1, 1}) do
	for j = 0, 3 do
		local zt = -330 - j * 28
		local zb = zt - 22
		ctx.traces(mLane, F(0, -22, 0), 0.05, {
			Vector2.new(s * 14.8, zt), Vector2.new(s * 14.8, (zt + zb) * 0.5),
			Vector2.new(s * 15.8, (zt + zb) * 0.5 + 2), Vector2.new(s * 15.8, zb),
		}, j % 2 == 0 and C_GOLD or "FF4735", 0.5, true)
	end
end

-- =========================================================================
-- 2. Lane-edge props on floor: greedy exact-AABB placement in clean pockets.
-- =========================================================================
for _, s in ipairs({-1, 1}) do
	local fMinX = s > 0 and 17.8 or -33.2
	local fMaxX = s > 0 and 33.2 or -17.8
	-- Tall laser pylons at well-chosen spots between gates.
	for j, z in ipairs({-346, -364, -376, -396, -412, -422}) do
		ctx.placeReal(mLane, "LaserPylon", {
			x = s * 29.5, y = -22, z = z, lx = -s * 0.95, lz = 0.3,
			minX = s > 0 and 25.5 or -33.2, maxX = s > 0 and 33.2 or -25.5,
			minZ = -438, maxZ = -330, searchR = 6, pad = 0.4,
		}, function(m, base) laserPylon(m, base, 25, 0.82) end)
	end
	-- Medium roadside variety (cap banks, pods, signs, resistor stacks, crates).
	local floorMed = {
		function(m, base) lib.capacitorBank(m, base, rng, "8E1E3E", C_GOLD, "FF4735") end,
		function(m, base) emitterPod(m, base) end,
		function(m, base) lib.holoSign(m, base, C_GRAPH, "381A38", C_GOLD, "chevron") end,
		function(m, base) lib.holoSign(m, base, C_GRAPH, "2B2145", "FF4735", "bars") end,
		function(m, base) lib.crateStack(m, base, rng, "4A2138", C_GOLD, "FF4735") end,
		function(m, base) resistorStack(m, base, 14, C_GRAPH, C_RED, C_GOLD) end,
	}
	for i = 1, 24 do
		local fn = floorMed[(i + (s < 0 and 2 or 0) - 1) % #floorMed + 1]
		ctx.placeReal(mLane, "FloorMed" .. (i % #floorMed), {
			x = s * (i % 2 == 0 and 22.5 or 28.5), y = -22, z = -331 - (i - 1) * 4.5,
			lx = -s * 0.82, lz = 0.57, minX = fMinX, maxX = fMaxX, minZ = -438, maxZ = -330, searchR = 8, pad = 0.35,
		}, fn)
	end
	-- Small gap fillers (low lamps, pips, small signs) on lane edges.
	for i = 1, 22 do
		ctx.placeReal(mLane, "FloorSmall" .. (i % 3), {
			x = s * (i % 2 == 0 and 20 or 31), y = -22, z = -332 - i * 4.8,
			lx = -s * 0.6, lz = 0.8, minX = fMinX, maxX = fMaxX, minZ = -438, maxZ = -330, searchR = 7, pad = 0.25,
		}, function(m, base)
			if i % 3 == 1 then lib.lampPost(m, base, C_GRAPH, C_PALE, C_GOLD, 7)
			elseif i % 3 == 2 then lib.holoSign(m, base, C_GRAPH, "381A38", C_GOLD, "diamond")
			else lib.capacitorBank(m, base, rng, "B13346", C_GOLD, "FF4735") end
		end)
	end
	for j = 0, 6 do
		local host = ctx.moteEmitter(V((j % 2 == 0 and 1 or -1) * 18, -9, -334 - j * 17), "FF5A4C", "FFD25A", 0.45, 5, 24)
		host.Parent = mLane
	end
end
task.wait()

-- =========================================================================
-- 3. Inner and upper terraces + high bridges.
-- =========================================================================
highBusBridge(mTerr, -362, 50, 58)
highBusBridge(mTerr, -412, 53, 58)
task.wait()

for _, s in ipairs({-1, 1}) do
	local inMinX, inMaxX = (s > 0 and 48.6 or -66.6), (s > 0 and 66.6 or -48.6)
	local lx, lz = -s * 0.92, 0.38

	-- Pass 1: big landmarks on inner terrace (relay towers, cannons, fan stations).
	local landPref = {{-335, "relay"}, {-353, "fan"}, {-371, "relay"}, {-390, "cannon"}, {-407, "relay"}, {-426, "fan"}, {-436, "cannon"}}
	for idx, lp in ipairs(landPref) do
		local z = lp[1] + (s < 0 and -2 or 1)
		if lp[2] == "relay" then
			ctx.placeReal(mTerr, "TerrRelay", {
				x = s * 57.5, y = 29.5, z = z, lx = lx, lz = lz,
				minX = inMinX, maxX = inMaxX, minZ = -438, maxZ = -330, searchR = 8, pad = 0.6,
			}, function(m, base) laserRelayTower(m, base, 34 + (idx % 3) * 6, idx % 2 == 0 and 3 or 2) end)
		elseif lp[2] == "cannon" then
			ctx.placeReal(mTerr, "TerrCannon", {
				x = s * 57.5, y = 29.5, z = z, lx = -s * 0.7, lz = -0.7,
				minX = inMinX, maxX = inMaxX, minZ = -438, maxZ = -330, searchR = 8, pad = 0.6,
			}, function(m, base) laserCannon(m, base, 1.3) end)
		else
			ctx.placeReal(mTerr, "TerrFan", {
				x = s * 57.5, y = 29.5, z = z, lx = lx, lz = lz,
				minX = inMinX, maxX = inMaxX, minZ = -438, maxZ = -330, searchR = 8, pad = 0.6,
			}, function(m, base)
				p(m, "FanHousing", base * F(0, 7.5, 2.2), 10.5, 15, 6, C_DARK, SM)
				p(m, "FanHousingTrim", base * F(0, 15.2, 2.2), 10.9, 0.6, 6.4, C_GOLD, SM)
				p(m, "FanBase", base * F(0, 1, 0), 11.5, 2.2, 9, C_GRAPH, SM)
				local rotorCf = base * F(0, 8.2, -2)
				lib.fanFrame(m, rotorCf * F(0, 0, 1.8), 4.4, C_GRAPH, C_GOLD)
			end)
		end
	end

	-- Pass 2: medium terrace props filling between landmarks.
	local medFns = {
		function(m, base) laserCannon(m, base, 1) end,
		function(m, base) lib.capacitorBank(m, base, rng, "8E1E3E", C_GOLD, "FF4735") end,
		function(m, base) emitterPod(m, base) end,
		function(m, base) resistorStack(m, base, 17, C_GRAPH, C_RED, C_GOLD) end,
		function(m, base) antennaMast(m, base, 22) end,
	}
	for i = 1, 24 do
		local fn = medFns[(i + (s < 0 and 2 or 0) - 1) % #medFns + 1]
		ctx.placeReal(mTerr, "TerrMed" .. (i % #medFns), {
			x = s * (i % 2 == 0 and 54.5 or 60.5), y = 29.5, z = -331 - i * 4.5,
			lx = lx, lz = lz, minX = inMinX, maxX = inMaxX, minZ = -438, maxZ = -330, searchR = 9, pad = 0.35,
		}, fn)
	end

	-- Pass 3: small lip accents (lamps, signs, capacitor rows).
	for i = 1, 24 do
		ctx.placeReal(mTerr, "TerrSmall" .. (i % 3), {
			x = s * (i % 2 == 0 and 50.6 or 64), y = 29.5, z = -331 - i * 4.5,
			lx = -s, lz = 0.25, minX = inMinX, maxX = inMaxX, minZ = -438, maxZ = -330, searchR = 8, pad = 0.25,
		}, function(m, base)
			if i % 3 == 1 then lib.lampPost(m, base, C_GRAPH, C_PALE, C_GOLD, 10)
			elseif i % 3 == 2 then lib.holoSign(m, base, C_GRAPH, "3B1536", C_GOLD, "chevron")
			else lib.capacitorBank(m, base, rng, "B13346", C_GOLD, "FF4735") end
		end)
	end

	-- Upper terrace (Y=37.5, X 67.5..80.5): dense skyline of masts, stacks, signs, pods.
	local upMinX, upMaxX = (s > 0 and 68.3 or -79.7), (s > 0 and 79.7 or -68.3)
	local upFns = {
		function(m, base) resistorStack(m, base, 18, C_GRAPH, C_RED, C_GOLD) end,
		function(m, base) antennaMast(m, base, 24) end,
		function(m, base) lib.holoSign(m, base, C_GRAPH, "3B1536", C_GOLD, "diamond") end,
		function(m, base) emitterPod(m, base) end,
		function(m, base) laserPylon(m, base, 22, 0.72) end,
	}
	for i = 1, 24 do
		local fn = upFns[(i + (s < 0 and 1 or 0) - 1) % #upFns + 1]
		ctx.placeReal(mTerr, "UpProp" .. (i % #upFns), {
			x = s * 74, y = 37.5, z = -330 - i * 4.6,
			lx = -s * 0.88, lz = 0.47, minX = upMinX, maxX = upMaxX, minZ = -438, maxZ = -330, searchR = 8, pad = 0.3,
		}, fn)
	end
	task.wait()
end

-- =========================================================================
-- 4. Outer terraces: dense industrial laser district on A and B and islets.
-- =========================================================================
for _, s in ipairs({-1, 1}) do
	local aMinX, aMaxX = (s > 0 and 80.7 or -119.3), (s > 0 and 119.3 or -80.7)
	local lx, lz = -s * 0.86, 0.5

	-- Pass 1: big landmarks spread across Terrace A (preferred staggered X/Z grid).
	local bigOuter = {
		{"array", function(m, base) emitterArray(m, base, rng) end},
		{"relay", function(m, base) laserRelayTower(m, base, 46, 3) end},
		{"sub", function(m, base) powerSubstation(m, base) end},
		{"bill", function(m, base) billboardXL(m, base, 18, 15) end},
		{"relay2", function(m, base) laserRelayTower(m, base, 38, 2) end},
	}
	for i = 1, 14 do
		local kind = (i + (s < 0 and 2 or 0) - 1) % #bigOuter + 1
		local xPref = s * ((i % 2 == 1) and 92 or 108)
		local zPref = -332 - (i - 1) * 8
		ctx.placeOuterReal(mOuter, "OutLand" .. kind, {
			x = xPref, z = zPref, lx = lx, lz = lz,
			minX = aMinX, maxX = aMaxX, minZ = -438, maxZ = -330, searchR = 12, pad = 0.8,
		}, bigOuter[kind][2])
	end

	-- Pass 2: medium props across Terrace A (2 columns) and Terrace B runs.
	local medOutFns = {
		function(m, base) lib.capacitorBank(m, base, rng, "B3233E", C_GOLD, "FF4735") end,
		function(m, base) resistorStack(m, base, 16, C_GRAPH, C_RED, C_GOLD) end,
		function(m, base) emitterPod(m, base) end,
		function(m, base) laserPylon(m, base, 22, 0.8) end,
		function(m, base) lib.crateStack(m, base, rng, "5A2238", C_GOLD, "FF4735") end,
		function(m, base) lib.lampPost(m, base, C_GRAPH, C_PALE, C_GOLD, 11) end,
	}
	for i = 1, 40 do
		local fn = medOutFns[(i - 1) % #medOutFns + 1]
		ctx.placeOuterReal(mOuter, "OutMedA" .. (i % #medOutFns), {
			x = s * (86 + (i * 7) % 30), z = -330 - i * 2.7, lx = lx, lz = lz,
			minX = aMinX, maxX = aMaxX, minZ = -438, maxZ = -330, searchR = 10, pad = 0.35,
		}, fn)
	end

	-- Terrace B contiguous runs with explicit bounds.
	for k = 10, 27 do
		local row = ctx.rowsByK[k]
		if row.sides[s].hasB then
			local prev = ctx.rowsByK[k - 1]
			if not (prev and prev.sides[s].hasB and prev.sides[s].runId == row.sides[s].runId) then
				local kEnd = k
				while kEnd + 1 <= 27 do
					local nx = ctx.rowsByK[kEnd + 1].sides[s]
					if nx.hasB and nx.runId == row.sides[s].runId then kEnd += 1 else break end
				end
				local si = row.sides[s]
				local zHi = -16 * k + 7.5
				local zLo = -16 * kEnd - 7.5
				local xLo, xHi = 120.6, si.bEnd - 0.6
				if s < 0 then xLo, xHi = -si.bEnd + 0.6, -120.6 end
				local nSlots = math.max(2, math.floor((zHi - zLo) / 7))
				for sl = 1, nSlots * 2 do
					local fn = medOutFns[(sl + k) % #medOutFns + 1]
					ctx.placeOuterReal(mOuter, "OutMedB" .. (sl % #medOutFns), {
						x = (xLo + xHi) * 0.5 + (sl % 2 == 0 and 6 or -6) * (s), z = zHi - (sl - 1) * ((zHi - zLo) / (nSlots * 2 - 1)),
						lx = lx, lz = lz, minX = xLo, maxX = xHi, minZ = zLo, maxZ = zHi, pad = 0.35,
					}, fn)
				end
			end
		end
	end
	task.wait()
end

-- Landmarks on Z4 islets.
for idx, isl in ipairs(ctx.islets) do
	if isl.z <= -324 and isl.z >= -446 then
		local s = isl.x > 0 and 1 or -1
		ctx.placeOuterReal(mOuter, "IsletTower", {
			x = isl.x, z = isl.z, lx = -s * 0.85, lz = 0.5,
			minX = isl.x - 11, maxX = isl.x + 11, minZ = isl.z - 11, maxZ = isl.z + 11, pad = 0.5,
		}, function(m, base) laserRelayTower(m, base, 36, 2) end)
	end
end

-- Z4 balloons with Float animation (some low over inner canyon edge so visible in chase view).
local balloonPalettes = {
	{basket = "6B2A1E", basketRim = "3D1822", burner = "FFD066", stripes = {"E5233D", "FFB525", "F6E8D8", "E5233D", "2B1F38"}},
	{basket = "6B2A1E", basketRim = "3D1822", burner = "FF8A3B", stripes = {"FFB525", "FF5A36", "FFF0D8", "FFB525"}},
	{basket = "5C2420", basketRim = "2D1830", burner = "FFE28A", stripes = {"2D2242", "FF3B4E", "FFB525", "FF3B4E"}},
}
local balloonSpots = {
	{-38, 36, -352}, {41, 40, -376}, {-44, 48, -405}, {38, 56, -338}, {-68, 62, -362}, {72, 64, -398}, {-96, 58, -424}, {102, 60, -346},
}
for j, sp in ipairs(balloonSpots) do
	local x, y, z = sp[1], sp[2], sp[3]
	local pal = balloonPalettes[(j % #balloonPalettes) + 1]
	if ctx.clearBounds(x - 7.5, x + 7.5, y, y + 28, z - 7.5, z + 7.5, 0.6) then
		ctx.floatModel(movers, "LaserBalloon" .. j, V(x, y, z), j * 1.3, function(bm, home)
			lib.balloon(bm, home, pal, 0.85 + (j % 3) * 0.12)
		end)
		ctx.addBlocker(x - 7.5, x + 7.5, y, y + 28, z - 7.5, z + 7.5)
	end
end

for j = 1, 16 do
	local s = j % 2 == 1 and -1 or 1
	local x = s * (52 + (j * 29) % 125)
	local z = -316 - (j * 11) % 140
	local y = 74 + (j * 7) % 26
	local sc = 0.8 + (j % 3) * 0.25
	ctx.placeReal(mSky, "Cloud", {
		x = x, y = y, z = z, air = true, lx = 0, lz = -1,
		minX = x - 18, maxX = x + 18, minZ = z - 18, maxZ = z + 18, pad = 1.5, silent = true,
	}, function(m, base) lib.cloudPuff(m, base, rng, sc) end)
end

local fixedN = ctx.fixCoplanar()
game:GetService("Selection"):Set({})
local missedTotal, mList = 0, {}
for k, v in ctx.missed do
	missedTotal += v
	table.insert(mList, k .. "=" .. v)
end
table.sort(mList)
local modelsN, partsN = 0, 0
for _, d in root:GetDescendants() do
	if d:IsA("Model") then modelsN += 1 elseif d:IsA("BasePart") then partsN += 1 end
end
end

do
local ctx = _G.__LZU
assert(ctx and ctx.placeReal, "Run setup helpers first")
local F, A, V, C, pi = ctx.F, ctx.A, ctx.V, ctx.C, ctx.pi
local SM, NE, GL, MET = ctx.SM, ctx.NE, ctx.GL, ctx.MET
local p, cylY, cylZ, cylX, bar = ctx.p, ctx.cylY, ctx.cylZ, ctx.cylX, ctx.bar
local lib = ctx.lib

ctx.tag = "z5"
ctx.counts.z5 = 0
ctx.missed = {}
local root = ctx.ensureZoneContainer("LZU_CopperForge")
ctx.rebuildIndex()
local movers = ctx.moverFolder("Movers_Z5")
local function sub(name)
	local m = Instance.new("Model") m.Name = name m.Parent = root return m
end
local mWall, mLane, mTerr, mOuter, mSky, mFX = sub("Walls"), sub("Lane"), sub("Terraces"), sub("Outer"), sub("Sky"), sub("FX")

local rng = Random.new(50505)
local IRON, DARK, STEEL = "252539", "191724", "174752"
local COPPER, BRONZE, DARKCOP = "EF7423", "B85A24", "8F3D18"
local GOLD, BRASS, HEAT, MOLTEN, EMBER = "FFBF4D", "E8A338", "FFAC23", "FFD84D", "FF541F"
local PATINA, PATINA2 = "0F9B8E", "2ED6BE"
local BASALT, BASALT2 = "2E2630", "3D2E2E"

-- =========================================================================
-- Builders (local origin = ground, front = -Z).
-- =========================================================================

local function blastFurnace(m, base, h)
	h = h or 36
	p(m, "FurnBase", base * F(0, 1.5, 0), 14, 3.2, 13, DARK, SM)
	p(m, "FurnBaseTrim", base * F(0, 3, 0), 14.4, 0.5, 13.4, BRASS, SM)
	local lowerH = h * 0.46
	p(m, "HearthBody", base * F(0, 3 + lowerH * 0.5, 0.4), 10.5, lowerH, 10, "5A2E22", SM)
	for _, sx in ipairs({-1, 1}) do
		for _, sz in ipairs({-1, 1}) do
			p(m, "HearthRib", base * F(sx * 5.3, 3 + lowerH * 0.5, 0.4 + sz * 5), 1.1, lowerH + 0.4, 1.1, IRON, SM)
		end
	end
	-- Upper stack cylinder with copper bands.
	local upY0 = 3 + lowerH
	local upH = h * 0.3
	cylY(m, "UpperStack", base, 0, upY0 + upH * 0.5, 0.4, upH + 0.3, 9.2, IRON, SM)
	for j = 1, 3 do
		cylY(m, "CopperBand", base, 0, upY0 + j * (upH / 3.4), 0.4, 1, 9.7, COPPER, SM)
	end
	cylY(m, "StackLip", base, 0, upY0 + upH + 0.4, 0.4, 1.8, 10.6, DARK, SM)
	-- Tall chimney on top.
	local chH = h * 0.24
	cylY(m, "Chimney", base, 0, upY0 + upH + chH * 0.5, 0.4, chH, 5.4, STEEL, SM)
	cylY(m, "ChimneyCollar", base, 0, upY0 + upH + chH * 0.35, 0.4, 1.1, 6.2, GOLD, SM)
	local cap = cylY(m, "ChimneyRim", base, 0, upY0 + upH + chH + 0.5, 0.4, 1.4, 6.8, DARK, SM)
	cylY(m, "ChimneyGlow", base, 0, upY0 + upH + chH + 1.15, 0.4, 0.2, 4.6, EMBER, NE)
	ctx.smokeEmitter(cap, "8C7A75", "EAD8C8", 5, 13)

	-- Fire mouth on front (local -Z).
	local mouthY = 3 + lowerH * 0.42
	p(m, "MouthFrame", base * F(0, mouthY, -4.9), 8.4, 7.8, 1.6, DARK, SM)
	p(m, "MouthGlow", base * F(0, mouthY - 0.2, -5.75), 6.6, 6.2, 0.2, HEAT, NE)
	p(m, "MouthCore", base * F(0, mouthY - 1.2, -5.92), 4.6, 3.2, 0.16, MOLTEN, NE)
	for i = -2, 2 do
		p(m, "MouthBar", base * F(i * 1.3, mouthY - 0.2, -6.12), 0.38, 6.4, 0.3, IRON, SM)
	end
	p(m, "MouthLintel", base * F(0, mouthY + 4.2, -5.6), 9.2, 1, 2.4, BRONZE, SM)
	p(m, "LintelGold", base * F(0, mouthY + 4.25, -6.85), 2, 0.9, 0.2, GOLD, MET)

	-- Side copper feed pipes with patina collars.
	for _, sx in ipairs({-1, 1}) do
		cylY(m, "FeedPipe", base, sx * 6.4, 9, -1.5, 12, 2.1, COPPER, MET)
		cylY(m, "PipeCollar", base, sx * 6.4, 7, -1.5, 1, 2.6, PATINA, SM)
		cylY(m, "PipeCollar", base, sx * 6.4, 12, -1.5, 1, 2.6, GOLD, SM)
	end
end

local function anvilBig(m, base, scale)
	scale = scale or 1
	local function q(n, x, y, z, w, h, d, col, mat)
		return p(m, n, base * F(x * scale, y * scale, z * scale), w * scale, h * scale, d * scale, col, mat)
	end
	q("AnvilStump", 0, 1.5, 0, 5.6, 3.2, 5.6, "3B2A24", SM)
	q("StumpBand", 0, 2.6, 0, 5.8, 0.5, 5.8, IRON, SM)
	q("AnvilFoot", 0, 3.7, 0, 6.2, 1.2, 4.4, IRON, SM)
	q("AnvilWaist", 0, 4.9, 0, 3.8, 1.4, 2.8, "2F2B40", SM)
	q("AnvilBody", 0, 6.5, 0, 8.4, 1.8, 4, IRON, SM)
	q("AnvilFace", 0, 7.5, 0, 8.5, 0.3, 4.1, "7E8B9C", MET)
	-- Tapered horn toward -X.
	q("Horn1", -4.9, 6.7, 0, 1.8, 1.4, 2.8, IRON, SM)
	q("Horn2", -6.2, 6.8, 0, 1.2, 1.0, 1.8, IRON, SM)
	q("HornTip", -7.1, 6.9, 0, 0.8, 0.6, 1, GOLD, MET)
	-- Glowing billet on top + sparks.
	q("HotBillet", 0.8, 8, 0, 2.8, 0.6, 1.3, HEAT, NE)
	if scale >= 0.8 then
		local sparkHost = q("SparkHost", 0.8, 8.6, 0, 0.2, 0.2, 0.2, HEAT, NE, nil)
		sparkHost.Transparency = 1
		ctx.sparkEmitter(sparkHost, "FFE88A", "FF7A1E", 4, 5)
	end
end

local function cruciblePour(m, base)
	p(m, "CrucPad", base * F(0, 0.6, 0), 15, 1.4, 15, DARK, SM)
	p(m, "CrucTrim", base * F(0, 1.35, 0), 15.3, 0.3, 15.3, GOLD, SM)
	-- Frame columns at sides.
	for _, sx in ipairs({-1, 1}) do
		p(m, "CrucCol", base * F(sx * 6, 8, 1), 1.8, 15, 2.4, IRON, SM)
		p(m, "ColCollar", base * F(sx * 6, 4, 1), 2.2, 0.8, 2.8, COPPER, SM)
	end
	p(m, "CrucBeam", base * F(0, 15.4, 1), 14, 1.8, 3, IRON, SM)
	p(m, "CrucBeamGlow", base * F(0, 15.4, -0.56), 11, 0.5, 0.2, HEAT, NE)
	-- Tilted crucible pot pouring forward (-Z).
	local potB = base * F(0, 10.5, 0.5) * A(-0.58, 0, 0)
	cylY(m, "PotBody", potB, 0, 0, 0, 6.5, 6.8, IRON, SM)
	cylY(m, "PotBand", potB, 0, -1.4, 0, 0.9, 7.3, COPPER, SM)
	cylY(m, "PotLip", potB, 0, 3.1, 0, 0.7, 7.6, BRONZE, SM)
	cylY(m, "PotMelt", potB, 0, 2.75, 0, 0.3, 6.2, MOLTEN, NE)
	-- Mold basin with recessed molten pool at front.
	local moldB = base * F(0, 0, -5.2)
	p(m, "MoldFloor", moldB * F(0, 0.9, 0), 8.6, 1.2, 7.4, DARK, SM)
	p(m, "MoldMelt", moldB * F(0, 1.65, 0), 7, 0.4, 5.8, HEAT, NE)
	p(m, "MoldCore", moldB * F(0.5, 1.92, -0.4), 3.8, 0.16, 2.8, MOLTEN, NE)
	for _, sz in ipairs({-1, 1}) do
		p(m, "MoldWall", moldB * F(0, 1.6, sz * 3.35), 8.6, 2.4, 0.9, IRON, SM)
	end
	for _, sx in ipairs({-1, 1}) do
		p(m, "MoldWall", moldB * F(sx * 3.85, 1.6, 0), 0.9, 2.4, 5.8, IRON, SM)
	end
	-- Molten stream from pot lip to mold.
	local lipPos = (potB * F(0, 2.8, -3.4)).Position
	local hitPos = (moldB * F(0, 1.9, 0.3)).Position
	bar(m, "MeltStream", lipPos, hitPos, 1.15, HEAT, NE)
	bar(m, "MeltStreamCore", lipPos + V(0, 0, -0.35), hitPos + V(0, 0, -0.35), 0.5, MOLTEN, NE)
	local sHost = p(m, "SparkAnchor", moldB * F(0, 2.2, 0), 0.3, 0.3, 0.3, MOLTEN, NE, nil, 1)
	ctx.sparkEmitter(sHost, "FFF0A0", "FF6A1A", 9, 9)
end

local function moltenPool(m, base, w, d)
	w = w or 10 d = d or 8
	p(m, "PoolFloor", base * F(0, 0.5, 0), w + 1.4, 1.2, d + 1.4, IRON, SM)
	p(m, "PoolMelt", base * F(0, 1.25, 0), w, 0.3, d, "FF8A1E", NE)
	p(m, "PoolBright", base * F(-w * 0.18, 1.46, -d * 0.12), w * 0.42, 0.14, d * 0.32, MOLTEN, NE)
	p(m, "PoolBright", base * F(w * 0.22, 1.45, d * 0.18), w * 0.28, 0.12, d * 0.24, "FFE26A", NE)
	for _, sz in ipairs({-1, 1}) do
		p(m, "PoolRim", base * F(0, 1.3, sz * (d * 0.5 + 0.4)), w + 1.6, 1.8, 0.8, IRON, SM)
	end
	for _, sx in ipairs({-1, 1}) do
		p(m, "PoolRim", base * F(sx * (w * 0.5 + 0.4), 1.3, 0), 0.8, 1.8, d, IRON, SM)
	end
	local sHost = p(m, "PoolSpark", base * F(0, 1.8, 0), 0.2, 0.2, 0.2, HEAT, NE, nil, 1)
	ctx.sparkEmitter(sHost, "FFE88A", "FF5A1E", 5, 7)
end

local function quenchPool(m, base)
	local w, d = 9, 7
	p(m, "QFloor", base * F(0, 0.5, 0), w + 1.6, 1.2, d + 1.6, IRON, SM)
	p(m, "QWater", base * F(0, 1.2, 0), w, 0.4, d, "18B8C6", SM)
	for i = 1, 5 do
		local ox = ((i * 37) % 60) / 10 - 3
		local oz = ((i * 53) % 40) / 10 - 2
		p(m, "Foam", base * F(ox, 1.52, oz), 1.4, 0.3, 1.2, "EAFFFF", SM)
	end
	for _, sz in ipairs({-1, 1}) do
		p(m, "QRim", base * F(0, 1.4, sz * (d * 0.5 + 0.4)), w + 1.8, 2, 0.8, PATINA, SM)
	end
	for _, sx in ipairs({-1, 1}) do
		p(m, "QRim", base * F(sx * (w * 0.5 + 0.4), 1.4, 0), 0.8, 2, d, PATINA, SM)
	end
	local host = p(m, "SteamHost", base * F(-3, 2.3, -3), 0.3, 0.3, 0.3, "FFFFFF", SM, nil, 1)
	ctx.smokeEmitter(host, "FFFFFF", "E0FFFF", 2.5, 6)
end

local function jibCrane(m, base, h)
	h = h or 26
	p(m, "CranePad", base * F(0, 1, 0), 7, 2.2, 7, DARK, SM)
	-- Lattice tower 4 corner posts + braces.
	for _, sx in ipairs({-1, 1}) do
		for _, sz in ipairs({-1, 1}) do
			p(m, "TowerPost", base * F(sx * 1.8, h * 0.5 + 1, sz * 1.8), 0.7, h, 0.7, GOLD, SM)
		end
	end
	local levels = math.floor(h / 4.5)
	for i = 1, levels do
		local y = 1 + i * (h / levels)
		p(m, "TowerBrace", base * F(0, y, -1.8), 4.3, 0.5, 0.5, IRON, SM)
		p(m, "TowerBrace", base * F(0, y, 1.8), 4.3, 0.5, 0.5, IRON, SM)
		p(m, "TowerBraceS", base * F(-1.8, y, 0), 0.5, 0.5, 4.3, IRON, SM)
		p(m, "TowerBraceS", base * F(1.8, y, 0), 0.5, 0.5, 4.3, IRON, SM)
	end
	local topY = h + 1
	p(m, "Cab", base * F(0, topY + 2, -0.6), 4.8, 3.6, 4.6, IRON, SM)
	p(m, "CabWindow", base * F(0, topY + 2.3, -2.96), 3.4, 1.8, 0.16, HEAT, NE)
	p(m, "Apex", base * F(0, topY + 5.4, 0), 2.4, 4, 2.4, GOLD, SM)
	-- Jib forward (-Z) and counter-jib (+Z).
	local jibLen = 22
	p(m, "JibLower", base * F(0, topY + 4.2, -jibLen * 0.5), 1.6, 1.2, jibLen, GOLD, SM)
	p(m, "JibUpper", base * F(0, topY + 6.8, -jibLen * 0.5 + 1), 1.1, 0.8, jibLen - 2, GOLD, SM)
	for i = 1, 6 do
		local z1 = -i * 3.2
		bar(m, "JibDiag", (base * F(0, topY + 4.6, z1)).Position, (base * F(0, topY + 6.5, z1 - 2)).Position, 0.42, IRON, SM)
	end
	p(m, "CounterJib", base * F(0, topY + 4.2, 6), 2.6, 1.4, 12, IRON, SM)
	p(m, "CounterWeight", base * F(0, topY + 2.6, 10), 4.6, 4, 3.6, "5C5668", SM)
	p(m, "CounterStripe", base * F(0, topY + 3.4, 8.15), 4.7, 0.7, 0.2, GOLD, SM)
	-- Tension cables and hoist.
	bar(m, "StayCable", (base * F(0, topY + 7.2, 0)).Position, (base * F(0, topY + 6.8, -jibLen + 1)).Position, 0.26, DARK, SM)
	bar(m, "StayCable", (base * F(0, topY + 7.2, 0)).Position, (base * F(0, topY + 4.8, 11)).Position, 0.26, DARK, SM)
	local hoistZ = -jibLen + 4
	p(m, "HoistCable", base * F(0, topY - 0.5, hoistZ), 0.24, 10, 0.24, DARK, SM)
	p(m, "HookBlock", base * F(0, topY - 5.8, hoistZ), 1.6, 1.4, 1.2, GOLD, MET)
	-- Suspended ladle with glowing melt.
	local ladleB = base * F(0, topY - 9, hoistZ)
	cylY(m, "LadleBody", ladleB, 0, 0, 0, 4, 4.8, IRON, SM)
	cylY(m, "LadleRim", ladleB, 0, 1.8, 0, 0.6, 5.2, COPPER, SM)
	cylY(m, "LadleMelt", ladleB, 0, 1.95, 0, 0.25, 3.8, HEAT, NE)
end

local function sawtoothFoundry(m, base, w, h, d)
	w = w or 26 h = h or 24 d = d or 22
	p(m, "FoundBase", base * F(0, 1.2, 0), w + 2, 2.6, d + 2, DARK, SM)
	p(m, "FoundBody", base * F(0, 2.4 + h * 0.5, 0), w, h, d, "432D2B", SM)
	-- Pilasters and bronze bands.
	for i = 0, 4 do
		local x = -w * 0.5 + i * (w / 4)
		p(m, "Pilaster", base * F(x, 2.4 + h * 0.5, -d * 0.5 - 0.4), 1.2, h + 0.3, 0.8, IRON, SM)
	end
	p(m, "BronzeBelt", base * F(0, 2.4 + h * 0.7, 0), w + 0.5, 1.1, d + 0.5, BRONZE, SM)
	-- Sawtooth stepped roof: 4 teeth across X.
	local teeth = 4
	local tw = w / teeth
	for i = 0, teeth - 1 do
		local tx0 = -w * 0.5 + i * tw
		for s = 1, 3 do
			local stepW = tw / 3
			local sh = 1.5 * s
			p(m, "RoofStep", base * F(tx0 + (s - 0.5) * stepW, 2.4 + h + sh * 0.5, 0), stepW, sh, d + 0.4, i % 2 == 0 and IRON or "2E2836", SM)
		end
		-- Glowing skylight riser facing -X/-Z.
		p(m, "Skylight", base * F(tx0 + 0.15, 2.4 + h + 2.2, 0), 0.3, 3.6, d - 1.5, HEAT, NE)
	end
	-- Big furnace doors on front (-Z).
	for _, dx in ipairs({-w * 0.24, w * 0.24}) do
		p(m, "DoorFrame", base * F(dx, 6.8, -d * 0.5 - 0.5), 8, 9.6, 1.2, DARK, SM)
		p(m, "DoorGlow", base * F(dx, 6.4, -d * 0.5 - 1.12), 6.2, 7.4, 0.2, "FF7A1E", NE)
		for b = -1, 1 do
			p(m, "DoorBar", base * F(dx + b * 1.7, 6.4, -d * 0.5 - 1.3), 0.45, 7.6, 0.25, IRON, SM)
		end
	end
	-- Rooftop exhaust stacks with smoke.
	for _, dx in ipairs({-w * 0.28, w * 0.28}) do
		local cap = cylY(m, "RoofStack", base, dx, 2.4 + h + 9, 3, 12, 3.6, STEEL, SM)
		cylY(m, "StackCap", base, dx, 2.4 + h + 15.2, 3, 1.2, 4.4, IRON, SM)
		ctx.smokeEmitter(cap, "7E706E", "E5D8CE", 5, 12)
	end
end

local function pressureVessel(m, base)
	p(m, "VesselPad", base * F(0, 0.8, 0), 12, 1.8, 7.5, DARK, SM)
	for _, sx in ipairs({-3.5, 3.5}) do
		p(m, "Cradle", base * F(sx, 2.2, 0), 1.4, 2, 6, IRON, SM)
	end
	cylX(m, "TankBody", base, 0, 4.8, 0, 10, 5.4, STEEL, SM)
	for _, sx in ipairs({-5.2, 5.2}) do
		cylX(m, "TankCap", base, sx, 4.8, 0, 0.9, 5.7, COPPER, MET)
	end
	cylY(m, "ValvePost", base, 0, 8.4, 0, 2.4, 1, GOLD, MET)
	p(m, "Gauge", base * F(2, 8, -2.4), 2, 2, 1.2, BRONZE, SM)
	p(m, "GaugeFace", base * F(2, 8, -3.05), 1.4, 1.4, 0.16, MOLTEN, NE)
end

-- Wall-mounted forge stations on inner cliff X=+-48 (Y -17..18, below Fringe).
local function forgeWallStation(mWall, side, z, kind)
	local function build(m, zz)
		local function wb(y, zOff, wy, wz, depth, col, mat)
			local xi = side * (48 - depth)
			local xo = side * 48.15
			return p(m, "ForgeWallPart", F((xi + xo) * 0.5, y, zz + zOff), math.abs(xo - xi), wy, wz, col, mat)
		end
		if kind == 1 then
			wb(0, 0, 33, 11.2, 0.7, BASALT, SM)
			for _, zOff in ipairs({-3.4, 0, 3.4}) do
				wb(0, zOff, 29, 2.1, 2.3, COPPER, MET)
				wb(8, zOff, 1.2, 2.7, 2.7, GOLD, SM)
				wb(-8, zOff, 1.2, 2.7, 2.7, PATINA, SM)
			end
			wb(0, 0, 27, 0.7, 1.1, EMBER, NE)
			wb(15, 0, 1.2, 10.8, 2.5, IRON, SM)
			wb(-15, 0, 1.2, 10.8, 2.5, IRON, SM)
		elseif kind == 2 then
			wb(0, 0, 30, 11.4, 0.8, IRON, SM)
			wb(0, 0, 22, 9.2, 1.0, "FF6A1A", NE)
			wb(-3, 0, 9, 6.6, 1.15, MOLTEN, NE)
			for k = -3, 3 do
				wb(0, k * 1.4, 22.5, 0.45, 1.65, DARK, SM)
			end
			wb(12.2, 0, 1.8, 12.2, 2.0, BRONZE, SM)
			wb(-12.2, 0, 1.8, 12.2, 2.0, BRONZE, SM)
			for _, yy in ipairs({-12.2, 12.2}) do
				for _, dz in ipairs({-4.8, 0, 4.8}) do
					cylX(m, "Rivet", F(side * 46.4, yy, zz + dz), 0, 0, 0, 0.6, 1.1, GOLD, MET)
				end
			end
		else
			wb(0, 0, 28, 11, 0.6, "2C2836", SM)
			for _, zOff in ipairs({-2.8, 2.8}) do
				cylY(m, "WallTank", F(side * 45.9, 0, zz + zOff), 0, 0, 0, 22, 4, STEEL, SM)
				cylY(m, "TankBand", F(side * 45.9, 5, zz + zOff), 0, 0, 0, 1.1, 4.4, COPPER, SM)
				cylY(m, "TankBand", F(side * 45.9, -5, zz + zOff), 0, 0, 0, 1.1, 4.4, GOLD, SM)
			end
			wb(0, 0, 4.4, 2.8, 2.5, BRONZE, SM)
		end
	end
	local xInner, xOuter = side * 44.7, side * 48.15
	local x1, x2 = math.min(xInner, xOuter), math.max(xInner, xOuter)
	for _, dz in ipairs({0, 2.6, -2.6, 4.4, -4.4}) do
		local zz = z + dz
		local b = {x1, x2, -17.5, 18.5, zz - 6.5, zz + 6.5}
		local ok = ctx.placeBounds(mWall, "ForgeWallUnit", b, 0.2, function(m) build(m, zz) end)
		if ok then return ok end
	end
	return nil
end

-- High overhead gantry bridge with hanging ladle loads at |X|=32 (away from center flight camera).
local function gantryBridge(mTerr, z, deckY)
	local g = Instance.new("Model") g.Name = "ForgeGantry" g.Parent = mTerr
	for _, s in ipairs({-1, 1}) do
		local bx = s * 59
		if ctx.clearBounds(bx - 5.5, bx + 5.5, 29.5, deckY + 4, z - 5.5, z + 5.5, 0.5) then
			local b = F(bx, 29.5, z)
			p(g, "PierFoot", b * F(0, 1.5, 0), 11, 3.2, 11, DARK, SM)
			p(g, "Pier", b * F(0, (deckY - 29.5) * 0.5, 0), 7.5, deckY - 29.5, 7.5, IRON, SM)
			for yy = 6, deckY - 29.5 - 4, 6 do
				p(g, "PierBand", b * F(0, yy, 0), 8.2, 1.2, 8.2, yy % 12 == 0 and GOLD or COPPER, SM)
			end
			ctx.addBlocker(bx - 5.5, bx + 5.5, 29.5, deckY + 3, z - 5.5, z + 5.5)
		end
	end
	p(g, "Girder", F(0, deckY, z), 126, 3, 6, IRON, SM)
	p(g, "GirderTop", F(0, deckY + 4.5, z), 126, 1.4, 2, GOLD, SM)
	for i = -10, 10 do
		local x = i * 6
		p(g, "GirderPost", F(x, deckY + 2.2, z), 0.9, 4, 0.9, BRONZE, SM)
	end
	-- Copper pipes along girder and hazard stripe.
	p(g, "BusPipe", F(0, deckY - 2.2, z - 3.2), 120, 1.2, 1.2, COPPER, MET)
	p(g, "BusPipeGlow", F(0, deckY - 1.4, z - 3.3), 118, 0.25, 0.5, HEAT, NE)
	-- Two suspended chains & crucibles at X=+-32 down to Y~28.
	for _, sx in ipairs({-1, 1}) do
		local hx = sx * 32
		p(g, "ChainBar", F(hx, (deckY - 3 + 31) * 0.5, z), 0.45, deckY - 34, 0.45, DARK, MET)
		p(g, "ChainHook", F(hx, 30.5, z), 1.8, 1.6, 1.4, GOLD, MET)
		local lb = F(hx, 27, z)
		cylY(g, "HangLadle", lb, 0, 0, 0, 4.5, 6.2, IRON, SM)
		cylY(g, "HangLadleRim", F(hx, 29, z), 0, 0, 0, 0.7, 6.8, COPPER, SM)
		cylY(g, "HangMelt", F(hx, 29.2, z), 0, 0, 0, 0.3, 5, HEAT, NE)
		ctx.addBlocker(hx - 4, hx + 4, 23, deckY, z - 4, z + 4)
	end
	ctx.addBlocker(-63, 63, deckY - 4, deckY + 6, z - 4, z + 4)
end

-- =========================================================================
-- 1. Inner walls.
-- =========================================================================
for _, side in ipairs({-1, 1}) do
	for i = 1, 7 do
		local z1 = -440 - (i - 1) * 18
		local zc = math.max(-562, z1 - 9) + (side < 0 and 1.5 or 0)
		forgeWallStation(mWall, side, zc, (i % 3) + 1)
	end
end
-- Patina copper wall pipes running horizontally along Z on inner wall (LZUGround? No, props avoid via clear check).
-- High gantry bridges first on terraces.
gantryBridge(mTerr, -470, 51)
gantryBridge(mTerr, -540, 54)
task.wait()

-- =========================================================================
-- 2. Lane floor: fill real gaps between coils and stacks with forge props.
-- =========================================================================
for _, s in ipairs({-1, 1}) do
	local fMinX = s > 0 and 18.2 or -46.8
	local fMaxX = s > 0 and 46.8 or -18.2
	-- Jib cranes on floor along outer lane edges (aiming inward over lane edges).
	for i = 1, 4 do
		ctx.placeReal(mLane, "FloorJibCrane", {
			x = s * 41, y = -22, z = -450 - (i - 1) * 34, lx = -s * 0.92, lz = 0.38,
			minX = fMinX, maxX = fMaxX, minZ = -566, maxZ = -442, searchR = 12, pad = 0.5,
		}, function(m, base) jibCrane(m, base, 38) end)
	end
	local floorMed = {
		function(m, base) cruciblePour(m, base) end,
		function(m, base) anvilBig(m, base, 0.95) end,
		function(m, base) moltenPool(m, base, 8.5, 6.5) end,
		function(m, base) lib.ingotStack(m, base, rng, COPPER, GOLD) end,
		function(m, base) quenchPool(m, base) end,
		function(m, base) pressureVessel(m, base) end,
	}
	for i = 1, 28 do
		local fn = floorMed[(i + (s < 0 and 3 or 0) - 1) % #floorMed + 1]
		ctx.placeReal(mLane, "ForgeFloor" .. (i % #floorMed), {
			x = s * (i % 3 == 0 and 25 or 33), y = -22, z = -443 - (i - 1) * 4.4,
			lx = -s * 0.85, lz = 0.52, minX = fMinX, maxX = fMaxX, minZ = -566, maxZ = -442, searchR = 12, pad = 0.35,
		}, fn)
	end
	-- Lamps along lane.
	for i = 1, 16 do
		ctx.placeReal(mLane, "ForgeLamp", {
			x = s * 18.5, y = -22, z = -445 - (i - 1) * 7.5,
			lx = -s, lz = 0.3, minX = s > 0 and 18 or -24, maxX = s > 0 and 24 or -18, minZ = -566, maxZ = -442, searchR = 6, pad = 0.2,
		}, function(m, base) lib.lampPost(m, base, IRON, "FFD86B", COPPER, 9) end)
	end
end
task.wait()

-- =========================================================================
-- 3. Inner & upper terraces: blast furnaces, anvil yards, cranes, pipes, vessels.
-- =========================================================================
for _, s in ipairs({-1, 1}) do
	local inMinX, inMaxX = (s > 0 and 48.5 or -66.6), (s > 0 and 66.6 or -48.5)
	local lx, lz = -s * 0.92, 0.38

	-- Pass 1: blast furnace landmarks (6 per side).
	for i = 1, 6 do
		local h = ({34, 42, 30, 38, 44, 33})[(i + (s < 0 and 2 or 0) - 1) % 6 + 1]
		ctx.placeReal(mTerr, "TerrFurnace", {
			x = s * 57.5, y = 29.5, z = -448 - (i - 1) * 22, lx = lx, lz = lz,
			minX = inMinX, maxX = inMaxX, minZ = -566, maxZ = -442, searchR = 10, pad = 0.7,
		}, function(m, base) blastFurnace(m, base, h) end)
	end

	-- Pass 2: medium props (cranes, crucibles, anvils, vessels, quench pools, pipe rigs).
	local terrMed = {
		function(m, base) blastFurnace(m, base, 25) end,
		function(m, base) cruciblePour(m, base) end,
		function(m, base) pressureVessel(m, base) end,
		function(m, base) anvilBig(m, base, 1.2) end,
		function(m, base) quenchPool(m, base) end,
		function(m, base) lib.pipeRig(m, base, COPPER, IRON, PATINA, HEAT) end,
	}
	for i = 1, 26 do
		local fn = terrMed[(i - 1) % #terrMed + 1]
		ctx.placeReal(mTerr, "TerrForgeMed" .. (i % #terrMed), {
			x = s * (i % 2 == 0 and 54 or 61), y = 29.5, z = -444 - i * 4.8,
			lx = lx, lz = lz, minX = inMinX, maxX = inMaxX, minZ = -566, maxZ = -442, searchR = 11, pad = 0.35,
		}, fn)
	end

	-- Pass 3: small ingot stacks / lamps / crates on inner terrace gaps.
	for i = 1, 26 do
		ctx.placeReal(mTerr, "TerrIngotSmall" .. (i % 3), {
			x = s * (i % 2 == 0 and 51 or 64), y = 29.5, z = -444 - i * 4.8,
			lx = -s, lz = 0.3, minX = inMinX, maxX = inMaxX, minZ = -566, maxZ = -442, searchR = 10, pad = 0.25,
		}, function(m, base)
			if i % 3 == 1 then lib.ingotStack(m, base, rng, COPPER, GOLD)
			elseif i % 3 == 2 then lib.lampPost(m, base, IRON, HEAT, COPPER, 10)
			else lib.crateStack(m, base, rng, IRON, GOLD, HEAT) end
		end)
	end

	-- Upper terrace (Y=37.5): pipes, vessels, anvils, small furnaces, chimneys, lamps.
	local upMinX, upMaxX = (s > 0 and 68.3 or -79.7), (s > 0 and 79.7 or -68.3)
	local upFns = {
		function(m, base) pressureVessel(m, base) end,
		function(m, base) lib.pipeRig(m, base, COPPER, IRON, BRASS, HEAT) end,
		function(m, base) anvilBig(m, base, 0.85) end,
		function(m, base) lib.lampPost(m, base, IRON, HEAT, COPPER, 11) end,
		function(m, base) lib.ingotStack(m, base, rng, COPPER, GOLD) end,
		function(m, base) blastFurnace(m, base, 22) end,
	}
	for i = 1, 24 do
		local fn = upFns[(i + (s < 0 and 1 or 0) - 1) % #upFns + 1]
		ctx.placeReal(mTerr, "UpForge" .. (i % #upFns), {
			x = s * 74, y = 37.5, z = -444 - i * 5.2,
			lx = -s * 0.88, lz = 0.47, minX = upMinX, maxX = upMaxX, minZ = -566, maxZ = -442, searchR = 9, pad = 0.25,
		}, fn)
	end

	-- Spinning gear assemblies mounted on inner cliff wall brackets (Spin movers in Festival).
	for j = 1, 8 do
		local radius = 4.4 + (j % 3) * 0.9
		local gy = 1 + (j % 3) * 4.5
		local gz = -448 - (j - 1) * 15 + (s < 0 and 5 or 0)
		local rot = CFrame.lookAt(V(0, 0, 0), V(-s, 0, 0)).Rotation
		-- Compute gear local AABB at candidate rotation by testing one prototype.
		local probe = Instance.new("Model")
		lib.gearBody(probe, CFrame.new(V(0, gy, gz)) * rot, radius, 14, IRON, COPPER, GOLD, HEAT)
		local px1, px2, py1, py2, pz1, pz2 = math.huge, -math.huge, math.huge, -math.huge, math.huge, -math.huge
		for _, pt in probe:GetChildren() do
			local a1, a2, b1, b2, c1, c2 = ctx.computeAABB(pt.CFrame, pt.Size)
			px1 = math.min(px1, a1) px2 = math.max(px2, a2)
			py1 = math.min(py1, b1) py2 = math.max(py2, b2)
			pz1 = math.min(pz1, c1) pz2 = math.max(pz2, c2)
		end
		probe:Destroy()
		local baseCx = s * 45.6
		for _, dz in ipairs({0, 6, -6, 10, -10}) do
			local cx, cz = baseCx, gz + dz
			local exHalf = (px2 - px1) * 0.5
			local ezHalf = (pz2 - pz1) * 0.5
			local b = {cx - exHalf - 0.6, cx + exHalf + 0.6, py1 - 0.2, py2 + 0.2, cz - ezHalf - 0.5, cz + ezHalf + 0.5}
			-- Ensure gear sits in front of wall (not inside Clay X 48..56): shift center away from wall until inner X > 39.
			local shiftX = 0
			if s > 0 and b[2] > 47.8 then shiftX = 47.8 - b[2] end
			if s < 0 and b[1] < -47.8 then shiftX = -47.8 - b[1] end
			for i = 1, 6 do b[i] = b[i] + (i <= 2 and shiftX or 0) end
			cx = cx + shiftX
			if ctx.clearBounds(b[1], b[2], b[3], b[4], b[5], b[6], 0.4) then
				local gearCf = CFrame.new(cx, gy, cz) * rot
				ctx.placeBounds(mWall, "GearMountBox", {s > 0 and 47.2 or -48.15, s > 0 and 48.15 or -47.2, gy - 2, gy + 2, cz - 2, cz + 2}, 0.05, function(mm)
					p(mm, "GearBracket", F(s * 47.65, gy, cz), 1.2, 4, 4, IRON, SM)
				end)
				ctx.addBlocker(b[1], b[2], b[3], b[4], b[5], b[6])
				ctx.spinModel(movers, "ForgeGear", gearCf, (j % 2 == 0 and 0.65 or -0.65), function(gm, gcf)
					lib.gearBody(gm, gcf, radius, 14, IRON, j % 2 == 0 and COPPER or GOLD, BRONZE, HEAT)
				end)
				break
			end
		end
	end
end

-- =========================================================================
-- 4. Outer terraces: foundry halls, furnace yards, quench ponds, cranes, gears.
-- =========================================================================
for _, s in ipairs({-1, 1}) do
	local aMinX, aMaxX = (s > 0 and 80.7 or -119.3), (s > 0 and 119.3 or -80.7)
	local lx, lz = -s * 0.86, 0.5

	local bigFns = {
		function(m, base) sawtoothFoundry(m, base, 26, 22 + rng:NextInteger(0, 6), 22) end,
		function(m, base) blastFurnace(m, base, 46 + rng:NextInteger(0, 10)) end,
		function(m, base)
			-- Blast furnace pair on shared platform.
			blastFurnace(m, base * F(-7.5, 0, 0), 32)
			blastFurnace(m, base * F(7.5, 0, 0), 38)
		end,
		function(m, base) jibCrane(m, base, 34) end,
		function(m, base)
			-- Foundry with chimney yard.
			sawtoothFoundry(m, base, 22, 18, 20)
		end,
	}
	for i = 1, 16 do
		local fn = bigFns[(i + (s < 0 and 2 or 0) - 1) % #bigFns + 1]
		ctx.placeOuterReal(mOuter, "ForgeOutLand" .. (i % 5), {
			x = s * (i % 2 == 0 and 93 or 107), z = -444 - (i - 1) * 8, lx = lx, lz = lz,
			minX = aMinX, maxX = aMaxX, minZ = -566, maxZ = -442, searchR = 14, pad = 0.8,
		}, fn)
	end

	local medOut = {
		function(m, base) moltenPool(m, base, 10, 8) end,
		function(m, base) quenchPool(m, base) end,
		function(m, base) cruciblePour(m, base) end,
		function(m, base) pressureVessel(m, base) end,
		function(m, base) lib.ingotStack(m, base, rng, COPPER, GOLD) end,
		function(m, base) anvilBig(m, base, 1.1) end,
		function(m, base) lib.pipeRig(m, base, COPPER, IRON, PATINA, HEAT) end,
	}
	for i = 1, 38 do
		local fn = medOut[(i - 1) % #medOut + 1]
		ctx.placeOuterReal(mOuter, "ForgeOutMed" .. (i % #medOut), {
			x = s * (85 + (i * 11) % 32), z = -444 - i * 3.2, lx = lx, lz = lz,
			minX = aMinX, maxX = aMaxX, minZ = -566, maxZ = -442, searchR = 12, pad = 0.4,
		}, fn)
	end

	-- Terrace B runs with explicit bounds (landmarks + props).
	for k = 28, 35 do
		local row = ctx.rowsByK[k]
		if row.sides[s].hasB then
			local prev = ctx.rowsByK[k - 1]
			if not (prev and prev.sides[s].hasB and prev.sides[s].runId == row.sides[s].runId) then
				local kEnd = k
				while kEnd + 1 <= 35 do
					local nx = ctx.rowsByK[kEnd + 1].sides[s]
					if nx.hasB and nx.runId == row.sides[s].runId then kEnd += 1 else break end
				end
				local si = row.sides[s]
				local zHi = -16 * k + 7.5
				local zLo = -16 * kEnd - 7.5
				local xLo, xHi = 120.6, si.bEnd - 0.6
				if s < 0 then xLo, xHi = -si.bEnd + 0.6, -120.6 end
				-- One large hall/furnace on B if run wide enough, plus medium props.
				if xHi - xLo > 22 then
					ctx.placeOuterReal(mOuter, "B_Foundry", {
						x = (xLo + xHi) * 0.5, z = (zHi + zLo) * 0.5, lx = lx, lz = lz,
						minX = xLo, maxX = xHi, minZ = zLo, maxZ = zHi, pad = 0.8,
					}, function(m, base) sawtoothFoundry(m, base, 20, 16, 18) end)
				end
				for j = 1, 8 do
					local fn = medOut[(j + k) % #medOut + 1]
					ctx.placeOuterReal(mOuter, "ForgeB" .. (j % #medOut), {
						x = (xLo + xHi) * 0.5, z = zHi - (j - 1) * ((zHi - zLo) / 7), lx = lx, lz = lz,
						minX = xLo, maxX = xHi, minZ = zLo, maxZ = zHi, pad = 0.35,
					}, fn)
				end
			end
		end
	end

	-- Islet landmarks in Z5 range.
	for _, isl in ipairs(ctx.islets) do
		if isl.z <= -436 and isl.z >= -572 then
			local ix, iz = isl.x, isl.z
			ctx.placeOuterReal(mOuter, "Z5Islet", {
				x = ix, z = iz, lx = -s * 0.85, lz = 0.5,
				minX = ix - 10.5, maxX = ix + 10.5, minZ = iz - 10.5, maxZ = iz + 10.5, pad = 0.4,
			}, function(m, base)
				if rng:NextNumber() < 0.5 then blastFurnace(m, base, 34) else sawtoothFoundry(m, base, 18, 15, 17) end
			end)
		end
	end
	task.wait()
end

-- Sky: balloons, clouds and floating ember motes.
local copperBalloons = {
	{basket = "5C321E", basketRim = "2E1E1C", burner = "FFBE3B", stripes = {"EF7423", "FFBF4D", "F8ECD8", "B85A24"}},
	{basket = "4A2A20", basketRim = "2A1B22", burner = "FFD066", stripes = {"174752", "FFBF4D", "EF7423", "0F9B8E"}},
	{basket = "5C321E", basketRim = "2E1E1C", burner = "FFC850", stripes = {"FFBF4D", "EF7423", "FFF2D8", "FF8A2B"}},
}
local z5BalloonSpots = {{-38, 42, -462}, {39, 48, -496}, {-42, 54, -532}, {36, 62, -552}, {-78, 66, -472}, {84, 68, -516}, {-108, 62, -548}, {112, 64, -452}}
for j, sp in ipairs(z5BalloonSpots) do
	local x, y, z = sp[1], sp[2], sp[3]
	if ctx.clearBounds(x - 7.5, x + 7.5, y, y + 28, z - 7.5, z + 7.5, 0.6) then
		ctx.floatModel(movers, "ForgeBalloon" .. j, V(x, y, z), j * 1.5, function(bm, home)
			lib.balloon(bm, home, copperBalloons[(j - 1) % #copperBalloons + 1], 0.88 + (j % 3) * 0.12)
		end)
		ctx.addBlocker(x - 7.5, x + 7.5, y, y + 28, z - 7.5, z + 7.5)
	end
end

for j = 1, 8 do
	local host = ctx.moteEmitter(V((j % 2 == 0 and 1 or -1) * (16 + (j % 3) * 8), -8 + (j % 3) * 5, -448 - j * 15), "FFD25A", "FF6A1A", 0.42, 5, 22)
	host.Parent = mFX
end

for j = 1, 14 do
	local s = j % 2 == 1 and -1 or 1
	local x = s * (56 + (j * 31) % 120)
	local z = -434 - (j * 13) % 146
	local y = 80 + (j * 7) % 22
	local sc = 0.8 + (j % 3) * 0.2
	ctx.placeReal(mSky, "Cloud", {
		x = x, y = y, z = z, air = true, lx = 0, lz = -1,
		minX = x - 16, maxX = x + 16, minZ = z - 16, maxZ = z + 16, pad = 1.5, silent = true,
	}, function(m, base) lib.cloudPuff(m, base, rng, sc) end)
end

local fixedN = ctx.fixCoplanar()
game:GetService("Selection"):Set({})
local modelsN, partsN = 0, 0
for _, d in root:GetDescendants() do
	if d:IsA("Model") then modelsN += 1 elseif d:IsA("BasePart") then partsN += 1 end
end
local missedTotal = 0 for _, v in ctx.missed do missedTotal += v end
end

do
local ctx = _G.__LZU
assert(ctx and ctx.placeReal, "Run z5 first")
local F, A, V, C, pi = ctx.F, ctx.A, ctx.V, ctx.C, ctx.pi
local SM, NE, GL, MET = ctx.SM, ctx.NE, ctx.GL, ctx.MET
local p, cylY, cylZ, cylX, bar = ctx.p, ctx.cylY, ctx.cylZ, ctx.cylX, ctx.bar
local lib = ctx.lib
local root = ctx.world.LZU_CopperForge
local mWall, mLane, mTerr, mOuter = root.Walls, root.Lane, root.Terraces, root.Outer
local movers = ctx.moversRoot.Movers_Z5
local rng = Random.new(51515)
ctx.tag = "z5b"
ctx.missed = {}
ctx.rebuildIndex()

local IRON, DARK, STEEL = "252539", "191724", "174752"
local COPPER, BRONZE, GOLD, HEAT, MOLTEN = "EF7423", "B85A24", "FFBF4D", "FFAC23", "FFD84D"
local PATINA = "0F9B8E"

-- Local compact builders (avoid huge prototype sizes for tight floor gaps).
local function anvilSmall(m, base, s)
	s = s or 1
	local function q(x, y, z, w, h, d, col, mat)
		p(m, "AnvilPart", base * F(x * s, y * s, z * s), w * s, h * s, d * s, col, mat)
	end
	q(0, 1.4, 0, 5, 2.8, 5, "3B2A24")
	q(0, 3.3, 0, 5.6, 1, 4, IRON)
	q(0, 4.6, 0, 3.4, 1.6, 2.6, "2F2B40")
	q(0, 6.1, 0, 7.4, 1.4, 3.6, IRON)
	q(0, 6.9, 0, 7.5, 0.25, 3.7, "7E8B9C", MET)
	q(-4.3, 6.2, 0, 1.5, 1.1, 2.2, IRON)
	q(-5.3, 6.3, 0, 0.9, 0.7, 1.4, GOLD, MET)
	q(0.6, 7.3, 0, 2.4, 0.5, 1.1, HEAT, NE)
end

local function meltPan(m, base, w, d)
	w = w or 7.5 d = d or 5.5
	p(m, "PanBase", base * F(0, 0.55, 0), w + 1.2, 1.3, d + 1.2, IRON, SM)
	p(m, "PanMelt", base * F(0, 1.25, 0), w, 0.3, d, "FF8A1E", NE)
	p(m, "PanGlowCore", base * F(-0.8, 1.45, 0.4), w * 0.45, 0.14, d * 0.4, MOLTEN, NE)
	for _, sz in ipairs({-1, 1}) do
		p(m, "PanRim", base * F(0, 1.3, sz * (d * 0.5 + 0.3)), w + 1.4, 1.6, 0.6, IRON, SM)
	end
	for _, sx in ipairs({-1, 1}) do
		p(m, "PanRim", base * F(sx * (w * 0.5 + 0.3), 1.3, 0), 0.6, 1.6, d, IRON, SM)
	end
end

-- 1. Floor compact forge props in inter-coil gaps (axis-aligned preferred via yaws).
local floorFns = {
	function(m, base) anvilSmall(m, base, 0.85) end,
	function(m, base) meltPan(m, base, 7.5, 5.5) end,
	function(m, base) lib.ingotStack(m, base, rng, COPPER, GOLD) end,
	function(m, base) lib.crateStack(m, base, rng, IRON, GOLD, HEAT) end,
	function(m, base) lib.capacitorBank(m, base, rng, COPPER, GOLD, HEAT, "E8D8C8") end,
}
for _, s in ipairs({-1, 1}) do
	local fMinX = s > 0 and 18.2 or -46.5
	local fMaxX = s > 0 and 46.5 or -18.2
	for i = 1, 36 do
		local fn = floorFns[(i - 1) % #floorFns + 1]
		ctx.placeReal(mLane, "Z5FloorFill" .. (i % 5), {
			x = s * (i % 2 == 0 and 24 or 31), y = -22, z = -443 - i * 3.4,
			lx = 0, lz = 1, yaws = {0, pi}, -- long axis along world X, thin Z footprint fits between coils!
			minX = fMinX, maxX = fMaxX, minZ = -566, maxZ = -442, searchR = 10, pad = 0.25,
		}, fn)
	end
	-- Lava/ingot props along inner lane lip near rails (X 18..24) with narrow footprint.
	for i = 1, 18 do
		ctx.placeReal(mLane, "Z5LaneAccent" .. (i % 3), {
			x = s * 20, y = -22, z = -445 - i * 6.8,
			lx = 0, lz = 1, yaws = {0, pi},
			minX = s > 0 and 17.8 or -24, maxX = s > 0 and 24 or -17.8, minZ = -566, maxZ = -442, searchR = 8, pad = 0.2,
		}, function(m, base)
			if i % 3 == 1 then meltPan(m, base, 5.5, 4)
			elseif i % 3 == 2 then anvilSmall(m, base, 0.62)
			else lib.ingotStack(m, base, rng, COPPER, GOLD) end
		end)
	end
end
task.wait()

-- 2. Inner terrace boost with axis-aligned orientations (furnaces, crucibles, pipes, quench).
for _, s in ipairs({-1, 1}) do
	local inMinX, inMaxX = (s > 0 and 48.5 or -66.6), (s > 0 and 66.6 or -48.5)
	local terrFns = {
		function(m, base)
			-- Compact blast furnace tower with glowing front grill.
			p(m, "BFBase", base * F(0, 1.4, 0), 10, 3, 10, DARK, SM)
			p(m, "BFBody", base * F(0, 9, 0.5), 8.4, 12, 8.2, "5A2E22", SM)
			cylY(m, "BFCollar", base, 0, 15.6, 0.5, 1.4, 9.2, COPPER, SM)
			cylY(m, "BFStack", base, 0, 20, 0.5, 7.5, 5, STEEL, SM)
			p(m, "BFGrill", base * F(0, 7.5, -3.7), 5.4, 5.5, 0.3, HEAT, NE)
			p(m, "BFGrillCore", base * F(0, 6.5, -3.88), 3.4, 2.6, 0.14, MOLTEN, NE)
			for k = -2, 2 do
				p(m, "BFBar", base * F(k * 1.1, 7.5, -4.05), 0.32, 5.8, 0.25, IRON, SM)
			end
		end,
		function(m, base) meltPan(m, base, 9, 7) end,
		function(m, base)
			-- Forge press: frame and vertical hammer block.
			p(m, "PressBase", base * F(0, 1, 0), 9, 2.2, 9, DARK, SM)
			for _, sx in ipairs({-3.2, 3.2}) do p(m, "PressPost", base * F(sx, 9, 0), 1.8, 16, 3, IRON, SM) end
			p(m, "PressTop", base * F(0, 17.5, 0), 8.5, 2.5, 4, IRON, SM)
			p(m, "PressRam", base * F(0, 11, 0), 4, 7, 3.2, COPPER, SM)
			p(m, "PressDie", base * F(0, 6.2, 0), 5, 1.2, 4, GOLD, MET)
			p(m, "PressGlow", base * F(0, 5.2, -2.3), 4, 0.5, 0.3, HEAT, NE)
		end,
		function(m, base) lib.pipeRig(m, base, COPPER, IRON, PATINA, HEAT) end,
	}
	for i = 1, 26 do
		local fn = terrFns[(i - 1) % #terrFns + 1]
		ctx.placeReal(mTerr, "Z5TerrFill" .. (i % 4), {
			x = s * 57.5, y = 29.5, z = -445 - i * 4.8,
			lx = -s, lz = 0, yaws = {0, pi / 2, -pi / 2, 0.22, -0.22},
			minX = inMinX, maxX = inMaxX, minZ = -566, maxZ = -442, searchR = 18, pad = 0.4,
		}, fn)
	end
	task.wait()
end

-- 3. Spinning gears on walls and terraces in clear spots (movers).
for _, s in ipairs({-1, 1}) do
	for j = 1, 10 do
		local radius = 4 + (j % 3) * 1.1
		local gy = (j <= 5) and (12 + (j % 3) * 4) or 42 -- some on inner wall high, some above inner terrace
		local gz = -450 - (j - 1) * 12
		local rot = CFrame.lookAt(V(0, 0, 0), V(-s, 0, 0)).Rotation
		-- Reserve square footprint around gear: radius + 0.8 in Z/Y and +-2 in X.
		local xPref = gy < 30 and s * 44.5 or s * 57
		for _, dz in ipairs({0, 5, -5, 10, -10, 15, -15}) do
			local cx, cz = xPref, gz + dz
			local xHalf = gy < 30 and 3.2 or radius + 0.5
			local b = {cx - xHalf, cx + xHalf, gy - radius - 0.5, gy + radius + 0.5, cz - radius - 0.5, cz + radius + 0.5}
			-- Keep wall gears off inner terrace ground (if gy=12 and bottom < 29.5 it's on wall air, fine if clear).
			if ctx.clearBounds(b[1], b[2], b[3], b[4], b[5], b[6], 0.3) then
				local gearCf = CFrame.new(cx, gy, cz) * rot
				if gy >= 30 then
					-- Pedestal down to inner terrace ground at gy - radius.. bottom: build simple mount column.
					local mountH = gy - (gy >= 30 and 29.5 or 0)
					-- Only place if mount column itself is clear: skip mount and float gear on wall axle.
				end
				ctx.spinModel(movers, "ForgeGear", gearCf, (j % 2 == 0 and 0.75 or -0.75), function(gm, gcf)
					-- Gear hub + rim + teeth in XY local plane.
					cylZ(gm, "GDisc", gcf, 0, 0, 0, 2.2, radius * 1.75, IRON, SM)
					cylZ(gm, "GRing", gcf, 0, 0, 0, 2.6, radius * 1.3, COPPER, SM)
					cylZ(gm, "GHub", gcf, 0, 0, 0, 3.6, radius * 0.5, GOLD, SM)
					for t = 1, 12 do
						local a = t * pi / 6
						p(gm, "GTooth", gcf * A(0, 0, a) * F(radius * 0.95, 0, 0), radius * 0.2, radius * 0.28, 2.3, j % 2 == 0 and GOLD or BRONZE, SM)
					end
				end)
				ctx.addBlocker(b[1], b[2], b[3], b[4], b[5], b[6])
				break
			end
		end
	end
end

-- 4. Overhead crane cable spans and extra hanging ladles above coil height (visible in chase top).
for _, span in ipairs({{-492, 52}, {-512, 55}, {-560, 52}}) do
	local z, y = span[1], span[2]
	-- High steel cable across canyon (Y >= 51, above max flight camera).
	p(mLane, "SpanCable", F(0, y, z), 110, 0.4, 0.4, DARK, MET)
	for _, hx in ipairs({-28, 0, 28}) do
		-- Center (x=0) cable stays high (bottom >= 47) so reveal/flight cam unaffected; side ladles hang lower at x=+-28.
		local bottomY = (hx == 0) and 48 or 33
		local chainLen = y - bottomY - 2
		p(mLane, "HangChain", F(hx, bottomY + 2 + chainLen * 0.5, z), 0.32, chainLen, 0.32, DARK, MET)
		p(mLane, "LadleHook", F(hx, bottomY + 1.6, z), 1.6, 1.2, 1.4, GOLD, MET)
		cylY(mLane, "SkyLadle", F(hx, bottomY, z), 0, 0, 0, 3.6, 5.4, IRON, SM)
		cylY(mLane, "SkyLadleRim", F(hx, bottomY + 1.6, z), 0, 0, 0, 0.5, 5.8, COPPER, SM)
		cylY(mLane, "SkyMelt", F(hx, bottomY + 1.75, z), 0, 0, 0, 0.25, 4.2, HEAT, NE)
	end
end

-- 5. Outer terrace boost: sawtooth foundries and furnace clusters with axis-aligned yaws.
for _, s in ipairs({-1, 1}) do
	local aMinX, aMaxX = (s > 0 and 80.7 or -119.3), (s > 0 and 119.3 or -80.7)
	-- Simple big foundry hall builder (compact ~22x20).
	local function hallBuilder(w, h, d)
		return function(m, base)
			p(m, "HallBase", base * F(0, 1.2, 0), w + 2, 2.6, d + 2, DARK, SM)
			p(m, "HallBody", base * F(0, 2.4 + h * 0.5, 0), w, h, d, "4A2F2A", SM)
			p(m, "HallTrim", base * F(0, 2.4 + h * 0.75, 0), w + 0.5, 1.2, d + 0.5, BRONZE, SM)
			for i = 0, 3 do
				local x = -w * 0.5 + (i + 0.5) * (w / 4)
				-- Sawtooth steps.
				for s2 = 1, 3 do
					p(m, "RoofStep", base * F(x - w / 16 + (s2 - 0.5) * (w / 12), 2.4 + h + s2 * 1.1, 0), w / 12, s2 * 2.2, d, IRON, SM)
				end
				p(m, "Skylight", base * F(x + w / 8 - 0.1, 2.4 + h + 3, 0), 0.35, 4.2, d - 2, HEAT, NE)
			end
			for _, dx in ipairs({-w * 0.25, w * 0.25}) do
				p(m, "DoorGlow", base * F(dx, 6.5, -d * 0.5 - 0.15), 5.5, 7, 0.3, "FF7A1E", NE)
				p(m, "DoorBar", base * F(dx, 6.5, -d * 0.5 - 0.4), 0.5, 7, 0.2, IRON, SM)
			end
		end
	end
	for i = 1, 14 do
		ctx.placeOuterReal(mOuter, "Z5HallFill", {
			x = s * (i % 2 == 0 and 92 or 108), z = -444 - i * 9, lx = -s, lz = 0, yaws = {0, pi / 2, -pi / 2},
			minX = aMinX, maxX = aMaxX, minZ = -566, maxZ = -442, searchR = 16, pad = 0.7,
		}, hallBuilder(21, 18 + (i % 3) * 3, 18))
	end
	-- More molten pools and ingot yards across outer A & B (placeOuterReal handles ground levels).
	for i = 1, 40 do
		local fn = i % 3 == 1 and function(m, base) meltPan(m, base, 9, 7) end or (i % 3 == 2 and function(m, base) lib.ingotStack(m, base, rng, COPPER, GOLD) end or function(m, base) anvilSmall(m, base, 1.1) end)
		ctx.placeOuterReal(mOuter, "Z5OuterSmall" .. (i % 3), {
			x = s * (88 + (i * 13) % 66), z = -443 - i * 3.1, lx = -s, lz = 0, yaws = {0, pi / 2},
			pad = 0.35,
		}, fn)
	end
end

local fixedN = ctx.fixCoplanar()
game:GetService("Selection"):Set({})
local partsN, modelsN = 0, 0
for _, d in root:GetDescendants() do
	if d:IsA("BasePart") then partsN += 1 elseif d:IsA("Model") then modelsN += 1 end
end
local missedTotal = 0 for _, v in ctx.missed do missedTotal += v end
end

do
local ctx = _G.__LZU
assert(ctx and ctx.placeReal, "Run setup helpers first")
local F, A, V, C, pi = ctx.F, ctx.A, ctx.V, ctx.C, ctx.pi
local SM, NE, GL, MET = ctx.SM, ctx.NE, ctx.GL, ctx.MET
local p, cylY, cylZ, cylX, bar = ctx.p, ctx.cylY, ctx.cylZ, ctx.cylX, ctx.bar
local lib = ctx.lib

ctx.tag = "z6"
ctx.counts.z6 = 0
ctx.missed = {}
local root = ctx.ensureZoneContainer("LZU_GlassCache")
ctx.rebuildIndex()
local movers = ctx.moverFolder("Movers_Z6")
local function sub(name)
	local m = Instance.new("Model") m.Name = name m.Parent = root return m
end
local mWall, mLane, mTerr, mOuter, mSky, mFX = sub("Walls"), sub("Lane"), sub("Terraces"), sub("Outer"), sub("Sky"), sub("FX")

local rng = Random.new(60606)
local MID, IND, AZU, ICE, VIO = "172554", "2B2E6E", "148AF7", "DBFFFF", "785CFF"
local CYAN, VIO2, GOLD, PCB = "49EAFF", "9D8CFF", "FFCC4D", "1E2D68"
local WALL_A, WALL_B = "1E2554", "2B3A7A"

-- =========================================================================
-- Custom Glass Cache builders (local origin = ground, front = -Z).
-- =========================================================================

local function ramModule(m, base, len, pcbCol, traceCol)
	len = len or 22
	local T, H, y0 = 1.7, 7.6, 1.2
	local wingW = (len - 1.6) * 0.5
	p(m, "SlotBase", base * F(0, 0.65, 0), len + 3, 1.6, 4.4, "12193C", SM)
	p(m, "SlotGlow", base * F(0, 0.85, -2.26), len - 2, 0.3, 0.14, traceCol, NE)
	for _, s in ipairs({-1, 1}) do
		p(m, "Latch", base * F(s * (len * 0.5 + 0.9), 2.0, 0), 1.5, 2.4, 3.4, GOLD, MET)
		local cx = s * (0.8 + wingW * 0.5)
		p(m, "PCBWing", base * F(cx, y0 + 0.85, 0), wingW, 1.7, T, pcbCol, SM)
		for side = -1, 1 do
			for k = -3, 3 do
				local gx = cx + k * 1.35
				if math.abs(gx - cx) < wingW * 0.45 and math.abs(gx) > 1.2 then
					p(m, "GoldPin", base * F(gx, y0 + 1.1, side * (T * 0.5 + 0.08)), 0.76, 2.0, 0.14, GOLD, MET)
				end
			end
		end
	end
	local bridgeH = H - 1.7
	p(m, "PCBBridge", base * F(0, y0 + 1.7 + bridgeH * 0.5, 0), len, bridgeH, T, pcbCol, SM)
	for side = -1, 1 do
		for i = 1, 5 do
			local cx = (i - 3) * (len / 6)
			if math.abs(cx) > 1.8 then
				local cb = base * F(cx, y0 + 1.7 + bridgeH * 0.45, side * (T * 0.5 + 0.28))
				p(m, "RamChip", cb, 3.1, 3.2, 0.56, "101736", SM)
				p(m, "ChipLED", cb * F(1.0, -1.0, side * 0.34), 0.38, 0.3, 0.12, traceCol, NE)
			end
		end
		local tz = side * (T * 0.5 + 0.05)
		p(m, "RamTrace", base * F(0, y0 + H - 0.8, tz), len - 2.5, 0.22, 0.1, traceCol, NE)
	end
	p(m, "Spreader", base * F(0, y0 + H + 0.5, 0), len * 0.94, 1.1, 2.4, traceCol, GL, nil, 0.28)
	p(m, "SpreaderEdge", base * F(0, y0 + H + 0.5, -1.24), len * 0.92, 0.3, 0.14, traceCol, NE)
end

local function glassVault(m, base, h, glowCol, glassTone)
	h = h or 20
	local w, d = 9.5, 7
	p(m, "VaultBase", base * F(0, 0.8, 0), w + 1.4, 1.8, d + 1.4, "141C42", SM)
	p(m, "VaultCap", base * F(0, h + 0.6, 0), w + 1.4, 1.4, d + 1.4, MID, SM)
	p(m, "VaultRim", base * F(0, h + 1.4, 0), w + 1.5, 0.3, d + 1.5, glowCol, NE)
	for _, sx in ipairs({-1, 1}) do
		for _, sz in ipairs({-1, 1}) do
			p(m, "VaultPost", base * F(sx * w * 0.5, h * 0.5 + 1, sz * d * 0.5), 1, h, 1, "22307A", SM)
		end
	end
	p(m, "GlassFront", base * F(0, h * 0.5 + 1, -d * 0.5 + 0.25), w - 1, h - 0.6, 0.3, glassTone or CYAN, GL, nil, 0.2)
	for _, sx in ipairs({-1, 1}) do
		p(m, "GlassSide", base * F(sx * (w * 0.5 - 0.25), h * 0.5 + 1, 0), 0.3, h - 0.6, d - 1, glassTone or CYAN, GL, nil, 0.22)
	end
	p(m, "VaultBack", base * F(0, h * 0.5 + 1, d * 0.5 - 0.2), w - 1, h - 0.6, 0.6, "172050", SM)
	local rows = math.floor((h - 2) / 2.4)
	for i = 1, rows do
		local y = 2.5 + (i - 1) * 2.4
		p(m, "Blade", base * F(0, y, 0.2), w - 2.2, 1.4, d - 2.4, i % 2 == 0 and "2C3E8C" or "1B2860", SM)
		p(m, "BladeLED", base * F(-w * 0.14, y, -(d - 2.4) * 0.5 + 0.14), w * 0.36, 0.28, 0.16, i % 3 == 0 and VIO2 or glowCol, NE)
		p(m, "BladeDot", base * F(w * 0.3, y, -(d - 2.4) * 0.5 + 0.14), 0.42, 0.42, 0.18, i % 4 == 0 and GOLD or ICE, NE)
	end
end

local function cpuMonument(m, base, size, traceCol, withSpire)
	size = size or 18
	p(m, "Socket", base * F(0, 0.7, 0), size + 3, 1.6, size + 3, "121A40", SM)
	p(m, "ChipBody", base * F(0, 2.2, 0), size, 2.4, size, PCB, SM)
	local pins = math.floor(size / 2.4)
	for i = 1, pins do
		local off = -size * 0.5 + (i - 0.5) * (size / pins) + 0.6
		for _, s in ipairs({-1, 1}) do
			p(m, "Pin", base * F(off, 1.4, s * (size * 0.5 + 0.65)), 0.6, 0.6, 1.3, GOLD, MET)
			p(m, "Pin", base * F(s * (size * 0.5 + 0.65), 1.4, off), 1.3, 0.6, 0.6, GOLD, MET)
		end
	end
	local topY = 3.4
	for _, s in ipairs({-1, 1}) do
		p(m, "Rim", base * F(0, topY + 0.2, s * (size * 0.5 - 0.6)), size, 0.4, 1.2, "B8C8E8", MET)
		p(m, "Rim", base * F(s * (size * 0.5 - 0.6), topY + 0.2, 0), 1.2, 0.4, size - 2.4, "B8C8E8", MET)
	end
	local d = size * 0.36
	p(m, "Bezel", base * F(0, topY + 0.45, 0), d + 1.6, 0.9, d + 1.6, IND, SM)
	p(m, "DieGlow", base * F(0, topY + 1.05, 0), d, 0.4, d, traceCol, NE)
	if withSpire then
		-- Crystals sprouting out of the CPU cache die.
		lib.crystalSpire(m, base * F(0, topY + 1.2, 0), size * 1.35, size * 0.26, "7BEBFF", ICE, traceCol, true)
		lib.crystalSpire(m, base * F(-d * 0.42, topY + 1.2, 1.2) * A(0.08, 0, -0.18), size * 0.85, size * 0.18, VIO, ICE, VIO2, false)
		lib.crystalSpire(m, base * F(d * 0.42, topY + 1.2, -1) * A(-0.06, 0, 0.18), size * 0.95, size * 0.2, "49EAFF", ICE, ICE, true)
	end
end

local function glassDome(m, base, r)
	r = r or 10
	p(m, "DomePlinth", base * F(0, 1.2, 0), r * 2.2, 2.6, r * 2.2, MID, SM)
	p(m, "DomeRim", base * F(0, 2.5, 0), r * 2.3, 0.5, r * 2.3, GOLD, SM)
	cylY(m, "DomeRingBase", base, 0, 3.2, 0, 1.4, r * 2, IND, SM)
	-- Glowing crystal core inside dome (visible through Glass).
	lib.crystalSpire(m, base * F(0, 3.6, 0), r * 1.8, r * 0.45, CYAN, ICE, CYAN, false)
	-- Stepped glass dome shell (discs around core, glass).
	local steps = 7
	for i = 1, steps do
		local t = i / steps
		local d = r * 1.9 * math.cos(t * pi * 0.42)
		local y = 3.8 + i * (r * 0.24)
		cylY(m, "DomeGlass", base, 0, y, 0, r * 0.25, d, "9BF4FF", GL, 0.28)
	end
	p(m, "DomeApex", base * F(0, 3.8 + (steps + 1) * (r * 0.24), 0), 2, 0.6, 2, CYAN, NE)
end

local function obelisk(m, base, h, glowCol)
	p(m, "ObBase", base * F(0, 1.2, 0), 5.5, 2.6, 5.5, MID, SM)
	p(m, "ObShaft", base * F(0, h * 0.45 + 2, 0), 3.4, h * 0.88, 3.4, IND, SM)
	for _, s in ipairs({-1, 1}) do
		p(m, "ObEdge", base * F(s * 1.72, h * 0.45 + 2, 0), 0.2, h * 0.78, 0.5, glowCol, NE)
	end
	p(m, "ObStripe", base * F(0, h * 0.45 + 2, -1.74), 0.7, h * 0.7, 0.14, ICE, NE)
	p(m, "ObCrown", base * F(0, h * 0.9 + 2.6, 0), 4, 1.2, 4, glowCol, SM)
	p(m, "ObFloatGem", base * F(0, h + 4.4, 0), 2.4, 2.4, 2.4, VIO2, NE)
end

-- Wall stations on inner cliff X = +-48 below Y=20 (fiber optic pipes, bit waterfalls, cache port panels).
local function cacheWallStation(mWall, side, z, kind)
	local xInner, xOuter = side * 45.5, side * 48.15
	local x1, x2 = math.min(xInner, xOuter), math.max(xInner, xOuter)
	local function build(m, zz)
		local function wb(y, zOff, wy, wz, depth, col, mat)
			local xi, xo = side * (48 - depth), side * 48.15
			return p(m, "CacheWallPart", F((xi + xo) * 0.5, y, zz + zOff), math.abs(xo - xi), wy, wz, col, mat)
		end
		if kind == 1 then
			-- Fiber optic glass conduits with neon cores and brackets.
			wb(0, 0, 32, 11.4, 0.6, "151D48", SM)
			for _, zOff in ipairs({-3.2, 0, 3.2}) do
				wb(0, zOff, 28, 2.2, 2.1, CYAN, GL)
				wb(0, zOff, 26, 0.7, 2.5, zOff == 0 and VIO2 or ICE, NE)
			end
			for _, yy in ipairs({-12, 0, 12}) do
				wb(yy, 0, 1.2, 10.8, 2.9, IND, SM)
			end
		elseif kind == 2 then
			-- Cascading data bits: columns of glowing squares in varied heights.
			wb(0, 0, 32, 11.4, 0.5, "111840", SM)
			for col = 0, 5 do
				local zOff = (col - 2.5) * 1.8
				local nBits = 4 + ((col * 3) % 6)
				for b = 1, nBits do
					local yy = -12 + b * 2.5
					local tone = (b + col) % 5 == 0 and GOLD or ((b + col) % 2 == 0 and CYAN or VIO2)
					wb(yy, zOff, 1.5, 1.2, 0.95, tone, NE)
				end
			end
		else
			-- Cache port panel with gold pin rows and glass frame.
			wb(0, 0, 24, 12, 0.7, MID, SM)
			wb(0, 0, 18, 9.5, 1.0, "22337E", SM)
			for r = -3, 3 do
				wb(r * 2.2, 0, 0.7, 8.2, 1.25, r % 2 == 0 and GOLD or CYAN, r % 2 == 0 and MET or NE)
			end
			wb(11, 0, 1.4, 12.6, 1.6, CYAN, NE)
			wb(-11, 0, 1.4, 12.6, 1.6, VIO2, NE)
		end
	end
	for _, dz in ipairs({0, 2.5, -2.5, 4.5, -4.5}) do
		local zz = z + dz
		local b = {x1, x2, -17, 18.5, zz - 6.2, zz + 6.2}
		local ok = ctx.placeBounds(mWall, "CacheWallUnit", b, 0.2, function(m) build(m, zz) end)
		if ok then return ok end
	end
	return nil
end

-- High crystal prism portal from inner terraces (checked per leg + overhead span).
local function prismPortal(mTerr, z, peakY)
	local colX = 55
	local colBoxL = {-colX - 4.5, -colX + 4.5, 29.5, 52, z - 4.5, z + 4.5}
	local colBoxR = {colX - 4.5, colX + 4.5, 29.5, 52, z - 4.5, z + 4.5}
	local spanBox = {-colX, colX, 51, peakY + 4, z - 4.5, z + 4.5}
	if ctx.clearBounds(colBoxL[1], colBoxL[2], colBoxL[3], colBoxL[4], colBoxL[5], colBoxL[6], 0.4)
		and ctx.clearBounds(colBoxR[1], colBoxR[2], colBoxR[3], colBoxR[4], colBoxR[5], colBoxR[6], 0.4)
		and ctx.clearBounds(spanBox[1], spanBox[2], spanBox[3], spanBox[4], spanBox[5], spanBox[6], 0.5) then
		local m = Instance.new("Model") m.Name = "PrismPortal" m.Parent = mTerr
		for _, s in ipairs({-1, 1}) do
			-- Column foot on inner terrace (Y=29.5) and glass pillar up to y=52.
			p(m, "PortalFoot", F(s * colX, 30.8, z), 10, 3, 10, MID, SM)
			p(m, "PortalPillar", F(s * colX, 41, z), 6, 20, 6, VIO, GL, nil, 0.25)
			p(m, "PortalCore", F(s * colX, 41, z), 2, 19, 2, CYAN, NE)
			-- Angled crystal strut from (s*colX, 51) to (0, peakY) using world points bar.
			local a = V(s * colX, 51, z)
			local b = V(0, peakY, z)
			bar(m, "ArchStrut", a, b, 6.5, VIO, GL)
			-- Solid inner core beam along same strut (smaller cross-section, offset z slightly so no coplanar).
			bar(m, "ArchCore", V(s * colX, 51, z - 3.4), V(0, peakY, z - 3.4), 2.2, CYAN, NE)
			bar(m, "ArchTrim", V(s * colX, 50, z + 3.5), V(0, peakY, z + 3.5), 1.2, ICE, SM)
			-- Gold/violet accent blocks along strut.
			for t = 0.2, 0.8, 0.2 do
				local pt = a:Lerp(b, t)
				local gem = F(pt.X, pt.Y, z) * A(0, 0, pi / 4)
				p(m, "ArchGem", gem, 4, 4, 7.2, IND, SM)
			end
		end
		-- Keystone diamond at peak.
		local key = F(0, peakY + 1.5, z) * A(0, 0, pi / 4)
		p(m, "Keystone", key, 7, 7, 4, MID, SM)
		p(m, "KeystoneGlow", F(0, peakY + 1.5, z - 2.15) * A(0, 0, pi / 4), 4.2, 4.2, 0.3, ICE, NE)
		-- Hanging prism lantern cluster in center, bottom >= Y 49 (above flight camera path).
		p(m, "LanternLink", F(0, (peakY + 55) * 0.5, z), 0.6, peakY - 55, 0.6, IND, SM)
		p(m, "LanternPrism", F(0, 53, z), 3.6, 4.4, 3.6, CYAN, GL, nil, 0.25)
		p(m, "LanternCore", F(0, 53, z), 1.5, 5.2, 1.5, VIO2, NE)
		for _, box in ipairs({colBoxL, colBoxR, spanBox}) do ctx.addBlocker(box[1], box[2], box[3], box[4], box[5], box[6]) end
		ctx.built += 1
		return true
	end
	ctx.missed.PrismPortal = (ctx.missed.PrismPortal or 0) + 1
	return false
end

-- =========================================================================
-- 1. Walls + high crystal portals first.
-- =========================================================================
for _, side in ipairs({-1, 1}) do
	for i = 1, 8 do
		local z1 = -568 - (i - 1) * 18
		local zc = math.max(-704, z1 - 9) + (side < 0 and 1.5 or 0)
		cacheWallStation(mWall, side, zc, (i % 3) + 1)
	end
end
prismPortal(mTerr, -592, 68)
prismPortal(mTerr, -632, 71)
prismPortal(mTerr, -672, 68)
prismPortal(mTerr, -704, 70)
task.wait()

-- =========================================================================
-- 2. Lane floor: RAM sticks across inter-fan gaps + small cache crystals/chips.
-- =========================================================================
for _, s in ipairs({-1, 1}) do
	-- Inter-fan gaps centered at -592, -616, -640, -664, -688 (between 16-deep sockets every 24 studs).
	local gapZ = {-592, -616, -640, -664, -688, -576, -706}
	for i, z in ipairs(gapZ) do
		local len = 20 + (i % 3) * 2
		ctx.placeReal(mLane, "FloorRAM", {
			x = s * 31, y = -22, z = z, lx = 0, lz = 1,
			minX = s > 0 and 17.4 or -45.5, maxX = s > 0 and 45.5 or -17.4, minZ = -710, maxZ = -570, pad = 0.25,
			align = true, yaws = {0, pi},
		}, function(m, base) ramModule(m, base, len, i % 2 == 0 and PCB or "2D2A78", i % 3 == 0 and VIO2 or CYAN) end)
	end
	-- Compact cache props into floor pockets along outer strip near cliff (X 38..47) and inner gaps.
	local floorFns = {
		function(m, base) cpuMonument(m, base, 9.5, CYAN, false) end,
		function(m, base) lib.crystalCluster(m, base, rng, {b1 = "7BEBFF", b2 = "49EAFF", tip = ICE, edge = ICE, baseCol = MID, glass = true}, 0.5) end,
		function(m, base) lib.holoSign(m, base, MID, "1B2860", CYAN, "bars") end,
		function(m, base) lib.lampPost(m, base, IND, ICE, GOLD, 9) end,
		function(m, base) obelisk(m, base, 12, CYAN) end,
	}
	for i = 1, 34 do
		local fn = floorFns[(i - 1) % #floorFns + 1]
		ctx.placeReal(mLane, "Z6FloorSmall" .. (i % 5), {
			x = s * (i % 2 == 0 and 24 or 43), y = -22, z = -571 - i * 4.1,
			lx = -s, lz = 0, minX = s > 0 and 16.8 or -46.5, maxX = s > 0 and 46.5 or -16.8, minZ = -710, maxZ = -570, searchR = 10, pad = 0.25,
		}, fn)
	end
end
task.wait()

-- =========================================================================
-- 3. Inner & upper terraces: RAM banks, glass server vaults, CPU spires, crystals.
-- =========================================================================
for _, s in ipairs({-1, 1}) do
	local inMinX, inMaxX = (s > 0 and 48.5 or -66.6), (s > 0 and 66.6 or -48.5)
	-- Pass 1: large alternating landmarks (RAM sticks, glass vaults, CPU crystal monuments).
	local landFns = {
		function(m, base) ramModule(m, base, 21, PCB, CYAN) end,
		function(m, base) glassVault(m, base, 24, CYAN, "7EF2FF") end,
		function(m, base) cpuMonument(m, base, 16, VIO2, true) end,
		function(m, base) ramModule(m, base, 21, "3A2A8C", VIO2) end,
		function(m, base) glassVault(m, base, 27, VIO2, "B9A8FF") end,
		function(m, base) cpuMonument(m, base, 16, CYAN, true) end,
	}
	for i = 1, 12 do
		local fn = landFns[(i - 1) % #landFns + 1]
		ctx.placeReal(mTerr, "Z6TerrLand" .. (i % 6), {
			x = s * 57.5, y = 29.5, z = -574 - (i - 1) * 12,
			lx = -s, lz = 0, minX = inMinX, maxX = inMaxX, minZ = -710, maxZ = -570, searchR = 14, pad = 0.45,
		}, fn)
	end
	-- Pass 2: crystal clusters (varied palettes) and obelisks filling between landmarks.
	local pals = {
		{b1 = "8EEBFF", b2 = "49EAFF", tip = ICE, edge = CYAN, baseCol = MID, glass = true},
		{b1 = "785CFF", b2 = "9D8CFF", tip = "EDE8FF", edge = VIO2, baseCol = IND, glass = true},
		{b1 = "2F7DE1", b2 = "49C2FF", tip = "BDF6FF", edge = "5CF6FF", baseCol = "141C42", glass = false},
	}
	for i = 1, 24 do
		local pal = pals[(i - 1) % #pals + 1]
		ctx.placeReal(mTerr, "Z6TerrCrystal" .. (i % 3), {
			x = s * (i % 2 == 0 and 53.5 or 61.5), y = 29.5, z = -572 - i * 5.8,
			lx = -s, lz = 0, minX = inMinX, maxX = inMaxX, minZ = -710, maxZ = -570, searchR = 12, pad = 0.3,
		}, function(m, base)
			if i % 3 == 1 then lib.crystalCluster(m, base, rng, pal, 0.75)
			elseif i % 3 == 2 then obelisk(m, base, 20 + (i % 4) * 3, i % 2 == 0 and CYAN or VIO2)
			else glassVault(m, base, 16, CYAN, CYAN) end
		end)
	end
	-- Pass 3: small crystals / lamps / gold-pin chips on inner terrace gaps.
	for i = 1, 24 do
		ctx.placeReal(mTerr, "Z6TerrSmall" .. (i % 3), {
			x = s * (i % 2 == 0 and 50.5 or 64), y = 29.5, z = -573 - i * 5.7,
			lx = -s, lz = 0, minX = inMinX, maxX = inMaxX, minZ = -710, maxZ = -570, searchR = 10, pad = 0.2,
		}, function(m, base)
			if i % 3 == 1 then lib.crystalSpire(m, base, 12 + (i % 4) * 2, 2.6, CYAN, ICE, ICE, true)
			elseif i % 3 == 2 then lib.lampPost(m, base, IND, VIO2, GOLD, 9)
			else cpuMonument(m, base, 8, CYAN, false) end
		end)
	end

	-- Upper terrace (Y=37.5): obelisks, violet crystal spires, RAM bars, lamps.
	local upMinX, upMaxX = (s > 0 and 68.3 or -79.7), (s > 0 and 79.7 or -68.3)
	local upFns = {
		function(m, base) obelisk(m, base, 20 + rng:NextInteger(0, 10), CYAN) end,
		function(m, base) lib.crystalSpire(m, base, 22 + rng:NextInteger(0, 12), 3.4, VIO, ICE, VIO2, true) end,
		function(m, base) ramModule(m, base, 14, PCB, VIO2) end,
		function(m, base) lib.crystalSpire(m, base, 18 + rng:NextInteger(0, 10), 3.2, CYAN, ICE, CYAN, false) end,
	}
	for i = 1, 28 do
		local fn = upFns[(i - 1) % #upFns + 1]
		ctx.placeReal(mTerr, "Z6UpProp" .. (i % 4), {
			x = s * 74, y = 37.5, z = -571 - i * 5,
			lx = -s, lz = 0, minX = upMinX, maxX = upMaxX, minZ = -710, maxZ = -570, searchR = 12, pad = 0.25,
		}, fn)
	end
	task.wait()
end

-- Floating glass crystals (Float movers) hovering above lane edges in gaps (visible in chase view!).
local floatSpots = {
	{-22, 32, -596}, {24, 36, -620}, {-26, 40, -646}, {23, 34, -668}, {-22, 38, -692}, {27, 46, -584}, {-30, 48, -634}, {30, 52, -684},
}
for j, sp in ipairs(floatSpots) do
	local x, y, z = sp[1], sp[2], sp[3]
	if ctx.clearBounds(x - 5, x + 5, y - 6, y + 8, z - 5, z + 5, 0.5) then
		ctx.floatModel(movers, "HoverPrism" .. j, V(x, y, z), j * 1.7, function(m, home)
			-- Faceted double-pyramid-like floating gem from rotated diamond blocks.
			local body = p(m, "PrismBody", home * A(0, 0, pi / 4), 4.2, 7.5, 4.2, j % 2 == 0 and CYAN or VIO, GL, nil, 0.22)
			p(m, "PrismCore", home * A(0, 0, pi / 4), 1.8, 9.2, 1.8, j % 2 == 0 and VIO2 or CYAN, NE)
			p(m, "PrismTipTop", home * F(0, 5.2, 0) * A(0, pi / 4, 0) * A(0, 0, 0), 2.6, 2.6, 2.6, ICE, NE)
			p(m, "PrismTipBot", home * F(0, -5.2, 0) * A(0, pi / 4, 0), 2.4, 2.4, 2.4, ICE, NE)
		end)
		ctx.addBlocker(x - 5, x + 5, y - 6, y + 8, z - 5, z + 5)
	end
end

-- =========================================================================
-- 4. Outer terraces: crystal forests, CPU monuments, vaults, RAM monoliths, domes.
-- =========================================================================
local palForest = {
	{b1 = "8EEBFF", b2 = "49EAFF", tip = ICE, edge = CYAN, baseCol = MID, baseCol2 = "28377A", glass = true},
	{b1 = "785CFF", b2 = "9D8CFF", tip = "EDE8FF", edge = VIO2, baseCol = IND, baseCol2 = "2E2A72", glass = true},
	{b1 = "2F7DE1", b2 = "49C2FF", tip = "BDF6FF", edge = "5CF6FF", baseCol = "141C42", baseCol2 = "22357A", glass = false},
	{b1 = "56F0D8", b2 = "3EC9FF", tip = ICE, edge = "9FFFE8", baseCol = "162852", baseCol2 = "1F3C6E", glass = true},
}
for _, s in ipairs({-1, 1}) do
	local aMinX, aMaxX = (s > 0 and 80.7 or -119.3), (s > 0 and 119.3 or -80.7)
	-- Pass 1: big landmarks (CPU monuments, glass domes, vault arrays, crystal groves).
	local bigFns = {
		function(m, base) cpuMonument(m, base, 20, CYAN, true) end,
		function(m, base) glassDome(m, base, 10) end,
		function(m, base)
			-- Pair of glass server vaults on shared base.
			glassVault(m, base * F(-6.5, 0, 0), 26, CYAN, CYAN)
			glassVault(m, base * F(6.5, 0, 0), 20, VIO2, VIO2)
		end,
		function(m, base)
			-- Grand crystal forest with mixed crystal palettes.
			lib.crystalCluster(m, base, rng, palForest[rng:NextInteger(1, #palForest)], 1.65)
			lib.crystalSpire(m, base * F(-9, 0, 4), 38 + rng:NextInteger(0, 12), 5, "7BEBFF", ICE, ICE, true)
		end,
		function(m, base) ramModule(m, base, 26, PCB, VIO2) end,
	}
	for i = 1, 22 do
		local fn = bigFns[(i - 1) % #bigFns + 1]
		ctx.placeOuterReal(mOuter, "Z6OutLand" .. (i % 5), {
			x = s * (i % 2 == 0 and 92 or 108), z = -572 - (i - 1) * 6.5, lx = -s, lz = 0,
			minX = aMinX, maxX = aMaxX, minZ = -726, maxZ = -570, searchR = 14, pad = 0.7,
		}, fn)
	end

	-- Pass 2: medium crystals, RAM bars, obelisks, vaults on Terrace A.
	for i = 1, 40 do
		local pal = palForest[i % #palForest + 1]
		ctx.placeOuterReal(mOuter, "Z6OutMed" .. (i % 4), {
			x = s * (86 + (i * 7) % 32), z = -571 - i * 3.8, lx = -s, lz = 0,
			minX = aMinX, maxX = aMaxX, minZ = -726, maxZ = -570, searchR = 12, pad = 0.35,
		}, function(m, base)
			if i % 4 == 1 then lib.crystalCluster(m, base, rng, pal, 0.85)
			elseif i % 4 == 2 then cpuMonument(m, base, 11, CYAN, false)
			elseif i % 4 == 3 then glassVault(m, base, 16, VIO2, VIO2)
			else obelisk(m, base, 18, VIO2) end
		end)
	end

	-- Terrace B contiguous runs.
	for k = 36, 45 do
		local row = ctx.rowsByK[k]
		if row.sides[s].hasB then
			local prev = ctx.rowsByK[k - 1]
			if not (prev and prev.sides[s].hasB and prev.sides[s].runId == row.sides[s].runId) then
				local kEnd = k
				while kEnd + 1 <= 45 do
					local nx = ctx.rowsByK[kEnd + 1].sides[s]
					if nx.hasB and nx.runId == row.sides[s].runId then kEnd += 1 else break end
				end
				local si = row.sides[s]
				local zHi = -16 * k + 7.5
				local zLo = -16 * kEnd - 7.5
				local xLo, xHi = 120.6, si.bEnd - 0.6
				if s < 0 then xLo, xHi = -si.bEnd + 0.6, -120.6 end
				ctx.placeOuterReal(mOuter, "B_DomeOrCPU", {
					x = (xLo + xHi) * 0.5, z = (zHi + zLo) * 0.5, lx = -s, lz = 0,
					minX = xLo, maxX = xHi, minZ = zLo, maxZ = zHi, pad = 0.8,
				}, function(m, base) if rng:NextNumber() < 0.5 then glassDome(m, base, 8.5) else cpuMonument(m, base, 17, VIO2, true) end end)
				for j = 1, 10 do
					local pal = palForest[j % #palForest + 1]
					ctx.placeOuterReal(mOuter, "Z6B" .. (j % 3), {
						x = (xLo + xHi) * 0.5, z = zHi - (j - 1) * ((zHi - zLo) / 9), lx = -s, lz = 0,
						minX = xLo, maxX = xHi, minZ = zLo, maxZ = zHi, pad = 0.3,
					}, function(m, base)
						if j % 3 == 1 then lib.crystalCluster(m, base, rng, pal, 0.75)
						elseif j % 3 == 2 then lib.crystalSpire(m, base, 24, 3.6, CYAN, ICE, CYAN, true)
						else ramModule(m, base, 13, PCB, CYAN) end
					end)
				end
			end
		end
	end

	-- Islets in Z6 range.
	for _, isl in ipairs(ctx.islets) do
		if isl.z <= -562 and isl.z >= -730 then
			local ix, iz = isl.x, isl.z
			ctx.placeOuterReal(mOuter, "Z6Islet", {
				x = ix, z = iz, lx = -s, lz = 0,
				minX = ix - 10.5, maxX = ix + 10.5, minZ = iz - 10.5, maxZ = iz + 10.5, pad = 0.4,
			}, function(m, base)
				if rng:NextNumber() < 0.5 then glassDome(m, base, 8) else lib.crystalCluster(m, base, rng, palForest[1], 1.2) end
			end)
		end
	end
	task.wait()
end

-- Finish plaza flanks outside Terminus (Z -732..-768, X 80..136) as LZU ground + props.
for _, s in ipairs({-1, 1}) do
	local m = ctx.terrainRoot:FindFirstChild("Terrain_Z6")
	local xStart, xEnd = 80, 136
	local zTop, zBot = -732, -768
	local topY = 22
	-- Cap tiles 8x8 (56 wide = 7 tiles across, 36 deep -> use zBot=-768 depth 36: use 4.5 rows -> make depth 32 (-732..-764) + strip).
	for xi = 0, 6 do
		for zi = 0, 4 do
			local xt = s * (xStart + 4 + xi * 8)
			local zt = zTop - 4 - zi * 8
			if zt - 4 >= -768 then
				ctx.groundBox(m, "FinishCap", F(xt, topY - 1.1, zt), 8, 2.2, 8, (xi + zi) % 2 == 0 and "1E2A5E" or "28377A", SM)
			end
		end
	end
	local coreTop = topY - 2.2
	local rockH = (coreTop - 3.5) - (-43.1)
	ctx.groundBox(m, "FinishRock", F(s * 108, -43.1 + rockH * 0.5, -750), 55, rockH, 35.6, "141C42", SM)
	ctx.groundBox(m, "FinishBand", F(s * 108, coreTop - 1.75, -750), 56, 3.5, 36, "35459E", SM)
	ctx.islets[#ctx.islets + 1] = {x = s * 108, z = -750, w = 56, d = 36, y = topY, finishFlank = true}
end
task.wait()
ctx.rebuildIndex()

-- Props on finish flanks + crystalline backdrop framing Terminus (placed with clearBounds avoiding Terminus towers).
for _, s in ipairs({-1, 1}) do
	local fx = s * 108
	ctx.placeOuterReal(mOuter, "FinishDome", {
		x = fx, z = -750, lx = -s, lz = 0, minX = s > 0 and 82 or -134, maxX = s > 0 and 134 or -82, minZ = -766, maxZ = -734, pad = 1,
	}, function(m, base) glassDome(m, base, 11) end)
	for i = 1, 10 do
		ctx.placeOuterReal(mOuter, "FinishCrystal", {
			x = fx + s * ((i % 3 - 1) * 14), z = -750 + ((i % 2 == 0 and 1 or -1) * 10), lx = -s, lz = 0,
			minX = s > 0 and 81 or -135, maxX = s > 0 and 135 or -81, minZ = -766, maxZ = -734, pad = 0.4,
		}, function(m, base) lib.crystalSpire(m, base, 24 + (i % 4) * 6, 3.8, i % 2 == 0 and CYAN or VIO, ICE, CYAN, true) end)
	end
	-- Tall backdrop obelisks and crystal spires behind the PrismLens ring (between/around existing Terminus towers).
	local backFns = {
		function(m, base) obelisk(m, base, 38, CYAN) end,
		function(m, base) lib.crystalSpire(m, base, 42, 4.8, VIO, ICE, VIO2, true) end,
		function(m, base) glassVault(m, base, 30, CYAN, CYAN) end,
	}
	for i = 1, 10 do
		ctx.placeReal(mOuter, "TerminusBackdrop" .. (i % 3), {
			x = s * (30 + i * 5), y = -22, z = -758 - (i % 3) * 8, lx = 0, lz = 1,
			minX = s > 0 and 26 or -82, maxX = s > 0 and 82 or -26, minZ = -782, maxZ = -752, searchR = 8, pad = 0.4,
		}, backFns[i % 3 + 1])
	end
end

-- Floating crystal sky islands (whole model Float bobs gently in Play).
local skyIslands = {{-104, 66, -608}, {112, 72, -652}, {-128, 78, -696}, {92, 60, -710}, {138, 68, -584}}
for j, sp in ipairs(skyIslands) do
	local x, y, z = sp[1], sp[2], sp[3]
	if ctx.clearBounds(x - 16, x + 16, y - 10, y + 38, z - 16, z + 16, 1) then
		ctx.floatModel(movers, "SkyCrystalIsland" .. j, V(x, y, z), j * 2.3, function(m, home)
			-- Stepped inverted rock underside.
			p(m, "IslTopRock", home * F(0, 2, 0), 26, 5, 24, "28377A", SM)
			p(m, "IslCap", home * F(0, 5, 0), 27, 1.6, 25, "3C5BD6", SM)
			p(m, "IslMidRock", home * F(0, -3, 0), 20, 6, 18, "1B2556", SM)
			p(m, "IslTipRock", home * F(0, -8, 0), 12, 5, 11, MID, SM)
			p(m, "IslGlowRing", home * F(0, -0.8, 0), 26.4, 0.5, 24.4, CYAN, NE)
			-- Crystal garden on top.
			lib.crystalCluster(m, home * F(0, 5.6, 0), rng, palForest[j % #palForest + 1], 1.25)
		end)
		ctx.addBlocker(x - 16, x + 16, y - 10, y + 38, z - 16, z + 16)
	end
end

-- Balloons and floating crystal motes.
local iceBalloons = {
	{basket = "3A2A6E", basketRim = "1C1642", burner = "8EFFFF", stripes = {"49EAFF", "DBFFFF", "785CFF", "148AF7"}},
	{basket = "3A2A6E", basketRim = "1C1642", burner = "C8B8FF", stripes = {"785CFF", "9D8CFF", "F4F8FF", "49EAFF"}},
}
local z6BalloonSpots = {{-38, 50, -588}, {40, 56, -620}, {-36, 60, -660}, {42, 52, -692}, {-86, 78, -588}, {96, 82, -628}, {-146, 74, -668}, {146, 76, -704}}
for j, sp in ipairs(z6BalloonSpots) do
	local x, y, z = sp[1], sp[2], sp[3]
	if ctx.clearBounds(x - 7.5, x + 7.5, y, y + 28, z - 7.5, z + 7.5, 0.5) then
		ctx.floatModel(movers, "CacheBalloon" .. j, V(x, y, z), j * 1.9, function(bm, home)
			lib.balloon(bm, home, iceBalloons[(j - 1) % 2 + 1], 0.9 + (j % 3) * 0.1)
		end)
		ctx.addBlocker(x - 7.5, x + 7.5, y, y + 28, z - 7.5, z + 7.5)
	end
end

for j = 1, 9 do
	local host = ctx.moteEmitter(V((j % 2 == 0 and 1 or -1) * (14 + (j % 3) * 10), -8 + (j % 3) * 8, -576 - j * 15), "8EFFFF", "B9A8FF", 0.45, 5, 24)
	host.Parent = mFX
end

for j = 1, 12 do
	local s = j % 2 == 1 and -1 or 1
	local x = s * (58 + (j * 31) % 120)
	local z = -560 - (j * 13) % 160
	local y = 96 + (j * 7) % 22
	local sc = 0.8 + (j % 3) * 0.2
	ctx.placeReal(mSky, "Cloud", {
		x = x, y = y, z = z, air = true, lx = 0, lz = -1,
		minX = x - 16, maxX = x + 16, minZ = z - 16, maxZ = z + 16, pad = 1.5, silent = true,
	}, function(m, base) lib.cloudPuff(m, base, rng, sc) end)
end

local fixedN = ctx.fixCoplanar()
game:GetService("Selection"):Set({})
local modelsN, partsN = 0, 0
for _, d in root:GetDescendants() do
	if d:IsA("Model") then modelsN += 1 elseif d:IsA("BasePart") then partsN += 1 end
end
local missedTotal = 0 for _, v in ctx.missed do missedTotal += v end
end

do
local ctx = _G.__LZU
assert(ctx and ctx.placeBounds, "helpers missing")
local F, A, V, pi = ctx.F, ctx.A, ctx.V, ctx.pi
local SM, NE, GL, MET = ctx.SM, ctx.NE, ctx.GL, ctx.MET
local p, cylY, cylZ, cylX, bar = ctx.p, ctx.cylY, ctx.cylZ, ctx.cylX, ctx.bar
local world = ctx.world

ctx.rebuildIndex()
ctx.tag = "chase"
ctx.missed = {}
local rng = Random.new(778899)

-- =========================================================================
-- Z4: 3 extra mid-height laser arches between existing gates (visible in chase view).
-- Flight envelope in Z4: max cam.Y ~13.7 -> crossbar bottom >= 23 is safely above.
-- =========================================================================
local mLane4 = world.LZU_LaserBus.Lane
local function laserMidArch(z, topY, style)
	local legL = {-17.4, -14.2, -22, topY + 1, z - 3, z + 3}
	local legR = {14.2, 17.4, -22, topY + 1, z - 3, z + 3}
	local span = {-16, 16, 23.5, topY + 6, z - 3.2, z + 3.2}
	-- Try small Z offsets so legs avoid floor blockers.
	for _, dz in ipairs({0, 2.5, -2.5, 4.5, -4.5}) do
		local zz = z + dz
		local lL = {legL[1], legL[2], legL[3], legL[4], zz - 2.8, zz + 2.8}
		local lR = {legR[1], legR[2], legR[3], legR[4], zz - 2.8, zz + 2.8}
		local sp = {span[1], span[2], span[3], span[4], zz - 3, zz + 3}
		if ctx.clearBounds(lL[1], lL[2], lL[3], lL[4], lL[5], lL[6], 0.2)
			and ctx.clearBounds(lR[1], lR[2], lR[3], lR[4], lR[5], lR[6], 0.2)
			and ctx.clearBounds(sp[1], sp[2], sp[3], sp[4], sp[5], sp[6], 0.2) then
			local m = Instance.new("Model") m.Name = "LaserMidArch" m.Parent = mLane4
			for _, s in ipairs({-1, 1}) do
				local b = F(s * 15.8, -22, zz)
				p(m, "MAFoot", b * F(0, 1.4, 0), 4.2, 3, 5, "191329", SM)
				p(m, "MAPost", b * F(0, (topY - 22 + 22) * 0.5 + 11, 0), 2.6, topY - 20, 3, "252039", SM)
				-- Fix post height explicitly from -22 to topY-3:
				local postH = (topY - 3) - (-22)
				m:FindFirstChild("MAPost"):Destroy()
				p(m, "MAPillar", F(s * 15.8, -22 + postH * 0.5 + 2, zz), 2.6, postH - 2, 3, "252039", SM)
				p(m, "MAStripe", F(s * 15.8, -22 + postH * 0.5 + 2, zz - 1.55), 0.8, postH - 4, 0.2, "FF4735", NE)
				p(m, "MABumper", b * F(0, 4.6, 0), 4.4, 0.8, 5.2, "FFB525", SM)
				-- Diagonal brace from (s*15.8, topY-4) to (s*9, topY+3).
				bar(m, "MABrace", V(s * 15.8, topY - 4, zz), V(s * 8.5, topY + 3.5, zz), 2.4, "252039", SM)
				bar(m, "MABraceGlow", V(s * 15.8, topY - 4, zz - 1.3), V(s * 8.5, topY + 3.5, zz - 1.3), 0.8, "FF3B35", NE)
			end
			p(m, "MABeam", F(0, topY + 3.8, zz), 21, 2.4, 3.4, "252039", SM)
			p(m, "MABeamTop", F(0, topY + 5.3, zz), 21.4, 0.6, 3.6, "FFB525", SM)
			p(m, "MABeamGlow", F(0, topY + 3.8, zz - 1.8), 18, 0.7, 0.2, "FF4735", NE)
			local badge = F(0, topY + 6.6, zz) * A(0, 0, pi / 4)
			p(m, "MABadge", badge, 4.2, 4.2, 1.6, "FFB525", SM)
			p(m, "MABadgeCore", badge * F(0, 0, -0.9), 2.4, 2.4, 0.3, "FFF3B0", NE)
			-- Hanging laser diode pods under crossbar (bottom >= 24).
			for _, hx in ipairs({-5.5, 5.5}) do
				p(m, "MAPod", F(hx, topY + 1.8, zz), 1.8, 2, 2, "FFB525", SM)
				p(m, "MAPodGlow", F(hx, topY + 0.6, zz), 1.1, 0.6, 1.1, "FF4735", NE)
			end
			ctx.addBlocker(lL[1], lL[2], lL[3], lL[4], lL[5], lL[6])
			ctx.addBlocker(lR[1], lR[2], lR[3], lR[4], lR[5], lR[6])
			ctx.addBlocker(sp[1], sp[2], sp[3], sp[4], sp[5], sp[6])
			return true
		end
	end
	return false
end
for i, z in ipairs({-360, -406, -355}) do
	laserMidArch(z, 26 + (i % 3) * 2, i)
end

-- =========================================================================
-- Z5: Forge pipe gantries straddling lane between coils (crossbar >= Y 27) +
-- Tesla arcs & spark emitters on existing spool SparkGap terminals.
-- Flight envelope in Z5: max cam.Y ~16.4 -> crossbar bottom >= 25 is safe.
-- =========================================================================
local mLane5 = world.LZU_CopperForge.Lane
local function forgePipeGantry(z, deckY, variant)
	for _, dz in ipairs({0, 2, -2, 3.5, -3.5}) do
		local zz = z + dz
		local lL = {-22.2, -18.2, -22, deckY + 2, zz - 3, zz + 3}
		local lR = {18.2, 22.2, -22, deckY + 2, zz - 3, zz + 3}
		local sp = {-22, 22, 25.5, deckY + 8, zz - 3.4, zz + 3.4}
		if ctx.clearBounds(lL[1], lL[2], lL[3], lL[4], lL[5], lL[6], 0.25)
			and ctx.clearBounds(lR[1], lR[2], lR[3], lR[4], lR[5], lR[6], 0.25)
			and ctx.clearBounds(sp[1], sp[2], sp[3], sp[4], sp[5], sp[6], 0.25) then
			local m = Instance.new("Model") m.Name = "ForgePipeGantry" m.Parent = mLane5
			for _, s in ipairs({-1, 1}) do
				-- Leg column from floor -22 up to deckY+1, positioned at x=+-20.2 (leg box x +-20.2 within +-22).
				local legH = (deckY + 1) - (-22)
				p(m, "GantryLeg", F(s * 20.2, -22 + legH * 0.5, zz), 3.2, legH, 4, "252539", SM)
				p(m, "LegFoot", F(s * 20.2, -20.5, zz), 4.4, 3, 5, "191724", SM)
				for yy = -14, deckY - 4, 7 do
					p(m, "LegCollar", F(s * 20.2, yy, zz), 3.8, 1.1, 4.6, "EF7423", SM)
				end
				-- Side vertical riser pipe on inner face of leg.
				p(m, "RiserPipe", F(s * 18.2, -2 + (deckY + 2) * 0.15, zz), 1.2, deckY - 2, 1.2, "B85A24", MET)
			end
			-- Main bridge beam with hazard gold blocks and copper manifold pipe.
			p(m, "Girder", F(0, deckY, zz), 44, 3, 5, "252539", SM)
			p(m, "GirderGold", F(0, deckY + 1.8, zz), 44.4, 0.6, 5.4, "FFBF4D", SM)
			for i = -9, 9 do
				p(m, "Hazard", F(i * 2.3, deckY - 0.1, zz - 2.56), 1.2, 1.4, 0.12, i % 2 == 0 and "FFBF4D" or "174752", i % 2 == 0 and SM or SM)
			end
			p(m, "CopperPipe", F(0, deckY + 3.4, zz), 40, 2.2, 2.2, "EF7423", MET)
			for _, px in ipairs({-14, 0, 14}) do
				p(m, "PipeValve", F(px, deckY + 5.2, zz), 2.2, 1.6, 2.2, "0F9B8E", SM)
			end
			-- Pressure gauge dial on front face.
			cylZ(m, "GaugeRim", F(0, deckY + 0.4, zz - 3.2), 0, 0, 0, 1.2, 5.4, "FFBF4D", SM)
			cylZ(m, "GaugeFace", F(0, deckY + 0.4, zz - 3.9), 0, 0, 0, 0.3, 4, "FFF2B2", NE)
			-- Two hanging chains with short hook loads at x=+-11 (outside center flight corridor X +-6.5, bottom >= 24.5? Keep bottom >= 24 to clear cam max 16.4!).
			for _, hx in ipairs({-11, 11}) do
				p(m, "ShortChain", F(hx, deckY - 3.6, zz), 0.3, 4.6, 0.3, "191724", MET)
				p(m, "HookLamp", F(hx, deckY - 6.2, zz), 2, 1.4, 2, "FFBF4D", SM)
				p(m, "HookGlow", F(hx, deckY - 7.1, zz), 1.3, 0.4, 1.3, "FFAC23", NE)
			end
			ctx.addBlocker(lL[1], lL[2], lL[3], lL[4], lL[5], lL[6])
			ctx.addBlocker(lR[1], lR[2], lR[3], lR[4], lR[5], lR[6])
			ctx.addBlocker(sp[1], sp[2], sp[3], sp[4], sp[5], sp[6])
			return true
		end
	end
	return false
end

for i, z in ipairs({-472, -504, -536, -446}) do
	forgePipeGantry(z, 29 + (i % 3) * 2, i)
end

-- Spool terminals: spark emitters and jagged lightning arcs between neighbouring spool tops.
local sparkGaps = {}
for _, q in world.CopperForge:GetChildren() do
	if q:IsA("BasePart") and q.Name == "SparkGap" then table.insert(sparkGaps, q) end
end
table.sort(sparkGaps, function(a, b)
	if (a.Position.X > 0) ~= (b.Position.X > 0) then return a.Position.X < b.Position.X end
	return a.Position.Z > b.Position.Z
end)
local arcModel = Instance.new("Model") arcModel.Name = "CoilArcs" arcModel.Parent = world.LZU_CopperForge
local bySide = {}
for _, gap in ipairs(sparkGaps) do
	-- Spark emitter on terminal.
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(ctx.C("FFF6B0"), ctx.C("FF8A1E"))
	e.LightEmission = 0.9 e.LightInfluence = 0
	e.Size = NumberSequence.new(0.8, 0.15)
	e.Lifetime = NumberRange.new(0.35, 0.8)
	e.Rate = 10
	e.Speed = NumberRange.new(8, 18)
	e.SpreadAngle = Vector2.new(70, 70)
	e.Acceleration = V(0, -18, 0)
	e.Parent = gap
	local s = gap.Position.X > 0 and 1 or -1
	bySide[s] = bySide[s] or {}
	table.insert(bySide[s], gap)
end
for s, list in pairs(bySide) do
	for i = 1, #list - 1 do
		local a, b = list[i], list[i + 1]
		if math.abs(a.Position.Z - b.Position.Z) < 40 then
			local p0 = a.Position + V(0, 1.5, 0)
			local p3 = b.Position + V(0, 1.5, 0)
			local peakY = math.max(p0.Y, p3.Y) + 6.5
			local pts = {
				p0,
				p0:Lerp(p3, 0.22) + V(s * -1.4, 4, 1.2),
				V((p0.X + p3.X) * 0.5 - s * 2.2, peakY, (p0.Z + p3.Z) * 0.5),
				p3:Lerp(p0, 0.22) + V(s * -1.4, 3.5, -1.2),
				p3,
			}
			for k = 1, #pts - 1 do
				bar(arcModel, "CoilArcOuter", pts[k], pts[k + 1], 0.55, "FFAE34", NE)
				-- Inner core slightly offset Z so front faces are not coplanar.
				bar(arcModel, "CoilArcCore", pts[k] + V(0, 0.06, -0.4), pts[k + 1] + V(0, 0.06, -0.4), 0.24, "FFF7C8", NE)
			end
		end
	end
end

-- =========================================================================
-- Z6: Lane-level crystal prism arches between crystal fans (struts at X=+-15.8
-- between Cell rails and crystal sockets, crossbar bottom >= 26 > max cam.Y 19).
-- =========================================================================
local mLane6 = world.LZU_GlassCache.Lane
local function crystalArch(z, topY, accent)
	local legL = {-17.2, -14.3, -22, topY, z - 2.9, z + 2.9}
	local legR = {14.3, 17.2, -22, topY, z - 2.9, z + 2.9}
	local span = {-15.5, 15.5, 26, topY + 9, z - 3.2, z + 3.2}
	for _, dz in ipairs({0, 2, -2, 3.5, -3.5}) do
		local zz = z + dz
		local lL = {legL[1], legL[2], legL[3], legL[4], zz - 2.7, zz + 2.7}
		local lR = {legR[1], legR[2], legR[3], legR[4], zz - 2.7, zz + 2.7}
		local sp = {span[1], span[2], span[3], span[4], zz - 3, zz + 3}
		if ctx.clearBounds(lL[1], lL[2], lL[3], lL[4], lL[5], lL[6], 0.15)
			and ctx.clearBounds(lR[1], lR[2], lR[3], lR[4], lR[5], lR[6], 0.15)
			and ctx.clearBounds(sp[1], sp[2], sp[3], sp[4], sp[5], sp[6], 0.15) then
			local m = Instance.new("Model") m.Name = "CrystalArch" m.Parent = mLane6
			local postTop = topY - 4
			local postH = postTop - (-22)
			for _, s in ipairs({-1, 1}) do
				p(m, "CArchFoot", F(s * 15.75, -20.8, zz), 3.4, 2.8, 4.6, "172554", SM)
				p(m, "CArchFootGlow", F(s * 15.75, -19.2, zz), 3.5, 0.4, 4.7, accent, NE)
				p(m, "CArchGlass", F(s * 15.75, -22 + postH * 0.5 + 2.6, zz), 2.4, postH - 2.6, 3.2, accent, GL, nil, 0.24)
				p(m, "CArchCore", F(s * 15.75, -22 + postH * 0.5 + 2.6, zz), 0.8, postH - 2, 1.2, accent, NE)
				-- Angular crown strut from (s*15.75, postTop) to (s*6.5, topY+2.5) and then to center.
				bar(m, "CArchSlope", V(s * 15.75, postTop, zz), V(s * 6.5, topY + 2.6, zz), 2.8, "423797", SM)
				bar(m, "CArchSlopeGlow", V(s * 15.75, postTop, zz - 1.5), V(s * 6.5, topY + 2.6, zz - 1.5), 0.65, accent, NE)
				bar(m, "CArchSlopeTop", V(s * 6.5, topY + 2.6, zz), V(0, topY + 5.5, zz), 2.8, "172554", SM)
				-- Crystal shard sitting on arch shoulder.
				p(m, "ShoulderShard", F(s * 13.5, postTop + 2, zz) * A(0, 0, -s * 0.3), 2, 5, 2, "49EAFF", NE)
			end
			p(m, "CArchTie", F(0, topY + 1.6, zz), 13.5, 1.8, 3, "172554", SM)
			p(m, "CArchTieGlow", F(0, topY + 1.6, zz - 1.6), 11, 0.5, 0.2, accent, NE)
			-- Hanging diamond ornament (bottom >= Y 26.2).
			local ornY = math.max(29.5, topY - 1.5)
			p(m, "OrnChain", F(0, (topY + ornY + 2) * 0.5, zz), 0.4, topY - ornY - 2, 0.4, "DBFFFF", SM)
			p(m, "OrnDiamond", F(0, ornY, zz) * A(0, 0, pi / 4), 3, 3, 1.6, accent, NE)
			local key = F(0, topY + 6.8, zz) * A(0, 0, pi / 4)
			p(m, "CArchKey", key, 4.2, 4.2, 2.2, "DBFFFF", SM)
			p(m, "CArchKeyGlow", key * F(0, 0, -1.2), 2.2, 2.2, 0.2, accent, NE)
			ctx.addBlocker(lL[1], lL[2], lL[3], lL[4], lL[5], lL[6])
			ctx.addBlocker(lR[1], lR[2], lR[3], lR[4], lR[5], lR[6])
			ctx.addBlocker(sp[1], sp[2], sp[3], sp[4], sp[5], sp[6])
			return true
		end
	end
	ctx.missed.CrystalArch = (ctx.missed.CrystalArch or 0) + 1
	return false
end

local archPlaced = 0
for i, item in ipairs({{-592, 29, "49EAFF"}, {-616, 32, "9D8CFF"}, {-640, 30, "49EAFF"}, {-664, 33, "DBFFFF"}, {-688, 30, "9D8CFF"}}) do
	if crystalArch(item[1], item[2], item[3]) then archPlaced += 1 end
end

-- Add more visible hover crystals for Z6 lower in the frame where clear (Y 22-32, X +-21..30 in gaps).
local movers6 = ctx.moversRoot.Movers_Z6
local placedHovers = 0
for _, sp in ipairs({{-21, 25, -592}, {21, 27, -616}, {-21, 26, -640}, {21, 25, -664}, {-21, 27, -688}, {24, 24, -604}, {-24, 24, -676}, {25, 30, -652}}) do
	local x, y, z = sp[1], sp[2], sp[3]
	if ctx.clearBounds(x - 2.5, x + 2.5, y - 4, y + 5, z - 2.5, z + 2.5, 0.3) then
		ctx.floatModel(movers6, "LowHoverGem", V(x, y, z), #movers6:GetChildren() * 1.3, function(m, home)
			p(m, "GemOuter", home * A(0, 0, pi / 4), 3, 5.5, 3, "49EAFF", GL, nil, 0.22)
			p(m, "GemCore", home * A(0, 0, pi / 4), 1.2, 6.8, 1.2, "FF7CE8", NE)
			p(m, "GemTop", home * F(0, 3.4, 0), 1.4, 1.4, 1.4, "DBFFFF", NE)
			p(m, "GemBot", home * F(0, -3.4, 0), 1.4, 1.4, 1.4, "DBFFFF", NE)
		end)
		ctx.addBlocker(x - 2.5, x + 2.5, y - 4, y + 5, z - 2.5, z + 2.5)
		placedHovers += 1
	end
end

local fixedN = ctx.fixCoplanar()
game:GetService("Selection"):Set({})
end

do
local ctx = _G.__LZU
local F, A, V, pi = ctx.F, ctx.A, ctx.V, ctx.pi
local SM, NE, GL, MET = ctx.SM, ctx.NE, ctx.GL, ctx.MET
local p, cylY, cylZ, bar = ctx.p, ctx.cylY, ctx.cylZ, ctx.bar
local world = ctx.world

local mLane4 = world.LZU_LaserBus.Lane
local mLane5 = world.LZU_CopperForge.Lane
local mLane6 = world.LZU_GlassCache.Lane

for _, m in mLane4:GetChildren() do if m.Name == "LaserMidArch" then m:Destroy() end end
for _, m in mLane6:GetChildren() do if m.Name == "CrystalArch" then m:Destroy() end end
for _, m in mLane5:GetChildren() do if m.Name == "ForgePipeGantry" then m:Destroy() end end
ctx.rebuildIndex()

-- Z4: 2 clean mid arches between existing 3 gates -> rhythm ~23 studs.
local n4 = 0
for i, item in ipairs({{-361, 27}, {-407, 29}}) do
	local z, topY = item[1], item[2]
	local lL = {-17.1, -14.4, -22, topY, z - 2.7, z + 2.7}
	local lR = {14.4, 17.1, -22, topY, z - 2.7, z + 2.7}
	local sp = {-16.6, 16.6, 23.5, topY + 9, z - 2.9, z + 2.9}
	if ctx.clearBounds(lL[1],lL[2],lL[3],lL[4],lL[5],lL[6],0.15)
		and ctx.clearBounds(lR[1],lR[2],lR[3],lR[4],lR[5],lR[6],0.15)
		and ctx.clearBounds(sp[1],sp[2],sp[3],sp[4],sp[5],sp[6],0.15) then
		local m = Instance.new("Model") m.Name = "LaserMidArch" m.Parent = mLane4
		local postH = (topY - 3) - (-21)
		for _, s in ipairs({-1, 1}) do
			p(m, "MAFoot", F(s * 15.75, -21, z), 3.4, 2.8, 4.6, "191329", SM)
			p(m, "MAPillar", F(s * 15.75, -22 + postH * 0.5 + 2.2, z), 2.4, postH - 2.4, 3, "252039", SM)
			p(m, "MAStripe", F(s * 15.75, -22 + postH * 0.5 + 2.2, z - 1.56), 0.7, postH - 4, 0.18, "FF4735", NE)
			p(m, "MABumper", F(s * 15.75, -16.8, z), 3.5, 0.8, 4.7, "FFB525", SM)
			bar(m, "MABrace", V(s * 15.75, topY - 4, z), V(s * 8.5, topY + 3.5, z), 2.2, "252039", SM)
			bar(m, "MABraceGlow", V(s * 15.75, topY - 4, z - 1.25), V(s * 8.5, topY + 3.5, z - 1.25), 0.7, "FF3B35", NE)
		end
		p(m, "MABeam", F(0, topY + 3.8, z), 32.6, 2.2, 3.2, "252039", SM)
		p(m, "MABeamTop", F(0, topY + 5.2, z), 33, 0.55, 3.4, "FFB525", SM)
		p(m, "MABeamGlow", F(0, topY + 3.8, z - 1.7), 28, 0.6, 0.2, "FF4735", NE)
		local badge = F(0, topY + 6.4, z) * A(0, 0, pi / 4)
		p(m, "MABadge", badge, 3.8, 3.8, 1.4, "FFB525", SM)
		p(m, "MABadgeCore", F(0, topY + 6.4, z - 0.8) * A(0, 0, pi / 4), 2.2, 2.2, 0.2, "FFF3B0", NE)
		for _, hx in ipairs({-5.2, 5.2}) do
			p(m, "MAPod", F(hx, topY + 1.9, z), 1.6, 1.8, 1.8, "FFB525", SM)
			p(m, "MAPodGlow", F(hx, topY + 0.8, z), 1, 0.5, 1, "FF4735", NE)
		end
		ctx.addBlocker(lL[1],lL[2],lL[3],lL[4],lL[5],lL[6])
		ctx.addBlocker(lR[1],lR[2],lR[3],lR[4],lR[5],lR[6])
		ctx.addBlocker(sp[1],sp[2],sp[3],sp[4],sp[5],sp[6])
		n4 += 1
	end
end

-- Z5: 3 forge pipe gantries in gaps between coils (crossbar bottom >= 26.2).
local n5 = 0
for i, z in ipairs({-472, -504, -536}) do
	local deckY = 29.5 + (i % 3) * 1.5
	local lL = {15.4, 19.2, -21.5, 31, z - 2.6, z + 2.6}
	local lR = {-19.2, -15.4, -21.5, 31, z - 2.6, z + 2.6}
	local sp = {-19.2, 19.2, 26.2, deckY + 7, z - 3.2, z + 3.2}
	local ok = ctx.clearBounds(lL[1],lL[2],lL[3],lL[4],lL[5],lL[6],0.2)
		and ctx.clearBounds(lR[1],lR[2],lR[3],lR[4],lR[5],lR[6],0.2)
		and ctx.clearBounds(sp[1],sp[2],sp[3],sp[4],sp[5],sp[6],0.2)
	if not ok then
		-- try small z shift
		for _, dz in ipairs({2, -2, 3.5, -3.5}) do
			local zz = z + dz
			lL = {15.4, 19.2, -21.5, 31, zz - 2.6, zz + 2.6}
			lR = {-19.2, -15.4, -21.5, 31, zz - 2.6, zz + 2.6}
			sp = {-19.2, 19.2, 26.2, deckY + 7, zz - 3.2, zz + 3.2}
			if ctx.clearBounds(lL[1],lL[2],lL[3],lL[4],lL[5],lL[6],0.2)
				and ctx.clearBounds(lR[1],lR[2],lR[3],lR[4],lR[5],lR[6],0.2)
				and ctx.clearBounds(sp[1],sp[2],sp[3],sp[4],sp[5],sp[6],0.2) then
				z = zz ok = true break
			end
		end
	end
	if ok then
		local m = Instance.new("Model") m.Name = "ForgePipeGantry" m.Parent = mLane5
		local legH = (deckY + 1) - (-22)
		for _, s in ipairs({-1, 1}) do
			p(m, "GantryLeg", F(s * 17.3, -22 + legH * 0.5, z), 2.6, legH, 3.6, "252539", SM)
			p(m, "LegFoot", F(s * 17.3, -20.8, z), 3.4, 2.6, 4.4, "191724", SM)
			for yy = -13, deckY - 4, 7 do
				p(m, "LegCollar", F(s * 17.3, yy, z), 3.2, 1, 4.2, "EF7423", SM)
			end
			p(m, "RiserPipe", F(s * 15.6, (-12 + deckY) * 0.5, z), 1, deckY + 12, 1, "B85A24", MET)
		end
		p(m, "Girder", F(0, deckY, z), 37.6, 2.8, 4.6, "252539", SM)
		p(m, "GirderGold", F(0, deckY + 1.7, z), 37.8, 0.6, 4.8, "FFBF4D", SM)
		for k = -7, 7 do
			p(m, "Hazard", F(k * 2.2, deckY - 0.1, z - 2.36), 1.1, 1.3, 0.12, k % 2 == 0 and "FFBF4D" or "174752", SM)
		end
		p(m, "CopperPipe", F(0, deckY + 3.3, z), 35, 2.1, 2.1, "EF7423", MET)
		for _, px in ipairs({-11, 0, 11}) do
			p(m, "PipeValve", F(px, deckY + 5, z), 2, 1.5, 2, "0F9B8E", SM)
		end
		cylZ(m, "GaugeRim", F(0, deckY + 0.4, z - 2.9), 0, 0, 0, 1, 5, "FFBF4D", SM)
		cylZ(m, "GaugeFace", F(0, deckY + 0.4, z - 3.5), 0, 0, 0, 0.25, 3.6, "FFF2B2", NE)
		-- Short hanging lanterns at x=+-8.5 (clear of flight camera X +-6.5, bottom >= 25).
		for _, hx in ipairs({-8.5, 8.5}) do
			p(m, "ShortChain", F(hx, deckY - 3.3, z), 0.28, 4, 0.28, "191724", MET)
			p(m, "HookLamp", F(hx, deckY - 5.5, z), 1.8, 1.3, 1.8, "FFBF4D", SM)
			p(m, "HookGlow", F(hx, deckY - 6.3, z), 1.1, 0.4, 1.1, "FFAC23", NE)
		end
		ctx.addBlocker(lL[1],lL[2],lL[3],lL[4],lL[5],lL[6])
		ctx.addBlocker(lR[1],lR[2],lR[3],lR[4],lR[5],lR[6])
		ctx.addBlocker(sp[1],sp[2],sp[3],sp[4],sp[5],sp[6])
		n5 += 1
	end
end

-- Z6: 5 crystal arches with solid crystal prism pillars (native rib style) instead of neon tubes.
local n6 = 0
for i, item in ipairs({{-592, 29, "25CCFF", "49EAFF"}, {-616, 32, "7687FF", "9D8CFF"}, {-640, 30, "25CCFF", "49EAFF"}, {-664, 33, "5C8DFF", "DBFFFF"}, {-688, 30, "7687FF", "9D8CFF"}}) do
	local z, topY, bodyCol, accent = item[1], item[2], item[3], item[4]
	local lL = {14.15, 17.25, -22, topY, z - 2.7, z + 2.7}
	local lR = {-17.25, -14.15, -22, topY, z - 2.7, z + 2.7}
	local sp = {-15.5, 15.5, 26, topY + 9, z - 3.2, z + 3.2}
	local zz = z
	local ok = ctx.clearBounds(lL[1],lL[2],lL[3],lL[4],lL[5],lL[6],0.12)
		and ctx.clearBounds(lR[1],lR[2],lR[3],lR[4],lR[5],lR[6],0.12)
		and ctx.clearBounds(sp[1],sp[2],sp[3],sp[4],sp[5],sp[6],0.12)
	if not ok then
		for _, dz in ipairs({2, -2, 3.5, -3.5}) do
			zz = z + dz
			lL = {14.15, 17.25, -22, topY, zz - 2.7, zz + 2.7}
			lR = {-17.25, -14.15, -22, topY, zz - 2.7, zz + 2.7}
			sp = {-15.5, 15.5, 26, topY + 9, zz - 3.2, zz + 3.2}
			if ctx.clearBounds(lL[1],lL[2],lL[3],lL[4],lL[5],lL[6],0.12)
				and ctx.clearBounds(lR[1],lR[2],lR[3],lR[4],lR[5],lR[6],0.12)
				and ctx.clearBounds(sp[1],sp[2],sp[3],sp[4],sp[5],sp[6],0.12) then ok = true break end
		end
	end
	if ok then
		local m = Instance.new("Model") m.Name = "CrystalArch" m.Parent = mLane6
		local postTop = topY - 4
		local postH = postTop - (-19)
		for _, s in ipairs({-1, 1}) do
			local px = s * 15.7
			-- Socket foot on floor.
			p(m, "CArchFoot", F(px, -20.4, zz), 3.2, 3.4, 4.4, "172554", SM)
			p(m, "CArchFootLip", F(px, -18.5, zz), 3.3, 0.5, 4.5, "49EAFF", NE)
			-- Solid crystal column with neon corner strips and refraction slash.
			p(m, "CArchCol", F(px, -18 + postH * 0.5, zz), 2.8, postH, 3, bodyCol, SM)
			for _, sx in ipairs({-1, 1}) do
				p(m, "CArchEdge", F(px + sx * 1.35, -18 + postH * 0.5, zz - 1.52), 0.32, postH - 0.8, 0.2, "49EAFF", NE)
			end
			p(m, "CArchSlash", F(px, -2, zz - 1.68) * A(0, 0, 0.5), 2.6, 1.3, 0.14, "DBFFFF", NE)
			-- Crown sloped crystal beams converging to peak.
			bar(m, "CArchSlope", V(px, postTop, zz), V(s * 6.2, topY + 2.6, zz), 3, bodyCol, SM)
			bar(m, "CArchSlopeGlow", V(px, postTop, zz - 1.58), V(s * 6.2, topY + 2.6, zz - 1.58), 0.7, accent, NE)
			bar(m, "CArchSlopeTop", V(s * 6.2, topY + 2.6, zz), V(0, topY + 5.4, zz), 2.8, "423797", SM)
			-- Crystal tip shard above shoulder.
			p(m, "ShoulderShard", F(s * 13.2, postTop + 2.6, zz) * A(0, 0, -s * 0.25), 1.8, 4.8, 2, "DBFFFF", SM)
		end
		p(m, "CArchTie", F(0, topY + 1.4, zz), 13, 1.8, 3, "172554", SM)
		p(m, "CArchTieGlow", F(0, topY + 1.4, zz - 1.56), 10.5, 0.5, 0.2, accent, NE)
		local ornY = math.max(28.8, topY - 1.8)
		p(m, "OrnLink", F(0, (topY + ornY + 2.4) * 0.5, zz), 0.4, topY - ornY - 2.4, 0.4, "49EAFF", NE)
		p(m, "OrnDiamond", F(0, ornY, zz) * A(0, 0, pi / 4), 2.8, 2.8, 1.5, accent, NE)
		local key = F(0, topY + 6.6, zz) * A(0, 0, pi / 4)
		p(m, "CArchKey", key, 4, 4, 2.2, "172554", SM)
		p(m, "CArchKeyGlow", F(0, topY + 6.6, zz - 1.2) * A(0, 0, pi / 4), 2.4, 2.4, 0.2, accent, NE)
		ctx.addBlocker(lL[1],lL[2],lL[3],lL[4],lL[5],lL[6])
		ctx.addBlocker(lR[1],lR[2],lR[3],lR[4],lR[5],lR[6])
		ctx.addBlocker(sp[1],sp[2],sp[3],sp[4],sp[5],sp[6])
		n6 += 1
	end
end

local fixedN = ctx.fixCoplanar()
game:GetService("Selection"):Set({})
end

do
local ctx = _G.__LZU
assert(ctx and ctx.placeOuterReal and ctx.placeReal, "helpers missing")
local F, A, V, pi = ctx.F, ctx.A, ctx.V, ctx.pi
local SM, NE, GL, MET = ctx.SM, ctx.NE, ctx.GL, ctx.MET
local p, cylY, cylZ, cylX = ctx.p, ctx.cylY, ctx.cylZ, ctx.cylX
local lib = ctx.lib
local world = ctx.world

ctx.tag = "polish"
ctx.missed = {}
local rng = Random.new(909090)

-- 1. Extend cyan Lagoon so horizon stays clean from high angles.
if world.IslandBounds and world.IslandBounds:FindFirstChild("Lagoon") then
	world.IslandBounds.Lagoon.Size = V(6000, 2, 6000)
end

ctx.rebuildIndex()

-- 2. Add ~24 more organic islets along outer edges (X 132..208) in gaps and beyond Terrace B.
local isletPalettes = {
	[2] = {capA = "1B6B8C", capB = "2182A8", rock = "2A4666", band = "2C6F99"},
	[3] = {capA = "5B34A6", capB = "6D40C2", rock = "362062", band = "7B3CC2"},
	[4] = {capA = "4A1F3D", capB = "5B2548", rock = "2A1838", band = "7E2344"},
	[5] = {capA = "3B2F35", capB = "4A383C", rock = "25202B", band = "7A4422"},
	[6] = {capA = "1E2A5E", capB = "28377A", rock = "141C42", band = "35459E"},
}
local function zoneOfZ(zp)
	if zp < 232 then return 2 elseif zp < 328 then return 3 elseif zp < 440 then return 4 elseif zp < 568 then return 5 else return 6 end
end

local newIslets = {}
for s = -1, 1, 2 do
	local triesMade = 0
	for k = 10, 45 do
		if triesMade >= 14 then break end
		local row = ctx.rowsByK[k]
		local si = row.sides[s]
		local zc = -16 * k
		local zp = -zc
		local c = {x = s * (142 + (k % 4) * 16), z = zc + ((k % 2 == 0) and 5 or -5), w = (k % 3 == 0) and 32 or 24, d = 24, y = 11 + (k % 4) * 3}
		-- Check overlap against Terrace A (80..120) and Terrace B across all nearby rows and existing islets.
		local ok = true
		local cMinX, cMaxX = math.abs(c.x) - c.w * 0.5, math.abs(c.x) + c.w * 0.5
		for rk = math.max(10, k - 3), math.min(45, k + 3) do
			local r = ctx.rowsByK[rk].sides[s]
			local rz1, rz2 = -16 * rk - 8, -16 * rk + 8
			if c.z + c.d * 0.5 > rz1 - 1 and c.z - c.d * 0.5 < rz2 + 1 then
				local maxLand = r.hasB and r.bEnd or 120
				if cMinX < maxLand + 3 then ok = false break end
			end
		end
		if ok then
			for _, isl in ipairs(ctx.islets) do
				if math.abs(isl.x - c.x) < (isl.w + c.w) * 0.5 + 4 and math.abs(isl.z - c.z) < (isl.d + c.d) * 0.5 + 4 then ok = false break end
			end
		end
		if ok then
			-- Check against existing placed props in case an islet lands under an existing outer tower (shift Z by 6 if so).
			local bx1, bx2 = math.min(c.x - c.w * 0.5, c.x + c.w * 0.5), math.max(c.x - c.w * 0.5, c.x + c.w * 0.5)
			if not ctx.clearBounds(bx1, bx2, c.y - 4, c.y + 45, c.z - c.d * 0.5, c.z + c.d * 0.5, 1.5) then
				ok = false
			end
		end
		if ok then
			local z = zoneOfZ(zp)
			local pal = isletPalettes[z]
			local m = ctx.terrainRoot:FindFirstChild("Terrain_Z" .. z)
			local nx = math.floor(c.w / 8)
			for xi = 0, nx - 1 do
				for zi = 0, 2 do
					local xt = c.x - c.w * 0.5 + 4 + xi * 8
					local zt = c.z - c.d * 0.5 + 4 + zi * 8
					ctx.groundBox(m, "IsletCap", F(xt, c.y - 1.1, zt), 8, 2.2, 8, (xi + zi) % 2 == 0 and pal.capA or pal.capB, SM)
				end
			end
			local ch = (c.y - 5.2) - (-43.7)
			ctx.groundBox(m, "IsletRock", F(c.x, -43.7 + ch * 0.5, c.z), c.w - 1.2, ch, c.d - 1.2, pal.rock, SM)
			ctx.groundBox(m, "IsletBand", F(c.x, c.y - 2.2 - 1.5, c.z), c.w - 0.4, 3, c.d - 0.4, pal.band, SM)
			table.insert(ctx.islets, c)
			table.insert(newIslets, c)
			triesMade += 1
		end
	end
end

ctx.rebuildIndex()

-- Populate new islets and fill remaining outer patches on Z2 and Z3.
for idx, isl in ipairs(newIslets) do
	local s = isl.x > 0 and 1 or -1
	local z = zoneOfZ(-isl.z)
	ctx.placeOuterReal(ctx.world[({[2] = "LZU_CoolantRim", [3] = "LZU_GlitchRim", [4] = "LZU_LaserBus", [5] = "LZU_CopperForge", [6] = "LZU_GlassCache"})[z]].Outer or ctx.world.LZU_LaserBus.Outer, "NewIsletProp", {
		x = isl.x, z = isl.z, lx = -s, lz = 0,
		minX = isl.x - 11, maxX = isl.x + 11, minZ = isl.z - 10.5, maxZ = isl.z + 10.5, pad = 0.3,
	}, function(m, base)
		if z == 2 then
			lib.pipeRig(m, base, "EAFBFF", "29507A", "FF8B2E", "5CF5FF")
			lib.blockTree(m, base * F(-6, 0, -5), "6B4A32", "2BD5C8", "6EF0D8", 0.8)
		elseif z == 3 then
			lib.pixelWindow(m, base, 13, 11, "F4EFFF", "261B4D", "FFD029", "FF3E9D")
		elseif z == 4 then
			lib.capacitorBank(m, base, rng, "B3233E", "FFB525", "FF4735")
			lib.lampPost(m, base * F(5, 0, 4), "252039", "FFE8A4", "FFB525", 12)
		elseif z == 5 then
			-- Crucible / chimney cluster on islet.
			p(m, "IslPad", base * F(0, 1, 0), 14, 2, 14, "252539", SM)
			cylY(m, "IslStack", base, -3, 12, 0, 22, 4.2, "174752", SM)
			cylY(m, "IslStackCap", base, -3, 23.2, 0, 1.2, 5, "FFBF4D", SM)
			lib.ingotStack(m, base * F(4, 2, 2), rng, "EF7423", "FFBF4D")
		else
			lib.crystalCluster(m, base, rng, {b1 = "8EEBFF", b2 = "49EAFF", tip = "DBFFFF", edge = "49EAFF", baseCol = "172554", glass = true}, 0.95)
		end
	end)
end

-- Denser outer fill for Z2 Coolant (X >= 80 only) and Z3 Glitch (X >= 80 only).
local z2Med = {
	function(m, base) lib.blockTree(m, base, "6B4A32", "2BD5C8", "6EF0D8", 1.15) end,
	function(m, base) lib.blockTree(m, base, "FFF0D2", "3CC6E8", "8CF2FF", 1.05) end,
	function(m, base) lib.pipeRig(m, base, "EAFBFF", "29507A", "FF8B2E", "5CF5FF") end,
	function(m, base)
		-- Coolant water basin with pipes.
		p(m, "Basin", base * F(0, 1, 0), 11, 2.2, 9, "29507A", SM)
		p(m, "Water", base * F(0, 2.15, 0), 9.2, 0.3, 7.2, "2CE0E8", NE)
		p(m, "PipeOut", base * F(4, 5, 0), 1.8, 6, 1.8, "FF8B2E", SM)
	end,
}
for s = -1, 1, 2 do
	local mZ2 = world.LZU_CoolantRim.Outer
	for i = 1, 50 do
		ctx.placeOuterReal(mZ2, "Z2OuterFill" .. (i % 4), {
			x = s * (88 + (i * 11) % 68), z = -154 - i * 1.6, lx = -s, lz = 0,
			minX = s > 0 and 80.7 or -160, maxX = s > 0 and 160 or -80.7, minZ = -230, maxZ = -154, pad = 0.3,
		}, z2Med[(i - 1) % #z2Med + 1])
	end
	local mZ3 = world.LZU_GlitchRim.Outer
	local z3Med = {
		function(m, base) lib.pixelWindow(m, base, 12, 10, "F4EFFF", "261B4D", "FFD029", "FF3E9D") end,
		function(m, base) lib.blockTree(m, base, "3C276E", "8A42E8", "C95BFF", 1.1) end,
		function(m, base)
			-- Glitch pixel cube cluster on base.
			p(m, "GlBase", base * F(0, 0.8, 0), 9, 1.6, 9, "2B1B57", SM)
			for k = 1, 5 do
				p(m, "GlCube", base * F(((k * 7) % 5) - 2, 2.5 + (k % 3) * 2.6, ((k * 3) % 4) - 1.5), 2.6, 2.6, 2.6, k % 2 == 0 and "FF4ED2" or "5CF6FF", k % 3 == 0 and NE or SM)
			end
		end,
		function(m, base)
			p(m, "Srv", base * F(0, 7, 0), 5.5, 14, 5.5, "321F63", SM)
			for k = 1, 4 do p(m, "SrvLED", base * F(0, 2.5 + k * 3, -2.8), 3.8, 0.5, 0.14, k % 2 == 0 and "5CF6FF" or "FF4ED2", NE) end
			p(m, "SrvCap", base * F(0, 14.5, 0), 6, 1, 6, "FF4ED2", SM)
		end,
	}
	for i = 1, 55 do
		ctx.placeOuterReal(mZ3, "Z3OuterFill" .. (i % 4), {
			x = s * (88 + (i * 13) % 68), z = -234 - i * 1.7, lx = -s, lz = 0,
			minX = s > 0 and 80.7 or -160, maxX = s > 0 and 160 or -80.7, minZ = -326, maxZ = -234, pad = 0.3,
		}, z3Med[(i - 1) % #z3Med + 1])
	end
end

local fixedN = ctx.fixCoplanar()
game:GetService("Selection"):Set({})
end

do
local ctx = _G.__LZU
assert(ctx and ctx.placeOuterReal, "helpers missing")
local F, A, V = ctx.F, ctx.A, ctx.V
local SM, NE, GL, MET = ctx.SM, ctx.NE, ctx.GL, ctx.MET
local p, cylY = ctx.p, ctx.cylY
local rng = Random.new(121212)

ctx.tag = "scatter"
ctx.missed = {}
ctx.rebuildIndex()

local buildersByZone = {
	[2] = {
		function(m, base)
			-- Small coolant puddle with foam edge.
			ctx.groundBox(m, "Puddle", base * F(0, 0.08, 0), 3.4, 0.12, 2.8, "2CE8F0", NE)
			p(m, "FoamDot", base * F(0.6, 0.2, -0.4), 0.9, 0.15, 0.7, "EAFFFF", SM)
		end,
		function(m, base)
			-- Mini pipe valve.
			cylY(m, "MiniPipe", base, 0, 1.4, 0, 2.8, 1.1, "EAFBFF", SM)
			cylY(m, "MiniValve", base, 0, 2.9, 0, 0.4, 1.6, "FF8B2E", SM)
		end,
		function(m, base)
			p(m, "MiniShard", base * F(0, 1.6, 0) * A(0, 0, 0.22), 1.3, 3.2, 1.3, "5CF5FF", SM)
			p(m, "MiniShard", base * F(1, 1.1, 0.5) * A(0, 0, -0.3), 1, 2.2, 1, "B8FFFF", SM)
		end,
		function(m, base)
			-- Tiny bush cluster (teal).
			p(m, "Bush", base * F(0, 0.7, 0), 2.6, 1.5, 2.4, "1DB8A8", SM)
			p(m, "BushTop", base * F(-0.2, 1.6, 0.2), 1.7, 0.9, 1.6, "4EF0D8", SM)
		end,
	},
	[3] = {
		function(m, base)
			p(m, "PixCube", base * F(-0.5, 0.8, 0), 1.6, 1.6, 1.6, "FF4ED2", NE)
			p(m, "PixCube", base * F(1.1, 0.5, 0.6), 1, 1, 1, "5CF6FF", NE)
		end,
		function(m, base)
			p(m, "MiniBar", base * F(0, 0.6, 0), 2.8, 1.4, 1.4, "321F63", SM)
			p(m, "MiniBarLED", base * F(0, 0.8, -0.75), 2.1, 0.35, 0.12, "5CF6FF", NE)
		end,
		function(m, base)
			p(m, "Shard", base * F(0, 1.5, 0) * A(0, 0, 0.2), 1.4, 3, 1.4, "B14CFF", SM)
			p(m, "Shard2", base * F(0.9, 1, 0.4), 0.9, 2, 0.9, "FF7AEB", NE)
		end,
		function(m, base)
			p(m, "Pod", base * F(0, 0.5, 0), 2.4, 1, 2, "261B4D", SM)
			p(m, "PodGlow", base * F(0, 1.05, 0), 1.6, 0.2, 1.2, "FFD029", NE)
		end,
	},
	[4] = {
		function(m, base)
			-- Gold contact node cluster.
			for _, ox in ipairs({-0.9, 0.9}) do
				for _, oz in ipairs({-0.9, 0.9}) do
					p(m, "Stud", base * F(ox, 0.35, oz), 1.2, 0.7, 1.2, "FFB525", MET)
				end
			end
		end,
		function(m, base)
			p(m, "DiodePost", base * F(0, 1.3, 0), 1, 2.6, 1, "252039", SM)
			p(m, "DiodeGlow", base * F(0, 2.8, 0), 1.2, 0.5, 1.2, "FF4735", NE)
		end,
		function(m, base)
			p(m, "MiniCap", base * F(-0.7, 1.1, 0), 1.2, 2.2, 1.2, "D91F36", SM)
			p(m, "MiniCap", base * F(0.8, 0.9, 0.2), 1.1, 1.8, 1.1, "FFB525", SM)
		end,
		function(m, base)
			p(m, "CableBox", base * F(0, 0.6, 0), 2.8, 1.3, 2, "2D2242", SM)
			p(m, "CableLED", base * F(0, 1.3, 0), 1.8, 0.14, 0.4, "FF4735", NE)
		end,
	},
	[5] = {
		function(m, base)
			-- Ore chunks with glowing ember veins.
			p(m, "Ore1", base * F(0, 0.8, 0) * A(0, 0.4, 0), 2.2, 1.8, 2, "2A2530", SM)
			p(m, "OreVein", base * F(0.2, 1.75, -0.3), 1.4, 0.16, 0.5, "FF7A1E", NE)
			p(m, "Ore2", base * F(1.4, 0.55, 0.6), 1.4, 1.2, 1.3, "3B2F35", SM)
		end,
		function(m, base)
			p(m, "Ingot1", base * F(-0.6, 0.3, 0), 1.5, 0.6, 2.8, "EF7423", MET)
			p(m, "Ingot2", base * F(0.9, 0.3, 0.2), 1.5, 0.6, 2.8, "FFBF4D", MET)
		end,
		function(m, base)
			cylY(m, "SmallBarrel", base, 0, 1.4, 0, 2.8, 1.9, "174752", SM)
			cylY(m, "BarrelBand", base, 0, 1.6, 0, 0.4, 2, "FFBF4D", SM)
		end,
		function(m, base)
			p(m, "EmberPatch", base * F(0, 0.08, 0), 2.6, 0.12, 2.2, "FF6A1A", NE)
			p(m, "SlagRock", base * F(-0.4, 0.6, 0.2), 1.4, 1.1, 1.4, "252539", SM)
		end,
	},
	[6] = {
		function(m, base)
			p(m, "MiniCrys1", base * F(0, 1.8, 0) * A(0, 0.78, 0), 1.3, 3.6, 1.3, "49EAFF", SM)
			p(m, "MiniCrys2", base * F(1, 1.2, 0.5) * A(0, 0.78, -0.2), 1, 2.4, 1, "DBFFFF", SM)
			p(m, "MiniCrys3", base * F(-0.9, 1, 0.4) * A(0, 0.78, 0.25), 0.9, 2, 0.9, "9D8CFF", NE)
		end,
		function(m, base)
			-- Data cubes trio.
			p(m, "DCube", base * F(0, 0.8, 0), 1.6, 1.6, 1.6, "423797", SM)
			p(m, "DCubeGlow", base * F(0, 1.68, 0), 0.8, 0.2, 0.8, "49EAFF", NE)
			p(m, "DCube2", base * F(1.3, 0.5, 0.4), 1, 1, 1, "9D8CFF", NE)
		end,
		function(m, base)
			p(m, "ChipMini", base * F(0, 0.25, 0), 2.6, 0.5, 2.2, "1E2D68", SM)
			p(m, "ChipDie", base * F(0, 0.58, 0), 1.2, 0.18, 1, "49EAFF", NE)
		end,
		function(m, base)
			p(m, "IceBush", base * F(0, 0.7, 0), 2.2, 1.4, 2.2, "148AF7", SM)
			p(m, "IceTip", base * F(0, 1.7, 0), 1.2, 0.8, 1.2, "DBFFFF", NE)
		end,
	},
}

local zoneModels = {
	[2] = ctx.world.LZU_CoolantRim.Outer,
	[3] = ctx.world.LZU_GlitchRim.Outer,
	[4] = ctx.world.LZU_LaserBus.Outer,
	[5] = ctx.world.LZU_CopperForge.Outer,
	[6] = ctx.world.LZU_GlassCache.Outer,
}
local zoneZRanges = {
	[2] = {-231, -153},
	[3] = {-327, -233},
	[4] = {-439, -329},
	[5] = {-567, -441},
	[6] = {-727, -569},
}

for z = 2, 6 do
	local fns = buildersByZone[z]
	local zr = zoneZRanges[z]
	local mParent = zoneModels[z]
	local placed = 0
	-- Grid sweep across outer range (both A, B and islets) with jittered candidate spots.
	for side = -1, 1, 2 do
		local countSide = 0
		for row = 0, 34 do
			for col = 0, 9 do
				if countSide >= 190 then break end
				local xAbs = 84 + col * 8.2 + rng:NextNumber(-2.2, 2.2)
				local zPref = zr[1] - 3 - row * 5.1 + rng:NextNumber(-1.6, 1.6)
				local fn = fns[(row + col + (side < 0 and 1 or 0)) % #fns + 1]
				local m = ctx.placeOuterReal(mParent, "ScatterZ" .. z, {
					x = side * xAbs, z = zPref, lx = side, lz = 0, align = false, yaw = rng:NextNumber(0, 1.2),
					minX = side * xAbs - 5, maxX = side * xAbs + 5, minZ = zr[1], maxZ = zr[2], pad = 0.15,
					gx = 2, gz = 2,
				}, fn)
				if m then countSide += 1 end
			end
		end
		placed += countSide
	end
	task.wait()
end

-- Also scatter small detail props on inner terrace gaps in Z5 and Z6 where furnaces/RAM/vaults left holes.
for _, spec in ipairs({{"LZU_CopperForge", 5, -565, -443}, {"LZU_GlassCache", 6, -709, -571}, {"LZU_LaserBus", 4, -437, -331}}) do
	local mTerr = ctx.world[spec[1]].Terraces
	local z = spec[2]
	local fns = buildersByZone[z]
	local xMin = spec[1] and 49 or 49
	for side = -1, 1, 2 do
		for i = 1, 55 do
			local zp = spec[3] - rng:NextNumber(0, spec[4] - spec[3])
			ctx.placeReal(mTerr, "TerrScatter" .. z, {
				x = side * rng:NextNumber(50.5, 64), y = 29.5, z = zp, lx = -side, lz = 0, align = false, yaw = rng:NextNumber(0, 1.5),
				minX = side > 0 and 48.6 or -66.5, maxX = side > 0 and 66.5 or -48.6, minZ = spec[4] + 1, maxZ = spec[3] - 1, pad = 0.2,
				gx = 3, gz = 3,
			}, fns[rng:NextInteger(1, #fns)])
		end
	end
	task.wait()
end

local fixedN = ctx.fixCoplanar()
game:GetService("Selection"):Set({})
local partsN = 0
for _, m in ctx.world:GetChildren() do
	if m:IsA("Model") and m.Name:sub(1, 4) == "LZU_" and m ~= ctx.terrainRoot then
		for _, d in m:GetDescendants() do if d:IsA("BasePart") then partsN += 1 end end
	end
end
end

-- Final movers: attach fans to real placed housings/towers, tag LZUSpin/LZUFloat, install DistrictLife.
do
	local ctx = _G.__LZU
	assert(ctx, "Builder context missing")
	local world = ctx.world
	local pi = math.pi
	-- Remove any stray prototype movers near origin.
	local dm = world.Festival:FindFirstChild("DistrictMovers")
	if dm then
		for _, folder in dm:GetChildren() do
			for _, m in folder:GetChildren() do
				if m:IsA("Model") and (m:GetAttribute("Spin") or m:GetAttribute("Float")) then
					local p = m:GetPivot().Position
					if math.abs(p.X) < 25 and p.Z > -50 and p.Z < 50 then m:Destroy() end
				end
			end
		end
	end
	ctx.rebuildIndex()
	local moversRoot = world.Festival:WaitForChild("DistrictMovers")
	local z2Folder = moversRoot:FindFirstChild("Movers_Z2")
	if z2Folder then
		for _, p in world.LZU_CoolantRim:GetDescendants() do
			if p:IsA("BasePart") and p.Name == "TowerLip" then
				local pos = p.Position + Vector3.new(0, 2.3, 0)
				if ctx.clearBounds(pos.X - 3.6, pos.X + 3.6, pos.Y - 1.2, pos.Y + 1.2, pos.Z - 3.6, pos.Z + 3.6, 0.2) then
					ctx.spinFan(z2Folder, "CoolTowerFanLive", CFrame.new(pos) * CFrame.Angles(-pi / 2, 0, 0), 3.4, 2.8, {hub = "FF9E2C", blade = "E8FBFF", glow = "5CF5FF"})
					ctx.addBlocker(pos.X - 3.8, pos.X + 3.8, pos.Y - 1.2, pos.Y + 1.2, pos.Z - 3.8, pos.Z + 3.8)
				end
			end
		end
	end
	local z4Folder = moversRoot:FindFirstChild("Movers_Z4")
	if z4Folder then
		for _, p in world.LZU_LaserBus:GetDescendants() do
			if p:IsA("BasePart") and p.Name == "FanHousing" then
				local rotorCf = p.CFrame * CFrame.new(0, 0.7, -4.3)
				local a1, a2, b1, b2, c1, c2 = ctx.computeAABB(rotorCf, Vector3.new(8.2, 8.2, 2.0))
				if ctx.clearBounds(a1, a2, b1, b2, c1, c2, 0.2) then
					ctx.spinFan(z4Folder, "LaserStationRotor", rotorCf, 4.0, 3.2, {hub = "FF4735", blade = "FFB525", glow = "FFF3B0"})
					ctx.addBlocker(a1, a2, b1, b2, c1, c2)
				end
			end
		end
	end
	-- Tag movers for DistrictLife and clear Spin/Float so CircuitLife does not also move them.
	for _, m in moversRoot:GetDescendants() do
		if m:IsA("Model") then
			local sp, fl = m:GetAttribute("Spin"), m:GetAttribute("Float")
			if sp ~= nil then m:SetAttribute("LZUSpin", sp) m:SetAttribute("Spin", nil) end
			if fl ~= nil then m:SetAttribute("LZUFloat", fl) m:SetAttribute("Float", nil) end
		end
	end
	-- Install DistrictLife LocalScript.
	local dlSrc = [===[-- Cosmetic motion for late-zone movers (fans, gears, hover crystals, balloons, sky islands).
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
]===]
	local sps = game.StarterPlayer.StarterPlayerScripts
	local ls = sps:FindFirstChild("DistrictLife")
	if not ls then
		ls = Instance.new("LocalScript")
		ls.Name = "DistrictLife"
		ls.Parent = sps
	end
	ls.Source = dlSrc
	-- Strip rollback attributes so clients do not replicate them.
	for _, q in world:GetDescendants() do
		if q:GetAttribute("PreLZUColor") ~= nil then q:SetAttribute("PreLZUColor", nil) end
	end
	ctx.fixCoplanar()
	ctx.rebuildIndex()
	game:GetService("Selection"):Set({})
	_G.__LZU = nil
end

local finalParts = 0
for _, d in workspace.NeuroGarden:GetDescendants() do
	if d:IsA("BasePart") then finalParts += 1 end
end
return string.format("LateZonesUpgrade applied: NeuroGarden parts=%d (saved in Studio, run Play to test)", finalParts)
