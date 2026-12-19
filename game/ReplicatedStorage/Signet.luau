-- Display vector contours directly in a Roblox GUI. The color stops of each
-- horizontal strip follow the intersections with the original 100x100 paths.
local C=Color3.fromHex
local V=Vector2.new
local S=UDim2.fromScale
local function contours(def)
	local result={}
	for _,shape in def do
		local points={}
		for j=2,#shape,2 do
			local a=shape[j]
			if type(a)=="table" then
				local start=points[#points]
				local control1,control2,last=V(a[1],a[2]),V(a[3],a[4]),V(a[5],a[6])
				for k=1,14 do
					local t=k/14 local u=1-t
					table.insert(points,start*u^3+control1*(3*t*u*u)+control2*(3*t*t*u)+last*t^3)
				end
			else table.insert(points,V(a,shape[j+1])) end
		end
		table.insert(result,{C(shape[1]),points})
	end
	return result
end
local function paint(line,x,z,c)
	local j=1
	while j<=#line and line[j][1]<x do j+=1 end
	local old=line[j-1][2]
	while j<=#line and line[j][1]<=z do
		old=line[j][2]
		table.remove(line,j)
	end
	table.insert(line,j,{x,c})
	table.insert(line,j+1,{z,old})
end
local function strip(root,y,res,line)
	if #line<2 then return end
	local colors,alpha={},{}
	local function key(t,c,a)
		table.insert(colors,ColorSequenceKeypoint.new(t,c))
		table.insert(alpha,NumberSequenceKeypoint.new(t,a))
	end
	local lo=0
	local function commit(hi)
		local frame=Instance.new("Frame")
		frame.BackgroundColor3=Color3.new(1,1,1) frame.BorderSizePixel=0
		frame.Position=S(lo,y/res) frame.Size=S(hi-lo,1/res)
		local stretch=1/(hi-lo)
		for j,n in colors do
			local t=j==1 and 0 or j==#colors and 1 or (n.Time-lo)*stretch
			colors[j]=ColorSequenceKeypoint.new(t,n.Value)
			alpha[j]=NumberSequenceKeypoint.new(t,alpha[j].Value)
		end
		local g=Instance.new("UIGradient")
		g.Color=ColorSequence.new(colors) g.Transparency=NumberSequence.new(alpha)
		g.Parent=frame frame.Parent=root
		lo=hi table.clear(colors) table.clear(alpha)
	end
	local color=line[2][2]
	key(0,color,1)
	for j=2,#line do
		local p=line[j]
		local t=p[1]*.01
		local gap=math.min(.48/res,(t-line[j-1][1]*.01)*.47,((line[j+1] and line[j+1][1]*.01 or 1)-t)*.47)
		local a,b=line[j-1][2],p[2]
		if gap>0.00001 then
			key(t-gap,a or b or color,a and 0 or 1)
			key(t+gap,b or a or color,b and 0 or 1)
			if #colors>=17 and j<#line then
				local cut=(t+line[j+1][1]*.01)*.5
				key(cut,b or color,b and 0 or 1)
				commit(cut)
				key(cut,b or color,b and 0 or 1)
			end
		end
	end
	key(1,colors[#colors].Value,1)
	commit(1)
end
return function(parent,def,x,y,w,h)
	local root=Instance.new("Frame")
	root.Name="Symbol" root.BackgroundTransparency=1
	root.Position=UDim2.fromOffset(x,y) root.Size=UDim2.fromOffset(w,h)
	root.Parent=parent
	local paths=contours(def)
	local built=0
	local function build()
		if not root.Parent then return end
		local res=math.clamp(math.round(root.AbsoluteSize.Y),28,w<50 and 45 or 74)
		if math.abs(res-built)<5 then return end
		built=res
		root:ClearAllChildren()
		for i=0,res-1 do
			local level=(i+.5)*100/res
			local line={{0,false}}
			for _,layer in paths do
				local points=layer[2]
				local a=points[#points]
				local hits={}
				for _,b in points do
					if (a.Y>level)~=(b.Y>level) then
						table.insert(hits,math.clamp(a.X+(b.X-a.X)*(level-a.Y)/(b.Y-a.Y),.03,99.97))
					end
					a=b
				end
				table.sort(hits)
				for k=1,#hits,2 do
					if hits[k+1]-hits[k]>.02 then paint(line,hits[k],hits[k+1],layer[1]) end
				end
			end
			strip(root,i,res,line)
		end
	end
	local pending=false
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if pending then return end
		pending=true task.delay(.14,function() pending=false build() end)
	end)
	task.defer(build)
	return true
end
