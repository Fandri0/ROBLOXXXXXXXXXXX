-- Curved light drawn in world space. A whole orbit moves on one anchor, including
-- its four Bézier sections. Its radius and curvature only change during the hit.
local V,F,A,C=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromHex
local pi,sin,cos=math.pi,math.sin,math.cos
local white=C('FFFFFF')
local function unit(x) return math.clamp(x,0,1) end
local function out(x) return 1-(1-unit(x))^3 end
local function smooth(x) x=unit(x) return x*x*(3-2*x) end

local function attach(parent,frame)
	local point=Instance.new('Attachment')
	point.CFrame=frame point.Parent=parent
	return point
end

local function beam(name,from,to,color,fade)
	local line=Instance.new('Beam')
	line.Name=name line.FaceCamera=true line.LightInfluence=0 line.LightEmission=.68
	line.Attachment0=from line.Attachment1=to line.Color=color
	line.Transparency=fade line.Enabled=false line.Parent=from.Parent
	return line
end

local function ring(anchor,c1,c2,stretch)
	stretch=stretch or 1
	local points,arcs={},{}
	local fade=NumberSequence.new(.08,.38)
	for i=1,4 do points[i]=attach(anchor,F()) end
	for i,point in points do
		local line=beam('Orbit',point,points[i%4+1],ColorSequence.new(c1,c2),fade)
		line.Segments=10
		arcs[i]=line
	end
	local lastR,lastWidth,lastCurve
	return function(frame,r,w,curve)
		anchor.CFrame=frame
		if lastR==r and lastWidth==w and lastCurve==curve then return end
		lastR,lastWidth,lastCurve=r,w,curve
		-- Tangents point along each attachment's positive X axis. A shorter
		-- tangent changes the circle into the four corners of an aperture.
		for i,line in arcs do
			local a=i*pi/2
			points[i].CFrame=F(cos(a)*r,sin(a)*r*stretch,0)*A(0,0,a+pi/2)
			line.CurveSize0=r*curve*(i%2==0 and stretch or 1)
			line.CurveSize1=r*curve*(i%2==1 and stretch or 1)
			line.Width0=w line.Width1=w*.62 line.Enabled=w>.004
		end
	end
end

local function wings(part,base,profile,tint,ice,count)
	local plumes={}
	local scale=profile.canvas or profile.scale
	local k=NumberSequenceKeypoint.new
	local fade=NumberSequence.new({k(0,1),k(.37,.2),k(.85,.04),k(1,.27)})
	for _,side in {-1,1} do
		local root=part('Quill')
		root.CFrame=base
		for i=1,count do
			local f=(i-1)/math.max(1,count-1)
			local color=if profile.skin==5 then Color3.fromHSV(f*.78,.73,1)
				elseif i%2==0 then profile.accent else tint
			local source=attach(root,F(side*.93,-.75,-.1*i)*A(0,0,side==1 and -.48 or pi+.48))
			local tip=attach(root,F())
			local feather=beam('Feather',source,tip,ColorSequence.new(color,ice),fade)
			feather.Segments=12 feather.CurveSize0=2.2
			local edge=beam('Filament',source,tip,ColorSequence.new(color,white),NumberSequence.new(.7,.14))
			edge.Segments=10 edge.CurveSize0=2.54
			table.insert(plumes,{tip,feather,edge,side,f})
		end
	end
	local closed=false
	return function(t)
		if closed then return end
		for _,p in plumes do
			local tip,feather,edge,s,f=p[1],p[2],p[3],p[4],p[5]
			local open=out((t-.05-f*.23)/.47)
			local retract=smooth((t-1.11-f*.23)/.67)*.54
			local height=(4.12-5.78*f+.36*sin(f*pi))*(1-retract*.37)
			local reach=(8.85-3.32*f^2)*open*(1-.29*retract)
			local q=open*(1-.88*retract)
			tip.CFrame=F(V(s*reach,-.72+open*(height+.72),-.38+f*1.1)*scale)
				*A(0,0,pi/2-s*(.45+.84*f))
			feather.Enabled=q>.01 edge.Enabled=feather.Enabled
			feather.CurveSize1=2.5*q*scale edge.CurveSize1=2.13*q*scale
			feather.Width0=(1.03-.35*f)*q*scale feather.Width1=.02*q
			edge.Width0=.105*q edge.Width1=.035*q
		end
		closed=t>=2.01
	end
end

return function(part,ground,pivot,tint,level,profile)
	local halo={}
	local ice=tint:Lerp(white,.63)
	local accent=profile.accent
	local secret=profile.rarity=='Secret'
	local feathers=({Legendary=4,Mythic=6,Divine=7,Secret=5})[profile.rarity]
	local stellar=profile.rarity=='Cosmic' or profile.rarity=='Celestial'
	local angular=profile.rarity=='Eternal' or profile.rarity=='Infinite' or secret
	local orbit=ring(part('Aperture'),ice,tint)
	local wave=ring(part('Ripple'),tint,ice)
	local radius=profile.canvas or profile.scale
	local base=F(pivot-V(0,0,4.35*radius))
	local circle=.552285
	local function ripple(q,r,origin)
		wave(F((origin or ground)+V(0,.15,0))*A(pi/2,0,0),.35+r*out(q),.24*(1-q),circle)
	end
	function halo.charge(t,u,warp,at)
		local crush=smooth(warp)
		local w=out(t/.31)*(1-crush)
		local spin=.58*t+1.94*u^2
		orbit(F(at-V(0,0,2.4))*A(.19*(1-u),.61*(1-u),spin),
			(4.37-1.42*u)*(1-.9*crush),.14*w,circle-.49*u)
		ripple(unit(t/.84),6.4,profile.landing)
	end

	local second,third,fan,eclipse
	local spokes={}
	local sun
	local function open()
		if level>=2 and profile.form~='Clock' and profile.form~='Infinity' then second=ring(part('CounterOrbit'),accent,ice,angular and 1 or .36) end
		if stellar or secret then third=ring(part('Meridian'),tint,accent,.37) end
		if feathers then fan=wings(part,base,profile,tint,ice,feathers) end
		if secret then
			eclipse=part('Umbra',C('16092D'))
			eclipse.Shape=Enum.PartType.Cylinder
			eclipse.Material=Enum.Material.SmoothPlastic
			eclipse.CFrame=base*F(0,0,-.3)*A(0,pi/2,0)
		end
		-- Shallow spread keeps the rays away from the top and bottom HUD.
		sun=part('Radiance')
		sun.CFrame=base*F(0,0,-.43)
		local start=attach(sun,F())
		local k=NumberSequenceKeypoint.new
		local fade=NumberSequence.new({k(0,1),k(.36,.72),k(.62,.78),k(1,1)})
		local count=profile.compact and 6 or 7+level*2
		for _,s in {-1,1} do
			for i=1,count do
				local a=((i-.5)/count-.5)*2.77
				local tip=attach(sun,F(s*cos(a)*18*radius,sin(a)*12.4*radius,0))
				local c=if i%3==0 then accent else tint
				local ray=beam('Sunburst',start,tip,ColorSequence.new(ice,c),fade)
				ray.Segments=6 ray.Width0=.01 ray.Enabled=true
				table.insert(spokes,ray)
			end
		end
	end
	local initialized,settled=false,false
	function halo.burst(t)
		if not initialized then open() initialized=true end
		local grow=out(t/.58)
		local rest=smooth((t-.7)/1.17)
		local size=radius*(.07+.93*grow)
		local drift=.15*t+.84*grow
		if not settled then
			ripple(unit(t/.83),10.75*radius)
			for i,line in spokes do
				line.Width1=(i%2==0 and 2.85 or .7)*size*(1-.64*rest)
			end
			if eclipse then
				local d=8.37*size
				eclipse.Size=V(.16,d,d) eclipse.Transparency=.02+.2*rest
			end
			settled=rest==1
		end
		-- The rays spin up once, then drift beneath the rings while the buttons are open.
		sun.CFrame=base*F(0,0,-.43)*A(0,0,.62*(grow-1)+.09*sin(.64*t))
		if fan then fan(t) end
		local width=(.145-.078*rest)*size
		local curve=if angular and not secret then .045 elseif profile.rarity=='Uncommon' then .28 else circle
		orbit(base*A(0,0,drift),size*(secret and 4.12 or 3.79),width*(secret and 2.7 or 1),curve)
		if second then
			local tilt=if stellar then .45 elseif profile.rarity=='Mythic' then -.31 else .19
			local frame=base*A(0,0,angular and -drift or tilt-.15*sin(drift))*A(angular and 0 or .47,0,0)
			second(frame,size*(angular and 4.12 or 5.84),width*.77,secret and .048 or curve)
		end
		if third then
			local tilt=if profile.rarity=='Cosmic' then -.53 elseif profile.rarity=='Celestial' then -.36-.17*cos(drift)
				elseif profile.rarity=='Infinite' then .37*cos(drift) else .14*sin(drift)
			local frame=base*A(0,0,tilt)*A(-.46,0,0)
			third(frame,size*6.37,width*.74,circle)
		end
	end
	return halo
end
