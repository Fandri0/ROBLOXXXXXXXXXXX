-- Appearance only. The authoritative garden, gate, PC, plot bounds, placement
-- raycasts and collision surfaces are unchanged. Preview and world share props.
local C=require(script.Parent.ClubCatalog)
local F,A,V,H=CFrame.new,CFrame.Angles,Vector3.new,Color3.fromHex
local sin,cos,pi=math.sin,math.cos,math.pi
local Design={}
local function block(parent,name,color,at,size,glow,shape)
	local part=Instance.new("Part")
	part.Name=name
	part.Anchored=true
	part.CanCollide=false
	part.CanTouch=false
	part.CanQuery=false
	part.CastShadow=false
	part.TopSurface=Enum.SurfaceType.Smooth
	part.BottomSurface=Enum.SurfaceType.Smooth
	part.Material=if glow then Enum.Material.Neon else Enum.Material.SmoothPlastic
	if shape then part.Shape=shape end
	part.Color=H(color)
	part.Size=size
	part.CFrame=at
	part.Parent=parent
	return part
end
local function orb(root,hex,at,d,glow)
	return block(root,"Orb",hex,at,V(d,d,d),glow,Enum.PartType.Ball)
end
local function disk(root,hex,at,width,depth,glow)
	return block(root,"Tier",hex,at*A(0,0,pi/2),V(depth,width,width),glow,Enum.PartType.Cylinder)
end
local function line(root,color,a,b,width,glow)
	local mid=(a+b)*.5
	return block(root,"Inlay",color,CFrame.lookAt(mid,b),V(width,width,(a-b).Magnitude+.035),glow)
end
local function jewel(root,color,at,d,glow)
	return block(root,"Crystal",color,at*A(0,pi/4,pi/4),V(d,d,d),glow)
end
local function loop(root,hex,at,r,w,glow,count)
	local n=count or 14
	for i=1,n do
		local t=i*2*pi/n
		block(root,"Orbit",hex,at*A(0,t,0)*F(0,0,r),V(2*r*math.tan(pi/n)+.02,w,w),glow)
	end
end

local function tree(parent,cf,palette)
	local root=Instance.new("Model") root.Name="GlowTree" root.Parent=parent
	disk(root,"203651",cf*F(0,.35,0),6.6,.7)
	disk(root,palette.light,cf*F(0,.76,0),6.3,.16,true)
	disk(root,"563B68",cf*F(0,1.14,0),5.65,.6)
	local trunk="673948"
	local node=cf*F(0,6.8,0)
	block(root,"Stem",trunk,cf*F(0,4,.02)*A(.09,0,-.08),V(1.7,6.3,1.5))
	for i=0,5 do
		local a=i*pi/3
		local endAt=node*F(cos(a)*3.76,1.6+i%3*1.14,sin(a)*3.76)
		line(root,trunk,(node*F(0,-2.1,0)).Position,endAt.Position,.87)
		local canopy=block(root,"Blossom",palette.bloom[(i%2)+1],endAt*A(0,a*.6,.08),V(5.3,3.8,5.3))
		canopy.TopSurface=Enum.SurfaceType.Studs
		block(root,"Blossom",palette.bloom[2],endAt*F(.3,2,0)*A(0,a*.6,0),V(4.3,1.6,4.2))
		local lantern=endAt*F(cos(a),-2.9,sin(a))
		block(root,"Ribbon","FFDF99",lantern*F(0,1,0),V(.085,2,.085))
		jewel(root,palette.light,lantern,.83,true)
	end
	block(root,"Blossom",palette.bloom[1],node*F(0,6,0),V(6.6,4.2,6.6)).TopSurface=Enum.SurfaceType.Studs
	block(root,"Blossom",palette.bloom[2],node*F(0,8.35,0),V(4.9,1.8,4.9))
	jewel(root,"FFF6AB",node*F(0,10.48,0),1.42,true)
end
local function fountain(parent,cf,palette)
	local root=Instance.new("Model") root.Name="Fountain" root.Parent=parent
	for _,v in {{"354268",.31,9.3,.62},{"D3EBFF",.86,8.81,.65},{"4FADD1",1.3,8.96,.28},
		{"59EEFF",1.46,8.11,.22,true},{"6593D4",2.3,2,2},{"FFF8D6",3.1,3.9,.52},
		{palette.light,3.47,4.37,.32,true},{"41CBF2",4.25,1.45,1.5},{"FFFEDD",5.04,2.63,.37},
		{"5BEAFF",5.39,2.81,.31,true}} do
		disk(root,v[1],cf*F(0,v[2],0),v[3],v[4],v[5])
	end
	local drops={}
	for j=0,5 do
		local at=cf*A(0,pi*j/3,0)
		for k=1,5 do
			local function pos(t) return (at*F(0,5.47+5.22*t-9.075*t*t,.63+t*2.9)).Position end
			local spray=line(root,"74F8FF",pos((k-1)/5),pos(k/5),.195,true)
			spray.Transparency=.13
		end
		orb(root,"F3FFFF",at*F(0,1.64,3.6),.54,true)
		local d=orb(root,"BAFFFF",at*F(0,6.2,1.4),.27,true)
		table.insert(drops,{part=d,base=at})
	end
	jewel(root,palette.light,cf*F(0,7.23,0),1.54,true)
	return function(t)
		for i,item in drops do
			local k=(t*.76+i/6)%1
			item.part.CFrame=item.base*F(0,5.89+5.22*k-9.6*k*k,.63+k*2.9)
		end
	end
end
local function planet(parent,cf,palette)
	local root=Instance.new("Model") root.Name="HoloPlanet" root.Parent=parent
	disk(root,"1C2145",cf*F(0,.38,0),7.5,.76)
	disk(root,palette.light,cf*F(0,.85,0),6.86,.24,true)
	disk(root,"463473",cf*F(0,1.16,0),6.46,.44)
	disk(root,"68DDFF",cf*F(0,1.51,0),4.6,.28,true)
	for j=-1,1 do
		local pillar=block(root,"Projection","64E2FF",cf*F(1.07*j,4.6,0),V(.21,6,.22),true)
		pillar.Transparency=.55
	end
	local globe=Instance.new("Model") globe.Name="Globe" globe.Parent=root
	local base=cf*F(0,9.5,0)
	globe.WorldPivot=base
	orb(globe,"584CDA",base,7.9)
	loop(globe,"B887FF",base*A(0,0,.4),3.88,.5,false)
	loop(globe,"6BFAED",base*A(.12,.07,-.38),6.36,.3,true,18)
	loop(globe,palette.light,base*A(.12,.07,-.38),5.67,.24,true)
	for i=0,7 do
		local a=pi*i/4
		local at=base*A(0,a,0)
		orb(globe,"8AFFFF",at*F(0,math.sin(a*3)*1.56,3.82),.57,true)
	end
	orb(globe,"FFE978",base*F(5.3,3.1,0),1.6,true)
	orb(globe,"FF8CBE",base*F(-4.3,-3.3,1),1.04,true)
	local satellite=orb(root,"F2FFFE",base*F(0,0,6.4),.84,true)
	return function(t)
		globe:PivotTo(base*F(0,.48*sin(t*1.65),0)*A(0,t*.43,0))
		satellite.CFrame=globe:GetPivot()*A(.12,0,-.38)*F(6.4*sin(t*1.2),0,6.4*cos(t*1.2))
	end
end

-- The workbench thumbnails use the same geometry as the garden itself.
local props={tree,fountain,planet}
function Design.decorPreview(parent,index,floor)
	props[index](parent,CFrame.identity,C.themes[floor])
end

local function text(surface,content,hex,y,h)
	local label=Instance.new("TextLabel")
	label.Name="Inscription"
	label.BackgroundTransparency=1
	label.Position=UDim2.fromScale(.03,y)
	label.Size=UDim2.fromScale(.94,h)
	label.TextScaled=true
	label.RichText=false
	label.Font=Enum.Font.GothamBlack
	label.TextColor3=H(hex)
	label.Text=content
	label.Parent=surface
end

local function sign(root,at,style,name,title,hearts)
	if style==#C.signs then return end
	local tone=C.signs[style].color
	for _,side in {-1,1} do
		block(root,"Stand","17264B",at*F(4.05*side,2.35,0),V(.78,4.7,.74))
		block(root,"Strip",tone,at*F(4.05*side,2.19,.401),V(.21,3.56,.078),true)
		block(root,"Foot","394E70",at*F(4.05*side,.36,0),V(1.4,.72,1.15))
	end
	local panel=at*F(0,5.04,0)
	block(root,"Glow",tone,panel,V(10.23,4.83,.72),true)
	local plaque=block(root,"Nameplate","0F1533",panel*F(0,0,.09),V(9.93,4.53,.81))
	for _,side in {-1,1} do
		jewel(root,tone,panel*F(5.12*side,0,.02),.62,true)
	end
	if not name then
		block(root,"Line",tone,panel*F(0,.18,.565),V(8.42,.63,.1),true)
		block(root,"Line","DDEFFF",panel*F(0,-.91,.56),V(7,.35,.1),true)
		return
	end
	local surface=Instance.new("SurfaceGui")
	surface.Face=Enum.NormalId.Back
	surface.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize
	surface.CanvasSize=Vector2.new(500,225)
	surface.LightInfluence=0
	surface.MaxDistance=117
	surface.Parent=plaque
	text(surface,"@"..name,tone,.048,.52)
	text(surface,string.upper(title).."    "..hearts.." ♥","FFFFFF",.62,.29)
end

local function addDecor(model,cf,s,owner,small)
	local palette=C.themes[s.floor]
	local rail=C.themes[s.fence]
	local frames={}
	local x=small and 14.5 or 16.8
	local z=small and -9.5 or -28.98
	if C.has(s.show,1) then tree(model,cf*F(-x,0,z),palette) end
	if C.has(s.show,2) then table.insert(frames,fountain(model,cf*F(0,0,z),palette)) end
	if C.has(s.show,3) then table.insert(frames,planet(model,cf*F(x,0,z),palette)) end
	if not small then
		sign(model,cf*F(-12.15,0,34.4),s.sign,owner.username,owner.title,owner.hearts)
		if s.fence>1 then
			for i=-3,3 do
				for _,side in {-1,1} do
					local post=cf*F(39*side,3.55,i*10)
					local at=if s.fence==2 then post*A(0,0,pi/4) else post
					block(model,"Lantern",rail.light,at,V(1.09,1.19,1.09),true)
					block(model,"Cap",rail.rail[1],post*F(0,.82,0)*A(0,pi/4,0),V(1.64,.34,1.64))
				end
			end
			for _,side in {-1,1} do
				if s.fence==4 then
					for i=1,3 do
						local h=2+i*.73
						block(model,"GateFin",rail.rail[2],cf*F((6+i*.63)*side,3+h/2,34),V(.42,h,.87))
						block(model,"Spark",rail.light,cf*F((6+i*.63)*side,3+h,34),V(.45,.47,.91),true)
					end
				else
					jewel(model,rail.light,cf*F(6*side,7.36,34),1,true)
				end
			end
		end
	else
		sign(model,cf*F(-12,0,15.6),s.sign)
	end
	return function(t)
		for _,step in frames do step(t) end
	end
end

-- Cache colors and materials to restore the untouched island on release,
-- even when an existing garden is assigned to another player.
local function recolor(cache,part,tone,material)
	cache[part]={color=part.Color,material=part.Material}
	part.Color=H(tone)
	if material then part.Material=material end
end
function Design.mount(g,s,owner)
	local original={}
	local cf=g:GetPivot()
	local offsets={}
	if s.show~=0 then
		for _,part in {g.Yard:FindFirstChild("Owner"),g.Yard:FindFirstChild("Rate")} do
			local label=part and part:FindFirstChild("Print")
			if label then
				offsets[label]=label.StudsOffsetWorldSpace
				label.StudsOffsetWorldSpace+=V(0,4.7,0)
			end
		end
	end
	local a,b=C.themes[s.floor],C.themes[s.fence]
	for _,part in g.Yard:GetDescendants() do
		if not part:IsA("BasePart") then continue end
		local key=part.Name
		local pos=cf:PointToObjectSpace(part.Position)
		if key=="Grass" then
			-- Use the same palette as the workbench, including Meadow.
			-- The default grass keeps its studded surface and material.
			local cell=(math.round((pos.X+35)/10)+math.round(pos.Z/10))%2+1
			recolor(original,part,a.floor[cell],if s.floor>1 then Enum.Material.SmoothPlastic else nil)
		elseif s.floor>1 and (key=="Bush" or key=="Crown" and pos.Z<0 or key=="Leaves" or key=="Branch") then
			recolor(original,part,a.bloom[(math.floor(pos.Y*2)%2)+1])
		elseif s.floor>1 and key=="Petals" then
			recolor(original,part,a.light)
		elseif s.fence>1 then
			if key=="Fence" or key=="Rail" then
				local stripe=part.Size.Y<.87
				recolor(original,part,stripe and b.rail[3] or b.rail[2],if stripe and s.fence==4 then Enum.Material.Neon else Enum.Material.SmoothPlastic)
			elseif key=="Post" or key=="Gate" or key=="Roof" or key=="Pedestal" or key=="Eave" or key=="Support" then
				recolor(original,part,b.rail[1])
			elseif key=="Light" or key=="Pin" or key=="Knob" then
				recolor(original,part,b.light)
			elseif key=="Board" or key=="Price" or key=="Upgrade" or key=="TurfCap" then
				recolor(original,part,b.rail[2])
			end
		end
	end
	local model=Instance.new("Model")
	model.Name="GardenFinishes"
	local step=addDecor(model,cf,s,owner,false)
	model.Parent=g
	return {
		step=step,
		remove=function()
			model:Destroy()
			for label,offset in offsets do if label.Parent then label.StudsOffsetWorldSpace=offset end end
			for part,v in original do
				if part.Parent then part.Color=v.color part.Material=v.material end
			end
			table.clear(original)
		end,
	}
end

-- A small diorama for the workbench, with the same materials, entrance
-- and props as the full plot. It does not clone any player's possession.
function Design.preview(s)
	local model=Instance.new("Model")
	model.Name="MiniGarden"
	local a,b=C.themes[s.floor],C.themes[s.fence]
	block(model,"Island","222D54",F(0,-2.16,0),V(48,3.5,35))
	block(model,"Rim",b.light,F(0,-.96,0),V(48.2,.33,35.17),true)
	for i=0,5 do for j=0,4 do
		local tile=block(model,"Grass",a.floor[(i+j)%2+1],F((i-2.5)*8,-.25,(j-2)*7),V(7.99,.5,6.99))
		if s.floor==1 then tile.TopSurface=Enum.SurfaceType.Studs end
	end end
	local function rail(at,length)
		block(model,"Fence",b.rail[2],at*F(0,1.3,0),V(length,1.57,.67))
		block(model,"Rim",b.rail[3],at*F(0,2.4,0),V(length,.5,.75),s.fence==4)
		for i=0,math.max(1,math.floor(length/9)) do
			local post=at*F(-length/2+i*length/math.max(1,math.floor(length/9)),0,0)
			block(model,"Post",b.rail[1],post*F(0,1.68,0),V(1.2,3.4,1.2))
			jewel(model,b.light,post*F(0,3.75,0),.78,true)
		end
	end
	rail(F(0,0,-16),46)
	for _,sides in {-1,1} do
		rail(F(23*sides,0,0)*A(0,pi/2,0),32)
		rail(F(13.85*sides,0,16),18)
		for i=0,2 do
			local x=(19+i*1.1)*sides
			local y=1.5+i%2
			block(model,"Hedge",a.bloom[1+i%2],F(x,1,11-i*2.7),V(3.9,y+1,3.8))
			orb(model,a.light,F(x,y+1.05,11-i*2.7),.97,true)
		end
	end
	local step=addDecor(model,CFrame.identity,s,nil,true)
	return model,step
end
return table.freeze(Design)
