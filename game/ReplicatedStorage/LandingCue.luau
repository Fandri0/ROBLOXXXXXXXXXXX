-- Short, local silhouettes behind the GPU. Nothing here becomes part of a collectible.
local V,F,A,C=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromHex
local function unit(x) return math.clamp(x,0,1) end
return function(folder,ground,id,tint)
	local click=Instance.new('Sound')
	click.SoundId='rbxasset://sounds/volume_slider.ogg' click.Volume=.28 click.PlaybackSpeed=1.6
	click.Parent=folder click:Play()
	if id~=44 and id~=43 and id~=42 and id~=39 and id~=47 and id~=100 and id~=45 then return end
	local group=Instance.new('Model') group.Name='Omen' group.WorldPivot=F()
	local dark=C('101530')
	local function block(f,x,y,z,c,lit)
		local p=Instance.new('Part') p.Size=V(x,y,z) p.CFrame=f p.Color=c
		p.Material=lit and Enum.Material.Neon or Enum.Material.SmoothPlastic
		p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false p.Parent=group
		return p
	end
	local update
	if id==44 then
		-- A dark moon crosses a lime sun, releasing the corona at totality.
		local center=F(ground)*F(0,3,-2)
		local axis=A(0,math.pi/2,0)
		local sun=block(center*axis,.4,4.7,4.7,tint,true)
		local moon=block(center*axis,.5,4.18,4.18,dark)
		sun.Shape=Enum.PartType.Cylinder moon.Shape=Enum.PartType.Cylinder
		local rays={}
		for j=1,12 do rays[j]=block(F(),.32,1.48,.29,C('EBFFAA'),true) end
		update=function(t)
			local q=unit((t-.53)/.54)
			moon.CFrame=center*F(-5*(1-unit(t/.53))^2,.21,.56)*axis
			for j,p in rays do
				p.CFrame=center*A(0,0,j*math.pi/6+q*.5)*F(0,3.35+q*2,0)
				p.Transparency=1-math.sin(math.pi*q)
			end
		end
	elseif id==43 then
		-- A forge hammer strikes and scatters six splinters of the new crystal.
		local hammer=block(F(),3.4,1.94,1.76,dark)
		local band=block(F(),3.49,.36,1.82,C('FFA01E'),true)
		local handle=block(F(),.73,3.8,.73,C('CC6B31'))
		local chips={}
		for j=1,6 do chips[j]=block(F(),.28,.94,.33,C('FFDC69'),true) end
		update=function(t)
			local q=unit((t-.42)/.55)
			local f=F(ground)*F(0,5.6-4.6*unit(t/.42)^3+7*q,-1.7)
			hammer.CFrame=f band.CFrame=f*F(0,-.52,0) handle.CFrame=f*F(0,2.8,0)
			for j,p in chips do
				p.CFrame=F(ground)*F(0,1.4+3*q,-1)*A(0,0,(j-3.5)*.49)*F(0,4*q,0)
				p.Transparency=q==0 and 1 or q*q
			end
		end
	elseif id==42 then
		local facets={}
		for j=1,6 do facets[j]=block(F(),.84,2.68,.37,j%2==0 and tint or C('FFB246'),true) end
		update=function(t)
			local q=unit(t/.94)
			for j,p in facets do
				p.CFrame=F(ground+V(0,2.45,-1.68))*A(0,0,j*math.pi/3+q*1.54)*F(0,4.25-3.52*q,0)*A(0,0,.64)
			end
		end
	elseif id==47 then
		local blue=C('203677')
		block(F(),4.3,1.56,1.65,blue)
		block(F(-.14,-.83,0),3.75,.28,1.41,C('B7F8FF'))
		block(F(-.81,.8,0),2.02,.37,1.25,blue)
		block(F(-1.5,.04,.86),.18,.18,.13,tint,true)
		block(F(.08,-.54,1)*A(0,0,.42),1.41,.4,.48,blue)
		block(F(2.56,.36,0)*A(0,0,.4),1.41,.71,.83,blue)
		for _,s in {-1,1} do block(F(3.13,.91,s*.51)*A(.5*s,0,-.31),.82,.31,1.53,blue) end
		update=function(t)
			local dive=unit((t-.7)/.44)^2
			group:PivotTo(F(ground+V(3.1-4*t,4.52-6.1*dive,-2.36))*A(0,.12,dive*1.52))
		end
	elseif id==39 then
		local screens={}
		for j=-1,1 do
			local f=F(j*2.39,3.8-.4*math.abs(j),-2.85)
			block(f,2.24,1.64,.38,dark)
			block(f*F(0,0,.21),1.98,1.38,.09,C('154C48'))
			screens[j]=block(f*F(0,0,.3),1.99,.11,.08,C('B1FFCC'),true)
		end
		update=function(t)
			local q=unit((t-.44)/.55)
			for j,p in screens do
				local start=F(j*2.39,3.8-.4*math.abs(j),-2.55)
				local knot=F(0,3.5,-.81)*A(0,0,j*math.pi*2/3+q*math.pi)*F(0,.65,0)
				p.CFrame=F(ground)*start:Lerp(knot,q)
			end
		end
	elseif id==45 then
		-- A fractal fan opens over the landing and spins up its yellow rim.
		local axis=F(ground)*F(0,2.1,-2.2)
		local hub=block(axis,1.15,1.15,1.15,C('FFD43B'),true)
		hub.Shape=Enum.PartType.Ball
		local ring={}
		for j=1,10 do
			ring[j]=block(F(),.34,1.42,.42,j%2==0 and C('FFE36A') or C('FFB52E'),true)
		end
		local inner={}
		for j=1,6 do
			inner[j]=block(F(),.28,.94,.38,j%2==0 and C('7EE8E2') or C('FFF3B0'),true)
		end
		update=function(t)
			local open=.3+.7*unit((t-.08)/.62)
			local spin=t*1.6+t*t*8.5
			hub.CFrame=axis*A(0,0,spin*2)
			local size=1.05+.16*math.sin(t*15)*unit((t-.12)/.3)
			hub.Size=V(size,size,size)
			for j,p in ring do
				p.CFrame=axis*A(0,0,j*math.pi/5+spin*.58)*F(0,2.05*open,0)
			end
			for j,p in inner do
				p.CFrame=axis*A(0,0,-j*math.pi/3-spin*1.12)*F(0,1.06*open,.26)*A(.35,0,-.35)
			end
		end
	else
		for j=0,5 do block(F(.15*j,-.34*j,0),.35+j*.31,.37,.31,C('F7F9FF'),true) end
		block(F(1,-2,0)*A(0,0,.52),.49,1.45,.34,C('F7F9FF'),true)
		for j=1,5 do block(F(1.75+.39*(j%2),-1.6+j*.4,-.54),1.24,.39,.45,C('AD38DD')) end
		local rift={}
		for j=1,8 do rift[j]=block(F(),.45,.81,.24,C('040315')) end
		update=function(t)
			local q=unit((t-.35)/.54)
			local point=ground+V(2.1-4*q,4.4,-2.1)
			group:PivotTo(F(point))
			for i,p in rift do
				p.CFrame=F(point:Lerp(ground,i*q/8))*A(0,0,.52*(-1)^i)
				p.Transparency=1-q
			end
		end
	end
	group:PivotTo(F(ground)) group.Parent=folder
	return function(t)
		if t>=1.2 then group:Destroy() return end
		update(t)
		for _,p in group:GetChildren() do p.LocalTransparencyModifier=unit((t-.94)/.24) end
	end
end
