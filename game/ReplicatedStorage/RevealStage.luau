-- A camera-only set above the impact point. The wall is behind the real 3D
-- sculpture. Nothing moves the player, changes the sky or obscures a button.
local V,C=Vector3.new,Color3.fromHex
local U,D=UDim2.fromOffset,UDim2.fromScale
local white,night=C("FFFFFF"),C("04041A")
local function panel(root,name,x,y,w,h,color,alpha)
	local node=Instance.new("Frame")
	node.Name=name
	node.AnchorPoint=Vector2.new(.5,.5)
	node.Size=U(w,h)
	node.Position=D(x,y)
	node.BackgroundColor3=color
	node.BackgroundTransparency=alpha or 0
	node.BorderSizePixel=0
	node.Parent=root
	return node
end
local function sky(wall,p)
	-- This texture is cached by SurfaceGui. All moving lights are outside it.
	local sky=Instance.new("SurfaceGui")
	sky.Name="Nebula"
	sky.Face=Enum.NormalId.Back
	sky.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize
	sky.CanvasSize=Vector2.new(1536,896)
	sky.AlwaysOnTop=false
	sky.LightInfluence=0
	sky.Brightness=1.05
	sky.Parent=wall
	local root=panel(sky,"Night",.5,.5,1536,896,white)
	local gradient=Instance.new("UIGradient")
	local k=ColorSequenceKeypoint.new
	local shade=p.ink:Lerp(night,.63)
	gradient.Rotation=90
	gradient.Color=ColorSequence.new({
		k(0,night),k(.24,shade:Lerp(night,.4)),k(.48,p.ink:Lerp(night,.18)),
		k(.57,shade),k(.76,C("090922")),k(1,night),
	})
	gradient.Parent=root
	local m=NumberSequenceKeypoint.new
	local fade=NumberSequence.new({m(0,1),m(.19,.62),m(.49,0),m(.81,.62),m(1,1)})
	-- Soft elongated light behind the silhouette. No texture download.
	for i=1,3 do
		local haze=panel(root,"Aurora",.5,.49,1050,320/i,p.beam,.89+i*.018)
		local ramp=Instance.new("UIGradient")
		ramp.Rotation=90 ramp.Transparency=fade ramp.Parent=haze
	end
	for _,s in {-1,1} do
		local edge=panel(root,"DeepSpace",.5+.25*s,.5,770,896,night)
		local fall=Instance.new("UIGradient")
		fall.Rotation=s==1 and 0 or 180
		fall.Transparency=NumberSequence.new({m(0,1),m(.35,.68),m(.8,.04),m(1,0)})
		fall.Parent=edge
	end
	-- Deterministic field. Replays never affect the random stream for the game.
	for i=1,84 do
		local x=.11+.78*((i*.61803399)%1)
		local y=.115+.77*((i*.43133+i*i*.137)%1)
		local d=if i%8==0 then 4 elseif i%3==0 then 2 else 1.5
		local tint=if i%4==0 then p.accent elseif i%2==0 then p.ice else white
		local dot=panel(root,"Star",x,y,d,d,tint,.13+i%5*.115)
		dot.Rotation=i%2==0 and 45 or 0
		if i%8==0 then
			for j=1,2 do
				local spark=panel(dot,"Flare",.5,.5,j==1 and 16 or 24,1.8,tint,.13)
				spark.Rotation=j*90-45
				local grad=Instance.new("UIGradient") grad.Transparency=fade grad.Parent=spark
			end
		end
	end
end

local function anchor(root,name,pos,size,color)
	local part=Instance.new("Part")
	part.Name=name
	part.Anchored=true
	part.CanCollide=false part.CanTouch=false part.CanQuery=false part.CastShadow=false
	part.Material=Enum.Material.SmoothPlastic
	part.Size=size
	part.Position=pos
	part.Color=color or night
	part.Transparency=color and 0 or 1
	part.Parent=root
	return part
end
local function dust(root,center,p,k)
	local min=NumberSequenceKeypoint.new
	local source=anchor(root,"Drift",center-V(0,5.25,4.2)*k,V(20,.04,5)*k)
	local sparks=Instance.new("ParticleEmitter")
	sparks.Name="Cinders"
	sparks.Texture="rbxasset://textures/particles/sparkles_main.dds"
	sparks.Color=ColorSequence.new(p.accent,p.ice)
	sparks.LightInfluence=0 sparks.LightEmission=.65
	sparks.SpreadAngle=Vector2.new(18,9)
	sparks.Rate=6+3*p.level
	sparks.Lifetime=NumberRange.new(2.5,4.4)
	sparks.Speed=NumberRange.new(1.7*k,3.8*k)
	sparks.Size=NumberSequence.new({min(0,.035*k),min(.32,.33*k),min(.58,.13*k),min(.77,.21*k),min(1,0)})
	sparks.Transparency=NumberSequence.new({min(0,1),min(.21,.32),min(.87,.41),min(1,1)})
	sparks.RotSpeed=NumberRange.new(-95,95)
	sparks.Parent=source
	local cloud=anchor(root,"Mist",center-V(0,0,9)*k,V(10,3,.1)*k)
	local smoke=Instance.new("ParticleEmitter")
	smoke.Texture="rbxasset://textures/particles/smoke_main.dds"
	smoke.Rate=2.2 smoke.Lifetime=NumberRange.new(2.8,4)
	smoke.Speed=NumberRange.new(.2*k,.56*k)
	smoke.Color=ColorSequence.new(p.beam,p.accent)
	smoke.LightInfluence=0 smoke.LightEmission=.67
	smoke.Size=NumberSequence.new(5*k,16*k)
	smoke.Rotation=NumberRange.new(-180,180)
	smoke.RotSpeed=NumberRange.new(-17,17)
	smoke.Transparency=NumberSequence.new({min(0,1),min(.4,.83),min(1,1)})
	smoke.Parent=cloud
	smoke:Emit(4)
end

return function(folder,center,p,still)
	local root=Instance.new("Folder")
	root.Name="RevealSpace"
	root:SetAttribute("Form",p.form)
	root:SetAttribute("ReducedMotion",still==true)
	local k=p.canvas or p.scale
	local wall=anchor(root,"Backdrop",center-V(0,0,18)*k,V(90,52.5,.12)*k,night)
	anchor(root,"Mask",center-V(0,0,19)*k,V(360,200,.1)*k,night)
	sky(wall,p)
	local key=anchor(root,"Key",center+V(1.78,2.4,3.6)*k,V(.1,.1,.1))
	local lamp=Instance.new("PointLight")
	lamp.Color=p.ice:Lerp(white,.72)
	lamp.Range=math.min(28,11*k) lamp.Brightness=.93
	lamp.Parent=key
	if not still then dust(root,center,p,k) end
	root.Parent=folder
	return root
end
