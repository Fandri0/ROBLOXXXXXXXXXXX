-- Small library of solid dies shared by every rig. The place ships with these
-- under this module. A scripts-only checkout can rebuild them once on require.
local geometry = game:GetService("GeometryService")
local V, F = Vector3.new, CFrame.new
local opts = {CollisionFidelity=Enum.CollisionFidelity.Box, RenderFidelity=Enum.RenderFidelity.Precise}
local shapes = {}

-- Cut a 4-stud blank with the planes n·p <= h in normalized [-1,1] space.
-- This keeps the cuts accurate even for details later scaled down to a pixel.
local function solid(name, planes, notches)
	local baked = script:FindFirstChild(name)
	if baked then
		shapes[name] = baked
		return
	end
	local blank = Instance.new("Part")
	blank.Size = V(4,4,4)
	local cuts = {}
	for _,plane in planes do
		local x,y,z,h = table.unpack(plane)
		local n = V(x,y,z)
		local p = n.Unit*(2*h/n.Magnitude+6)
		local part = Instance.new("Part")
		part.Size = V(12,12,12)
		part.CFrame = CFrame.lookAlong(p,n,if math.abs(n.Unit.Y)>.99 then Vector3.xAxis else Vector3.yAxis)
		table.insert(cuts,part)
	end
	local shape = geometry:SubtractAsync(blank,cuts,opts)[1]
	blank:Destroy()
	for _,part in cuts do part:Destroy() end
	if notches then
		local tools = {}
		for _,cut in notches do
			local x,y,angle = table.unpack(cut)
			-- The inside corner of each cutter forms a notch in the trailing edge.
			local part = Instance.new("Part")
			part.Size = V(6,6,6)
			part.CFrame = F(2*x,2*y,0)*CFrame.Angles(0,0,angle)*F(3,-3,0)
			table.insert(tools,part)
		end
		local trimmed = geometry:SubtractAsync(shape,tools,opts)[1]
		shape:Destroy()
		for _,part in tools do part:Destroy() end
		shape = trimmed
	end
	shape.Name, shape.UsePartColor = name, true
	shape.Anchored, shape.CanCollide, shape.CanQuery, shape.CanTouch = true, false, false, false
	shape.CastShadow = false
	shapes[name] = shape
end

local signs = {-1,1}
local function bevel(name,cut)
	local planes = {}
	for _,i in signs do
		for _,j in signs do
			table.insert(planes,{i,j,0,2-cut})
			table.insert(planes,{0,i,j,2-cut})
			table.insert(planes,{i,0,j,2-cut})
			for _,k in signs do
				table.insert(planes,{i,j,k,3-2*cut})
			end
		end
	end
	solid(name,planes)
end
bevel("Chunk",.34)
bevel("Trim",.19)

-- Convex outline in counterclockwise order, with a second smaller rim on
-- both faces. Rotating a die by 180 degrees about Y gives its mirror image.
local function outline(name, points, rim, notches)
	local planes = {}
	for i,a in points do
		local b = points[i%#points+1]
		local x,y = b[2]-a[2], a[1]-b[1]
		local h = a[1]*x+a[2]*y
		local inset = h*rim
		table.insert(planes,{x,y,0,h})
		for _,s in signs do
			table.insert(planes,{x,y,2*inset*s,h+inset})
		end
	end
	solid(name,planes,notches)
end

outline("Hex",{{0,-1},{1,-.5},{1,.5},{0,1},{-1,.5},{-1,-.5}},.14)
outline("Jewel",{{0,-1},{1,0},{0,1},{-1,0}},.42)
outline("Leaf",{{0,-1},{.8,-.52},{1,.17},{0,1},{-1,.17},{-.8,-.52}},.31)
outline("Spike",{{-1,-1},{1,-1},{.79,-.23},{0,1},{-.79,-.23}},.41)
outline("Bud",{{-.64,-1},{.64,-1},{1,.46},{.58,1},{-.58,1},{-1,.46}},.19)
outline("Sail",{{-1,-.92},{.23,-1},{1,.35},{.23,.96},{-.22,1},{-.86,.06}},.13,
	{{.51,.19,.24},{.025,-.23,-.025}})
local star = script:FindFirstChild("Star")
if not star then
	local upright = shapes.Jewel:Clone()
	upright.Size = V(1.34,4,1)
	local cross = upright:Clone()
	cross.CFrame = upright.CFrame*CFrame.Angles(0,0,math.pi/2)
	star = geometry:UnionAsync(upright,{cross},opts)[1]
	star.Name, star.UsePartColor = "Star", true
	upright:Destroy()
	cross:Destroy()
end
shapes.Star = star

return table.freeze(shapes)
