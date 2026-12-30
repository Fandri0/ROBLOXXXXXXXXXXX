-- The case, contacts and pivot are shared between the shop, hand and flight.
-- Local parts are anchored and never take part in character physics.
local F,A,V,C = CFrame.new,CFrame.Angles,Vector3.new,Color3.fromHex
local pi = math.pi
local Art = {}

function Art.colors(card)
	return Color3.fromHSV(card.hue/360,.78,1),Color3.fromHSV(card.altHue/360,.76,1)
end

function Art.build(card)
	local gpu = script.Parent.FlightCard:Clone()
	if not card or card.id == 1 then return gpu end
	local id = card.id
	local main,accent = Art.colors(card)
	local dark,white = C("0D1434"),C("F1F7FF")
	if id == 15 then
		for i,p in gpu:GetChildren() do
			if p.Name=="Blade" or p.Name=="Disc" then
				p.Color=Color3.fromHSV((i/8)%1,.85,1)
				p:SetAttribute("Rainbow",i/8)
			end
		end
		return gpu
	end

	gpu:PivotTo(F())
	for _,p in gpu:GetChildren() do
		if p:IsA("BasePart") and p.Name~="PCB" and p.Name~="Gold" and p.Name~="Bracket" then p:Destroy() end
	end
	gpu.PCB.Color=main:Lerp(dark,.56)
	local function part(name,cf,w,h,d,color,glow)
		local p=Instance.new("Part")
		p.Name=name
		p.Anchored=true
		p.CanCollide=false
		p.CanTouch=false
		p.CanQuery=false
		p.CastShadow=false
		p.Size=V(w,h,d)
		p.CFrame=cf
		p.Color=color
		p.Material=glow and Enum.Material.Neon or Enum.Material.SmoothPlastic
		p.Parent=gpu
		return p
	end
	local function disc(x,z,r,col,glow)
		local p=part("Disc",F(x,0,z)*A(0,pi/2,0),.09,r*2,r*2,col,glow)
		p.Shape=Enum.PartType.Cylinder
	end
	local function rotor(cf,w,h,col,x,speed,glow)
		local p=part("Blade",cf,w,h,.08,col,glow)
		p:SetAttribute("CenterX",x)
		p:SetAttribute("Spin",speed)
	end
	local function fan(x,r,direction)
		disc(x,.68,r,main,true)
		disc(x,.74,r*.91,dark)
		for i=1,8 do
			local rot=F(x,0,0)*A(0,0,pi*i/4)*F(0,.55*r,.81)*A(0,0,-.5*direction)
			rotor(rot,.25*r,.64*r,i%2==0 and accent or main:Lerp(white,.42),x,direction)
		end
		disc(x,.89,.27*r,white)
		disc(x,.95,.18*r,accent,true)
	end
	local shell=if id==7 then white elseif id==8 then C("3A2031") else main:Lerp(dark,.75)
	part("Housing",F(0,0,.38),4.88,2.18,.47,shell)
	for _,s in {-1,1} do
		part("Rail",F(0,1.04*s,.63),4.72,.1,.11,main,true)
		part("EndCap",F(s*2.39,0,.59),.12,2.18,.22,accent)
	end
	if id<6 then
		fan(0,1.03,1)
		for _,s in {-1,1} do
			if id==5 and s==1 then fan(1.7,.57,-1) continue end
			for i=1,4 do
				local pose=F((1.19+i*.24)*s,0,.71)*A(0,0,s*.16)
				local col=if id==3 and i%2==0 then dark elseif id==4 then accent else main
				part("Vent",pose,.16,1.58,.17,col,id==4)
			end
		end
		if id==2 then
			-- Small pair of exhausts behind the turbine.
			for _,y in {-.48,.48} do
				part("Nozzle",F(2.47,y,.4),.55,.54,.54,dark).Shape=Enum.PartType.Cylinder
				part("Intake",F(2.72,y,.4),.1,.4,.4,accent,true).Shape=Enum.PartType.Cylinder
			end
		end
	elseif id<=8 then
		fan(-1.13,.97,1) fan(1.13,.97,-1)
		if id==7 then
			for i=-1,1 do part("Crystal",F(i*.5,.96,.54)*A(0,0,-i*.46),.28,1.13-math.abs(i)*.32,.32,main,true) end
		elseif id==8 then
			for i=-2,2 do part("Crack",F(0,i*.41,.77)*A(0,0,i%2==0 and .57 or -.57),.09,.53,.14,accent,true) end
		end
	elseif id<=10 then
		for i=-1,1 do fan(i*1.54,.74,i==0 and -1 or 1) end
		for i=-3,3 do
			part("Strip",F(i*.62,.91,.73)*A(0,0,.17),.56,.15,.13,main:Lerp(accent,(i+3)/6),true)
		end
	else
		for _,s in {-1,1} do
			for i=1,3 do
				part("Wing",F(1.75*s,(i-2)*.52,.69)*A(0,0,s*.19),1.33,.33,.14,i==2 and accent or main,true)
			end
		end
		disc(0,.76,1.19,main,true)
		disc(0,.83,1.04,id==14 and C("050314") or dark)
		if id==14 then
			-- Accretion disc with inward-curving pixel arcs.
			for i=1,16 do
				local angle=A(0,0,i*pi/8)
				local color=accent:Lerp(white,(i%4)/4)
				rotor(angle*F(0,.82,.93)*A(0,0,.24),.33,.1,color,0,.59,true)
				rotor(angle*F(0,1.16+(i%4)*.1,.91),.12,.12,main,0,-.32,true)
			end
			part("Horizon",F(0,0,1.05)*A(0,0,.22),4.8,.1,.12,accent,true)
			disc(0,1.16,.67,C("040412"))
		elseif id==13 then
			for i=1,12 do
				rotor(A(0,0,i*pi/6)*F(0,.74,.94),.17,i%2==0 and 1.43 or .64,i%2==0 and main or accent,0,.43,true)
			end
			disc(0,1.06,.51,white,true)
		elseif id==12 then
			for i=-2,2 do
				rotor(F(i%2*.36-.18,i*.32,.96),1.33,.25,i%2==0 and main or accent,0,.2,true)
			end
		else
			disc(0,.94,.55,white,true)
			for _,s in {-1,1} do
				rotor(F(s*.89,0,1),.26,.26,accent,0,.52,true)
			end
		end
	end
	return gpu
end

-- Save transforms at unit scale. Discovery pulses the entire card on impact.
function Art.rotor(gpu)
	local moving,rainbow={},{}
	local scale=gpu:GetScale()
	local pivot=gpu:GetPivot()
	for _,p in gpu:GetChildren() do
		if p.Name=="Blade" then
			local cf=pivot:ToObjectSpace(p.CFrame)
			local center=V(p:GetAttribute("CenterX") or 0,0,0)
			table.insert(moving,{part=p,center=center,relative=cf.Position/scale-center,
				rotation=cf.Rotation,speed=p:GetAttribute("Spin") or 1})
		end
		local hue=p:GetAttribute("Rainbow")
		if hue then rainbow[p]=hue end
	end
	return function(angle)
		local base=gpu:GetPivot()
		local size=gpu:GetScale()
		for _,v in moving do
			v.part.CFrame=base*F(v.center*size)*A(0,0,angle*v.speed)*F(v.relative*size)*v.rotation
		end
		for p,hue in rainbow do p.Color=Color3.fromHSV((hue+angle*.07)%1,.84,1) end
	end
end
return Art
