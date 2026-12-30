-- Short, local silhouettes behind the GPU. Nothing here becomes part of a collectible.
local V,F,A,C=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromHex
local function unit(x) return math.clamp(x,0,1) end
local pi,sin,cos=math.pi,math.sin,math.cos
-- The starter Pulse and the rarest pulls in each district, including every secret.
local omens={
	[39]=1,[47]=2,[100]=3,[42]=4,[43]=5,[44]=6,[45]=7,
	[62]=8,[68]=9,[73]=10,[88]=11,[101]=12,[102]=13,
	[103]=14,[104]=14,[105]=15,[106]=15,[107]=15,
	[201]=16,[202]=16,[203]=16,[206]=17,[207]=17,[208]=17,
	[211]=18,[212]=18,[213]=18,[216]=19,[217]=19,[218]=19,
	[221]=20,[222]=20,[223]=20,
}
return function(folder,ground,id,tint)
	local zone=omens[id]
	if not zone and id~=1 then return nil end
	local group=Instance.new('Model') group.Name='Omen' group.WorldPivot=F()
	group:SetAttribute('Zone',zone or 1)
	local dark=C('101530')
	local function block(f,x,y,z,c,lit)
		local p=Instance.new('Part') p.Size=V(x,y,z) p.CFrame=f p.Color=c
		p.Material=lit and Enum.Material.Neon or Enum.Material.SmoothPlastic
		p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false p.CastShadow=false p.Parent=group
		return p
	end
	local update
	local center=F(ground)*F(0,3,-2.1)
	if id==1 then
		-- Pulse writes a mirrored heartbeat into the air, then pulls it into the card.
		local trace={}
		for _,side in {-1,1} do
			for i=1,9 do
				local color=i==4 and C('EBFDFF') or tint
				local line=block(F(),.18,.19,.28,color,true)
				table.insert(trace,{line,side,i})
			end
		end
		update=function(t)
			local draw=unit((t-.05)/.64)
			local pull=unit((t-.74)/.38)^2
			for _,node in trace do
				local line,side,i=node[1],node[2],node[3]
				local wave=math.max(0,cos((i-8*draw)*.82))^4
				local h=(.21+2.72*wave)*(1-.9*pull)
				local x=side*(4.88-.37*i)*(1-.82*pull)
				line.Size=V(.22,h,.21)
				line.CFrame=center*F(x,.14+side*.16*sin(i),.19*cos(i))
				line.Transparency=1-unit(draw*12-i)
			end
		end
	elseif zone==8 then
		-- Stereo towers send their peaks inwards along the waveform.
		local meters={}
		for i=-6,6 do
			local tone=i%2==0 and C('FF438D') or C('57F6EB')
			meters[i]={block(F(),.49,1,.51,tone),block(F(),.49,.16,.52,tone,true)}
		end
		update=function(t)
			for i,pair in meters do
				local h=.46+2.89*(.5+.5*cos(14*t+math.abs(i)*.91))
				local f=center*F(.61*i,-1.56,0)
				pair[1].Size=V(.49,h,.51)
				pair[1].CFrame=f*F(0,h/2,0)
				pair[2].CFrame=f*F(0,h+.18,0)
			end
		end
	elseif zone==9 then
		-- The reactor's eight clamps lock, then discharge through a hot centre.
		local locks={}
		for i=1,8 do
			locks[i]={block(F(),1.24,1.32,.8,dark),block(F(),1.13,.28,.91,C('FFE358'),true)}
		end
		local plasma=block(F(),1,1,1,C('F65921'),true)
		plasma.Shape=Enum.PartType.Ball
		update=function(t)
			local q=unit(t/.73)
			local d=1+q*2.1
			plasma.Size=V(d,d,d) plasma.CFrame=center
			for i,pair in locks do
				local f=center*A(0,0,i*pi/4+q*q*pi)*F(0,2.36+2.73*(1-q)^2,0)
				pair[1].CFrame=f pair[2].CFrame=f*F(0,-.65,0)
			end
		end
	elseif zone==10 then
		-- Lightning branches in alternating directions over the landing.
		local bolts={}
		for i=1,12 do bolts[i]=block(F(),.31,1.44,.42,i%2==0 and C('88F7FF') or tint,true) end
		update=function(t)
			for i,p in bolts do
				local j=(i-1)%6
				local side=i>6 and 1 or -1
				p.CFrame=center*F(side*(3.25-j*.28),3.82-j*1.1,0)*A(0,0,side*(-1)^j*.69)
				p.Transparency=1-unit((t-.05*j)*9)*unit((1.1-t+.05*j)*3)
			end
		end
	elseif zone==11 then
		-- Three square archive gates fold down to a single star.
		local frames={}
		for i=1,3 do
			local edges={}
			for j=1,4 do edges[j]=block(F(),5,.3,.4,i==2 and C('FFE675') or tint,true) end
			frames[i]=edges
		end
		update=function(t)
			for i,edges in frames do
				local q=unit((t-.12*i)/.67)
				local f=center*F(0,0,-i*(1-q)*2)*A(0,0,i*pi/4+q*pi/2)
				for j,p in edges do
					local r=3.5-2.69*q
					p.Size=V(1.98*r,.29,.35)
					p.CFrame=f*A(0,0,j*pi/2)*F(0,r,0)
				end
			end
		end
	elseif zone==12 then
		local orbits={}
		for i=1,24 do
			local p=block(F(),.58,.58,.58,i%3==0 and C('B4FB6F') or tint,true)
			p.Shape=Enum.PartType.Ball orbits[i]=p
		end
		update=function(t)
			for i,p in orbits do
				local j=math.floor((i-1)/8)
				local angle=t*6+i*pi/4
				p.CFrame=center*A(0,0,j*pi/3)*F(4.36*sin(angle),1.29*cos(angle),1.08*cos(angle))
			end
		end
	elseif zone==13 then
		-- The dial rewinds twice, then freezes at midnight.
		local ticks={}
		for i=1,12 do
			ticks[i]=block(F(),.28,i%3==0 and 1.09 or .63,.37,i%3==0 and C('FFE7A2') or tint,true)
		end
		local hand=block(F(),.26,2.77,.32,C('FFE7A2'),true)
		update=function(t)
			local angle=4*pi*(1-unit(t/.94))^2
			for i,p in ticks do p.CFrame=center*A(0,0,i*pi/6)*F(0,3.11+.14*sin(angle),0) end
			hand.CFrame=center*A(0,0,-angle)*F(0,1.38,.23)
		end
	elseif zone==14 then
		local hole=block(F(),3.77,3.77,3.77,C('05021A'))
		hole.Shape=Enum.PartType.Ball
		local stream={}
		for i=1,27 do stream[i]=block(F(),.68,.25,.37,i%2==0 and C('FF7438') or tint,true) end
		update=function(t)
			hole.CFrame=center
			for i,p in stream do
				local q=(i/27+t)%1
				local f=center*A(0,0,id==103 and .36 or -.36)*A(1.21,0,q*4*pi+i*2.41)
				p.CFrame=f*F(0,4.74-3.3*q,0)
				p.Transparency=1-unit(6*math.min(q,1-q))
			end
		end
	elseif zone==15 then
		-- Network nodes trace a pulsing heart, then close in on the card.
		local nodes={}
		for i=1,28 do
			local a=i*pi/14
			local x=3.94*sin(a)^3
			local y=.2*(13*cos(a)-5*cos(a*2)-2*cos(a*3)-cos(a*4))
			nodes[i]={block(F(),.59,.59,.59,i%3==0 and C('9EFFF2') or tint,true),x,y}
		end
		update=function(t)
			local r=(.94+.09*cos(4*pi*t))*(1-unit((t-.8)/.32)^2)
			for i,node in nodes do
				node[1].CFrame=center*F(node[2]*r,.38+node[3]*r,.21*sin(i+8*t))*A(.35,t*4,pi/4)
				node[1].Transparency=1-unit(8*t-i*.12)
			end
		end
	elseif zone==16 then
		-- The same reef foam traces a nautilus shell, jellyfish bell or breaking wave.
		local spray={}
		local foam=if id==201 then C('61D4FF') elseif id==202 then C('FF6FD6') else C('2FEDC9')
		for i=1,18 do
			local pearl=block(F(),.38,.38,.38,C('B6FFFF'),true)
			pearl.Shape=Enum.PartType.Ball
			spray[i]={block(F(),.62,1.92,.72,i%3==0 and C('00A3BC') or foam),pearl}
		end
		update=function(t)
			for i,pair in spray do
				local q=unit(t*1.55-i*.031)
				local a=i*.244+q*1.18
				if id==201 then
					local r=.65+.19*i
					local shell=center*A(0,0,i*.53+1.6*t)*F(0,r*q,0)
					pair[1].Size=V(.25+.075*i,.72,.55)
					pair[1].CFrame=shell*A(0,0,-.23)
					pair[2].CFrame=shell*F(0,.66,0)
				elseif id==202 then
					local x=(i-9.5)/8.5
					local y=1.47+.57*sin(t*7)+1.55*(1-x*x)
					local bell=center*F(x*(3.74+.35*sin(t*7)),y-1,0)
					local tendril=bell*A(0,0,.24*sin(9*t+i*.53))
					pair[1].Size=V(.16,2.4+.68*cos(i),.18)
					pair[1].CFrame=tendril*F(0,-1.47,0)
					pair[2].Size=V(.68,.68,.68)
					pair[2].CFrame=bell
				else
					local f=center*A(0,0,a)*F(0,1.74+q*1.37,0)
					pair[1].CFrame=f*A(0,0,-.46)
					pair[2].CFrame=f*F(.42*sin(10*t+i),.74+q,0)
				end
				pair[1].Transparency=1-unit(q*6)
				pair[2].Transparency=pair[1].Transparency
			end
		end
	elseif zone==17 then
		local clouds={}
		for i=1,14 do
			local d=1.86+.46*sin(i)
			local p=block(F(),d,d,d,i%2==0 and C('8DDBFF') or C('FFFFFF'))
			if id==206 then
				p.Size=V(d*1.5,.34,.58)
			elseif id==207 then
				p.Shape=Enum.PartType.Ball p.Size=V(.82,.82,.82)
				if i%2==0 then p.Color=C('FF9947') end
			else p.Shape=Enum.PartType.Ball end
			clouds[i]=p
		end
		update=function(t)
			local q=unit((t-.11)/.79)^2
			for i,p in clouds do
				local s=i%2==0 and 1 or -1
				local layer=math.ceil(i/2)-4
				if id==206 then
					-- The cloud deck slides apart in alternating layers.
					p.CFrame=center*F(s*(1.9+1.9*q)+.87*cos(5*t+layer),layer*.67,.21*layer)
				elseif id==207 then
					-- Warm bubbles climb in two revolving updrafts.
					local a=4*t+i*.75
					p.CFrame=center*F(s*(3.34+.87*sin(a)),.52*layer-1.42+3.47*q,.77*cos(a))
				else
					p.CFrame=center*F(s*(.44+3.44*q+.62*(i%4)),.49*layer+1.41*q,.47*sin(i))
				end
				p.Transparency=.18+q*.46
			end
		end
	elseif zone==18 then
		-- Iris, orchid and sun have six, five and eight petals in each whorl.
		local petals={}
		local count=if id==211 then 12 elseif id==212 then 10 else 16
		local hot=if id==211 then C('AE63FF') elseif id==212 then C('FF50B5') else C('FF6EA3')
		for i=1,count do
			petals[i]=block(F(),id==212 and 1.49 or .98,2.16,.53,i%2==0 and hot or C('BAFF4C'),true)
		end
		update=function(t)
			for i,p in petals do
				local q=unit((t-.19*(i%2))/.68)
				local open=1-(1-q)^3
				local turn=if id==211 then (-1)^i*1.36 elseif id==212 then -.68 else .77
				p.CFrame=center*A(0,0,i*2*pi/count+open*turn)*F(0,(2.36+i%2)*open,0)*A(1.26*(1-open),0,.28)
				p.Transparency=1-unit(q*6)
			end
		end
	elseif zone==19 then
		local ice={}
		for i=1,6 do
			ice[i]={block(F(),.36,3.44,.38,C('7EFAFF'),true),
				block(F(),.31,1.72,.36,C('E6FFFF'),true),block(F(),.31,1.72,.36,C('E6FFFF'),true)}
		end
		update=function(t)
			local q=unit(t/.81)
			for i,branch in ice do
				local frame=center*A(0,0,i*pi/3+q*pi*.66)*F(0,4.1*(1-q)^2,0)
				local spread=.79
				if id==216 then
					frame=center*A(0,0,i*pi/3-t*1.36)*F(0,1.4*q,0)
				elseif id==217 then
					-- Six prismatic tips rise into the facets of a crystal.
					local x=if i<=3 then i-4 else i-3
					frame=center*F(x*1.26,-5.24+q*(5.2-.63*math.abs(x)),0)*A(0,0,-.16*x)
					spread=2.57
				end
				branch[1].CFrame=frame*F(0,1.88,0)
				branch[2].CFrame=frame*F(0,2,0)*A(0,0,spread)*F(0,.86,0)
				branch[3].CFrame=frame*F(0,2,0)*A(0,0,-spread)*F(0,.86,0)
			end
		end
	elseif zone==20 then
		-- Seven bands rise into a rainbow vault and collapse into the die.
		local bands={}
		for i=1,7 do
			bands[i]={}
			local c=Color3.fromHSV((i-1)/8,.86,1)
			for j=1,7 do bands[i][j]=block(F(),1,.24,.31,c,true) end
		end
		update=function(t)
			for i,band in bands do
				local radius=(4.88-.29*i)*(1-.92*unit((t-.82)/.29)^2)
				for j,p in band do
					local q=unit((t-.019*i-.05*j)/.25)
					if id==221 then
						local x=(j-4)*1.13
						local y=1.05*sin(t*5+x*.83+i*.2)+.32*(i-4)
						p.Size=V(1.19,.18,.28)
						p.CFrame=center*F(x,y,.19*cos(i))*A(0,0,.67*cos(t*5+x*.83+i*.2))
					elseif id==222 then
						local ray=center*A(0,0,i*2*pi/7+t+.067*j)
						p.Size=V(.15+.067*j,.65,.25)
						p.CFrame=ray*F(0,(.58+.52*j)*q,0)
					else
						p.Size=V(radius*.46,.24,.31)
						p.CFrame=center*F(0,-1.4,0)*A(0,0,(j-4)*pi/7)*F(0,radius*q,0)
					end
					p.Transparency=1-q
				end
			end
		end
	elseif id==44 then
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
	local parts=group:GetChildren()
	return function(t)
		if t>=1.2 then group:Destroy() return end
		update(t)
		local fade=math.max(1-unit(t/.16),unit((t-.94)/.24))
		for _,p in parts do p.LocalTransparencyModifier=fade end
	end
end
