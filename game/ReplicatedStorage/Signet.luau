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
local function scan(paths,i,res)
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
	return line
end

-- Integrate coverage across the pixel width and sample more finely for club badges.
-- Collapse constant runs into a single gradient interval, splitting at 20 keys.
local function row(root,y,n,paths,r,g,b,a,flat)
	for x=1,n do r[x],g[x],b[x],a[x]=0,0,0,0 end
	local samples=if flat then flat.samples or 8 else 3
	for sub=0,samples-1 do
		local line=scan(paths,y*samples+sub,n*samples)
		for j=2,#line-1 do
			local color=line[j][2]
			if not color then continue end
			local left,right=line[j][1]*n/100,line[j+1][1]*n/100
			for x=math.floor(left)+1,math.ceil(right) do
				local area=math.min(right,x)-math.max(left,x-1)
				a[x]+=area
				r[x]+=area*color.R
				g[x]+=area*color.G
				b[x]+=area*color.B
			end
		end
	end
	-- Dense club lists can exhaust the gradient budget. Merge solid
	-- pixel runs across adjacent rows, retaining antialiased edges.
	if flat then
		local current={}
		local x=1
		while x<=n do
			local k=a[x]
			if k<=0 then x+=1 continue end
			local stop=x+1
			while stop<=n and math.abs(a[stop]-k)<.01 and math.abs(r[stop]-r[x])<.01 and math.abs(g[stop]-g[x])<.01 and math.abs(b[stop]-b[x])<.01 do
				stop+=1
			end
			local color=Color3.fromRGB(math.round(r[x]*255/k),math.round(g[x]*255/k),math.round(b[x]*255/k))
			local opacity=math.round(k*255/samples)
			local run=flat.prev[x]
			if run and run.stop==stop and run.color==color and run.opacity==opacity then
				run.frame.Size=S((stop-x)/n,(y+1-run.y)/n)
			else
				local f=Instance.new("Frame")
				f.BorderSizePixel=0
				f.BackgroundColor3=color
				f.BackgroundTransparency=1-opacity/255
				f.Position=S((x-1)/n,y/n)
				f.Size=S((stop-x)/n,1/n)
				f.Parent=root
				run={stop=stop,color=color,opacity=opacity,y=y,frame=f}
			end
			current[x]=run
			x=stop
		end
		flat.prev=current
		return
	end
	local keys={}
	local last,opacity
	for x=1,n do
		local k=a[x]
		local c=if k>0 then Color3.fromRGB(math.round(r[x]*255/k),math.round(g[x]*255/k),math.round(b[x]*255/k)) else Color3.new()
		local alpha=math.round(k*255/samples)
		if c~=last or alpha~=opacity then
			if x>1 and keys[#keys][1]<x-1 then table.insert(keys,{x-1,last,opacity}) end
			table.insert(keys,{x,c,alpha})
			last,opacity=c,alpha
		end
	end
	if #keys==1 and opacity==0 then return end
	if keys[#keys][1]<n then table.insert(keys,{n,last,opacity}) end
	local start=1
	while start<=#keys do
		local finish=math.min(start+17,#keys)
		if finish<#keys and keys[finish+1][1]>keys[finish][1]+1 then finish-=1 end
		local lo=keys[start][1]-1
		local hi=keys[finish][1]
		local colors,alpha={},{}
		local function key(t,i)
			local p=keys[i]
			local color=p[2]
			if p[3]==0 then
				local neighbor=keys[i-1] and keys[i-1][3]>0 and keys[i-1] or keys[i+1]
				if neighbor then color=neighbor[2] end
			end
			table.insert(colors,ColorSequenceKeypoint.new(t,color))
			table.insert(alpha,NumberSequenceKeypoint.new(t,1-p[3]/255))
		end
		key(0,start)
		for i=start,finish do key((keys[i][1]-.5-lo)/(hi-lo),i) end
		key(1,finish)
		local f=Instance.new("Frame")
		f.BackgroundColor3=Color3.new(1,1,1)
		f.BorderSizePixel=0
		f.Position=S(lo/n,y/n)
		f.Size=S((hi-lo)/n,1/n)
		local gradient=Instance.new("UIGradient")
		gradient.Color=ColorSequence.new(colors)
		gradient.Transparency=NumberSequence.new(alpha)
		gradient.Parent=f
		f.Parent=root
		start=finish+1
	end
end
return function(parent,def,x,y,w,h)
	local paths=contours(def)
	local root=Instance.new("Frame")
	root.Name="Symbol" root.BackgroundTransparency=1
	root.Position=UDim2.fromOffset(x,y) root.Size=UDim2.fromOffset(w,h)
	root.Parent=parent
	local built=0
	local function build()
		if not root.Parent then return end
		local dense=root:FindFirstAncestor("Page") and root:FindFirstAncestor("Club")
		-- Match the final screen pixels after all parent UIScale transforms.
		local res=math.max(1,math.round(root.AbsoluteSize.Y))
		local flat=dense and w<=65 and {prev={}} or nil
		-- A grid of large illustrated cards exceeds Roblox's gradient budget.
		-- Use merged pixel runs for the store and cap the raster on large displays.
		if root:FindFirstAncestor("RobuxShop") then
			res=math.min(res,if w<=50 then 36 else 90)
			flat={prev={},samples=3}
		end
		if res==built then return end
		built=res
		root:ClearAllChildren()
		local r,g,b,a=table.create(res),table.create(res),table.create(res),table.create(res)
		for i=0,res-1 do
			row(root,i,res,paths,r,g,b,a,flat)
		end
	end
	local pending=false
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if pending then return end
		pending=true task.delay(.14,function() pending=false build() end)
	end)
	task.defer(build)
	return root
end
