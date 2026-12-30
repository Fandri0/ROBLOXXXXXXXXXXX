-- One set of effects for the whole chase. The camera sees only a few
-- samples of a fast Trail, so draw the two curved ribbons with Beams.
local themes=require(script.Parent.ZoneArt).themes
local foley=require(script.Parent.GardenSFX)
local V,F,A,C=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromHex
local sin,pi=math.sin,math.pi
local white=C("FFFDF0")
local function smooth(t)
	t=math.clamp(t,0,1)
	return t*t*(3-2*t)
end

local function pixel(parent,name)
	local p=Instance.new("Part")
	p.Name=name
	p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery=true,false,false,false
	p.CastShadow=false
	p.Material=Enum.Material.Neon
	p.Size=V(.4,.4,.4)
	p.Transparency=1
	p.Parent=parent
	return p
end

local function strip(root,name)
	local a,b=Instance.new("Attachment"),Instance.new("Attachment")
	a.Parent,b.Parent=root,root
	local beam=Instance.new("Beam")
	beam.Name=name
	beam.Attachment0,beam.Attachment1=a,b
	beam.Segments=18
	beam.FaceCamera=true
	beam.LightInfluence,beam.LightEmission=0,.28
	beam.Width0,beam.Width1=0,0
	beam.Parent=root
	return beam
end

-- Four tapered arcs, each led by a loose square of light.
local function wave(root)
	local arcs={}
	for i=1,4 do
		local beam=strip(root,"Shockwave")
		local spark=pixel(root,"Fragment")
		arcs[i]={beam=beam,spark=spark,turn=A(0,0,i*pi/2)}
	end
	local visible=false
	return function(frame,t,theme)
		if t>=1 and not visible then return end
		local radius=2+12*t
		local strength=sin(pi*t)
		local rotation=A(0,0,.86*t)
		for i,arc in arcs do
			local beam,spark=arc.beam,arc.spark
			if not visible then
				local color=C(if i%2==0 then theme.accent else theme.secondary)
				beam.Color=ColorSequence.new(color,white)
				spark.Color=color
			end
			local start=rotation*arc.turn
			beam.Attachment0.CFrame=start*F(radius,0,0)*A(0,0,pi/2)
			beam.Attachment1.CFrame=start*A(0,0,1.31)*F(radius,0,0)*A(0,0,pi/2)
			beam.CurveSize0,beam.CurveSize1=.45*radius,.45*radius
			beam.Width0=.39*strength
			spark.CFrame=frame*start*F(radius+2*t,0,0)*A(0,0,pi/4+3*t)
			spark.Transparency=1-strength
		end
		visible=t<1
	end
end

-- The final district has a rainbow runway. Carry its colours out along
-- the ribbons, starting on opposite ends of the spectrum.
local function ribbonColor(theme,tint,side)
	if theme.name~="SpectrumWheel" then
		return ColorSequence.new(tint:Lerp(white,.16),tint:Lerp(C(theme.shade),.23))
	end
	local key=ColorSequenceKeypoint.new
	return ColorSequence.new({
		key(0,tint),key(.22,C(if side==1 then "FF7760" else "9267FF")),
		key(.46,C(if side==1 then "FF55E1" else "46B6FF")),key(.72,C("51FFE9")),key(1,white),
	})
end

local function comet(root,side)
	local beam=strip(root,"Ribbon")
	beam.CurveSize0,beam.CurveSize1=3.5,4.2
	beam.LightEmission=.12
	local key=NumberSequenceKeypoint.new
	beam.Transparency=NumberSequence.new({key(0,.02),key(.44,.16),key(1,1)})
	local gem=pixel(root,"Comet")
	local core=pixel(root,"Gleam")
	core.Color=white
	local last
	return function(frame,turn,radius,strength,boost,theme)
		if last~=theme then
			last=theme
			local tint=C(if side==1 then theme.accent else theme.secondary)
			gem.Color=tint
			beam.Color=ribbonColor(theme,tint,side)
		end
		local head=turn*F(side*radius,0,0)
		beam.Attachment0.Position=head.Position
		beam.Attachment0.Axis=turn:VectorToWorldSpace(V(side,-.25*side,1.5).Unit)
		beam.Attachment1.Position=turn*V(side*(radius+1),-side*(3+3*boost),8)
		beam.Attachment1.Axis=turn:VectorToWorldSpace(V(-.35*side,-side,1).Unit)
		beam.Width0=(.49+.32*boost)*strength
		gem.CFrame=frame*head*A(0,0,pi/4)
		core.CFrame=gem.CFrame
		gem.Size=V(.55,.55,.18)*(1+.45*boost)
		core.Size=gem.Size*V(.55,.55,1.2)
		gem.Transparency,core.Transparency=1-strength,1-strength
	end
end

-- Use the same quiet air sample as the wind-up. The whole audio graph
-- belongs to the wake so a skip cuts the loop as well as the visuals.
local function airflow(root)
	local wind=Instance.new("AudioPlayer")
	wind.Name="Slipstream"
	wind.Asset="rbxasset://sounds/action_falling.ogg"
	wind.Looping=true
	wind.Volume=0
	wind.Parent=root
	local output=Instance.new("AudioDeviceOutput")
	output.Parent=root
	local wire=Instance.new("Wire")
	wire.SourceInstance,wire.TargetInstance=wind,output
	wire.Parent=wind
	wind:Play()
	return wind
end

return function(owner,duration)
	local root=pixel(owner,"Anchor")
	local ring=wave(root)
	local left,right,wind
	if duration>3 then
		left,right=comet(root,-1),comet(root,1)
		wind=airflow(root)
	end
	local zone,hit,turns=nil,0,0
	local function update(stage,age,pos,cameraOffset)
		local remaining=duration-age
		-- Early districts can pass in 0.3 s. Only kick on a well-spaced
		-- crossing, and leave the jackpot and touchdown their own shot.
		if zone~=stage then
			zone=stage
			if age-hit>=1.65 and remaining>1.55 then
				hit=age
				turns+=1
			end
		end
		local dt=age-hit
		local boost=if turns>0 and dt<.95 then sin(pi*dt/.95)^2 else 0
		local frame=CFrame.lookAlong(pos,-cameraOffset)
		root.CFrame=frame
		local theme=themes[stage]
		ring(frame,math.min(1,dt/.61),theme)
		if left then
			local strength=smooth((age-.4)/.55)*smooth((remaining-.56)/.65)
			local sweep=if turns==0 then 0 else turns-1+smooth(dt/1.1)
			local turn=A(0,0,pi*sweep+.38*sin(2.6*age))
			local radius=1+(1.72+.32*sin(4*age)+1.4*boost)*strength
			left(frame,turn,radius,strength,boost,theme)
			right(frame,turn,radius,strength,boost,theme)
			wind.Volume=if foley.enabled() then (.8+1.6*boost)*strength else 0
			wind.PlaybackSpeed=.83+.57*boost+.12*age/duration
		end
		return boost
	end
	return update
end
