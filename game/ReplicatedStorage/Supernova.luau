-- Every effect is local to this flight. Sampling time here instead of scheduling
-- tweens and delayed salvos lets a skip or respawn cancel the entire sequence.
local buildHalo=require(script.Parent.RevealHalo)
local sigil=require(script.Parent.RevealSigil)
local vortex=require(script.Parent.RevealCharge)
local Palette=require(script.Parent.RevealPalette)
local V,F,A,C=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromHex
local pi,sin,cos=math.pi,math.sin,math.cos
local white,gold=C('FFFFFF'),C('FFDB54')
local function unit(x) return math.clamp(x,0,1) end
local function out(x) return 1-(1-unit(x))^3 end
local function smooth(x) x=unit(x) return x*x*(3-2*x) end
local foley=require(script.Parent.GardenSFX)

local function fountain(point,color,scale)
	local e=Instance.new('ParticleEmitter') e.Name='Stardust'
	e.Enabled=false e.LightInfluence=0 e.LightEmission=.8 e.Texture='rbxasset://textures/particles/sparkles_main.dds'
	e.Lifetime=NumberRange.new(.58,1.15) e.Speed=NumberRange.new(4*scale,9*scale)
	e.Color=ColorSequence.new(C('FFFEEA'),color) e.SpreadAngle=Vector2.new(78,26)
	e.RotSpeed=NumberRange.new(-95,95) e.Drag=1.6 e.Acceleration=V(0,-11*scale,0)
	local k=NumberSequenceKeypoint.new
	e.Size=NumberSequence.new({k(0,.12),k(.17,.95*scale),k(.51,.52*scale),k(1,0)})
	e.Transparency=NumberSequence.new({k(0,1),k(.14,.08),k(.59,.19),k(1,1)})
	e.Parent=point return e
end

local function trail(node,color)
	local a,b=Instance.new('Attachment'),Instance.new('Attachment')
	a.Position=V(-.095,0,0) b.Position=V(.095,0,0) a.Parent=node b.Parent=node
	local tr=Instance.new('Trail') tr.Attachment0=a tr.Attachment1=b tr.FaceCamera=true
	tr.WidthScale=NumberSequence.new(1,0) tr.Transparency=NumberSequence.new(.08,1)
	tr.Lifetime=.21 tr.LightEmission=.87 tr.LightInfluence=0
	tr.Color=ColorSequence.new(white,color) tr.Parent=node
	return tr
end

return function(folder,pivot,tint,level,giant,profile)
	profile=profile or {skin=1,accent=gold,scale=giant and 1.43 or 1}
	local k=profile.canvas or profile.scale
	if not profile.form then
		local item=Palette.make({rarity=profile.rarity or "Common",row={skin=profile.skin,giant=giant}},profile.fresh)
		for key,value in item do if profile[key]==nil then profile[key]=value end end
	end
	local skin=profile.skin
	local ground=profile.ground or pivot-V(0,giant and 5 or 3.88,0)
	local group=Instance.new('Folder') group.Name='Supernova' group.Parent=folder
	local function part(name,color)
		local p=Instance.new('Part') p.Name=name
		p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false p.CastShadow=false
		p.Transparency=1 p.Size=V(.12,.12,.12) p.Position=pivot
		if color then p.Material=Enum.Material.Neon p.Color=color end
		p.Parent=group return p
	end

	local show={}
	local halo=buildHalo(part,ground,pivot,tint,level,profile)
	local emblem=sigil(group,pivot,profile,k,profile.compact)
	local inlet=part('Singularity')
	local pull=vortex(inlet,profile)
	local source=part('Pulse')
	local light=Instance.new('PointLight') light.Color=tint light.Range=15 light.Brightness=0 light.Parent=source
	local hum
	if level>=2 and foley.enabled() then
		hum=Instance.new("Sound")
		hum.SoundId="rbxasset://sounds/action_falling.ogg"
		hum.Volume=0 hum.PlaybackSpeed=.47 hum.Parent=group
		hum:Play() hum.TimePosition=3.1
	end
	local ice=tint:Lerp(white,.51)
	local nodes,streaks={},{}
	local pairs=(profile.compact and 3 or 5)+level*3
	-- These silhouettes match Sculpture's five collectible finishes.
	for i=1,pairs*2 do
		local j=math.ceil(i/2)
		local color=if skin==5 then Color3.fromHSV(j/pairs,.73,1)
			elseif j%3==0 then profile.accent elseif j%2==0 then ice else tint
		local node=part('Comet',color)
		if skin==2 then
			node.Shape=Enum.PartType.Cylinder node.Material=Enum.Material.Metal
			node.Size=V(.09,.47,.47)
		elseif skin==3 then node.Size=V(.37,.37,.14)
		elseif skin==4 then node.Size=V(.17,.75,.19)
		elseif skin==5 then node.Size=V(.29,.29,.29)
		else node.Size=V(.13,.21+j%4*.12,.11) end
		node.Size*=k*1.14
		if j%2==1 then streaks[i]=trail(node,color) end
		nodes[i]=node
	end
	function show.charge(t,u,warp,at)
		at=at or pivot
		halo.charge(t,u,warp,at)
		pull(t,u,warp,at)
		if hum then hum.Volume=.22*smooth(u)*(1-warp) hum.PlaybackSpeed=.49+.84*u end
		source.Position=at light.Brightness=1.5+3.4*smooth(u)
		local collapse=1-smooth(warp)
		for i,node in nodes do
			local a=2*pi*i/#nodes+t*2+u*u*3
			local d=(5.44-2.45*smooth(u)+.5*sin(3*a))*collapse
			local z=d*.27*sin(2*a)-1.41
			node.CFrame=F(at+V(d*cos(a),d*sin(a)*.67,z))*A(0,t*3,a)
			node.Transparency=1-.78*smooth(t/.46)*collapse
		end
	end

	-- Paired four-point stars open beside the model, with the actual reward hues.
	-- The comet trial can append unlocks after the main hit, including at rest.
	local stars,starsAt,seen=nil,nil,0
	local function celebrate(t,wins)
		local count=wins and #wins or 0
		if count>seen or (profile.fresh and not starsAt) then
			seen=count
			starsAt=math.max(t,.54)
			if not stars then
				stars={}
				for _,side in {-1,1} do
					local gem=part('PrizeStar',gold)
					local spark=fountain(gem,gold,k)
					table.insert(stars,{side=side,gem=gem,spark=spark,
						x=part('StarRay',white),y=part('StarRay',white)})
				end
			end
			for i,s in stars do
				local reward=wins and wins[math.max(1,count+1-i)]
				local color=if reward and reward.hue then Color3.fromHSV(reward.hue/360,.74,1) else gold
				s.gem.Color=color s.spark.Color=ColorSequence.new(white,color) s.fired=false
			end
		end
		if not stars then return end
		local age=t-starsAt
		if age>1.82 then
			for _,s in stars do s.gem:Destroy() s.x:Destroy() s.y:Destroy() end
			stars=nil return
		end
		for i,s in stars do
			local q=unit((age-.078*(i-1))/.96)
			local d=sin(q*pi)*k*(seen>0 and 1.23 or .86)
			local cf=F(pivot+V(s.side*(3.52+1.6*out(q)),-1.35+3.46*out(q),-1.92)*k)
				*A(0,0,s.side*(.56*(1-out(q))+.18*q))
			s.gem.CFrame=cf*A(0,.47*cos(q*pi),pi/4)
			s.x.CFrame=cf s.y.CFrame=cf
			local size=math.max(.02,d)
			s.gem.Size=V(.53,.53,.27)*size
			s.x.Size=V(1.47,.07,.07)*size s.y.Size=V(.07,1.93,.07)*size
			local fade=1-unit(d*3)
			s.gem.Transparency=fade s.x.Transparency=fade s.y.Transparency=fade
			if not s.fired and q>.23 then s.fired=true s.spark:Emit(seen>0 and 19 or 9) end
		end
	end

	local salvos={}
	local function launch()
		inlet:Destroy() pull=nil
		if hum then hum:Stop() end
		-- Never draw a trail between the terrain and the presentation space.
		for _,tr in streaks do tr.Enabled=false tr:Clear() end
		for i=1,level do
			for _,side in {-1,1} do
				local at=part('Firework')
				at.Position=pivot+V(side*(2.85+i*1.11),-2.57+i*.59,-2.61)*k
				local color=i==1 and tint or i==2 and profile.accent or gold
				table.insert(salvos,{at=at,emitter=fountain(at,color,k),time=.11+(i-1)*.233})
			end
		end
	end

	local released=false
	local lastFrame=-1
	function show.burst(t,core,wins)
		if not released then
			released=true launch()
			source.Position=pivot
		end
		-- Slow down only the ambient loops while waiting for the player.
		if t<1.6 or t-lastFrame>=1/30 then
			lastFrame=t
			halo.burst(t)
			emblem(t)
		end
		celebrate(t,wins)
		if not nodes then return end
		light.Brightness=.58+4.32*(1-out(t/.87))
		for _,s in salvos do
			if not s.fired and t>=s.time then
				s.fired=true
				if t-s.time<.4 then s.emitter:Emit((profile.compact and 6 or 10)+3*level) end
			end
		end
		if t>=1.85 then
			for _,n in nodes do n:Destroy() end
			for _,s in salvos do s.at:Destroy() end
			nodes=nil streaks=nil salvos=nil
			return
		end
		-- Split each orbit into mirrored parabolic sprays with a short, tapered wake.
		for i,node in nodes do
			local j=math.ceil(i/2)
			local q=unit((t-.037*(j%4))/(.87+.081*(j%5)))
			local side=i%2==0 and 1 or -1
			local x=(3.57+4.67*((j*.618)%1))*out(q)
			local y=(4.38+10*((j*.376)%1))*q-11*q^2
			local z=-2.3+1.23*sin(q*pi+j)
			local roll=if skin==3 then pi/4 else j+side*q*(skin==4 and 3.8 or 8)
			node.CFrame=F(pivot+V(side*x,y,z)*k)*A(.21,j+q*7,roll)
			node.Transparency=1-unit(q*9)*(1-smooth((q-.51)/.49))
			local tr=streaks[i]
			if tr and not tr.Enabled and q>0 and q<.55 then tr:Clear() tr.Enabled=true end
			if q>=1 and tr then tr.Enabled=false end
		end
	end
	function show.stop() group:Destroy() end
	return show
end
