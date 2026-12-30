-- Moving exhibits for the twenty throw zones. Draw in local space, front toward +Z.
-- A joint carries its own parts and any child joints, so eyes, trim and hinges
-- follow the same pose in the index, the garden and the reveal.
local F,A=CFrame.new,CFrame.Angles
local sin,cos,pi,tau=math.sin,math.cos,math.pi,2*math.pi
local sides={-1,1}
local ink,navy,white,gold,ice,fire="151736","303866","FFF4DC","FFB426","71FFFF","FF4D41"
local ruby,green,pink="AD1857","72F583","FF72BC"
local rainbow={"FF365A","FF8836","FFD633","4BEC98","33CFFF","5962FF","CE53FF"}

return function(row,part,move,animate,glass)
	local id=row.id
	if id<224 or id>291 then return false end
	local function tint(s,v,shift)
		return Color3.fromHSV(((row.hue or 190)/360+shift)%1,s,v):ToHex()
	end
	local deep,body,light=tint(.82,.56,-.043),tint(.78,.97,0),tint(.4,1,.045)
	local root={children={}}
	local parent=root
	local function joint(pose,draw)
		local group={pose=pose,children={},parts={}}
		table.insert(parent.children,group)
		local previous=parent
		parent=group
		draw()
		parent=previous
	end
	local function hinge(x,y,z,angle,draw)
		joint(function(t) return F(x,y,z)*A(0,0,angle(t)) end,draw)
	end
	-- Each record is made just once. The sampler always starts from the pivot.
	local function drawPart(name,pose,w,h,d,c,finish)
		local p=part(name,pose,w,h,d,c,finish=="lit",finish=="wedge")
		if finish=="glass" then glass(p) end
		if parent.parts then parent.parts[p]=pose end
		return p
	end
	local function b(x,y,z,w,h,d,c,roll,finish)
		return drawPart("Panel",F(x,y,z)*A(0,0,roll or 0),w,h,d,c,finish)
	end
	local function orb(x,y,z,r,c,finish)
		local p=drawPart("Bead",F(x,y,z),2*r,2*r,2*r,c,finish)
		p.Shape=Enum.PartType.Ball
		return p
	end
	local function disc(x,y,z,r,d,c,finish)
		local p=drawPart("Drum",F(x,y,z)*A(0,pi/2,0),d,2*r,2*r,c,finish)
		p.Shape=Enum.PartType.Cylinder
		return p
	end
	local function bar(x,y,u,v,z,w,c,finish)
		local dx,dy=u-x,v-y
		return b(x+dx/2,y+dy/2,z,w,math.sqrt(dx*dx+dy*dy)+.04,w,c,-math.atan2(dx,dy),finish)
	end
	local function ring(x,y,z,r,w,count,c,finish)
		for j=1,count do
			local a=tau*j/count
			b(x-r*sin(a),y+r*cos(a),z,2*r*math.tan(pi/count)+.03,w,w,c,a,finish)
		end
	end
	local function face(x,y,z,r)
		for _,s in sides do
			orb(x+s*r,y,z,r*.49,ink)
			orb(x+s*r-.07*r,y+r*.12,z+r*.42,r*.17,white,"lit")
		end
	end
	-- Asymmetric double facet with a lit central vein.
	local function feather(x,y,z,l,w,a,c,tip)
		local frame=F(x,y,z)*A(0,0,a)
		for _,s in sides do
			drawPart("Facet",frame*A(0,s*pi/2,0)*F(0,l*.5,-w*.25),.29,l,w*.5,s>0 and tip or c,"wedge")
		end
		drawPart("Vein",frame*F(0,.39*l,.16),.065,.76*l,.055,tip,"lit")
	end
	local function orbit(x,y,z,r,phase,speed,draw)
		joint(function(t)
			local a=phase+t*speed
			return F(x+r*cos(a),y+r*sin(a),z)
		end,draw)
	end
	local function hover(x,y,z,amp,phase,draw)
		joint(function(t) return F(x,y+amp*sin(t+phase),z) end,draw)
	end
	local function pulse(t) return (.5+.5*cos(t))^4 end

	if id==224 then -- Byte Snail. A spiral shell rocks independently of the feelers.
		b(0,-1.34,0,4,.86,1.43,green)
		orb(1.43,-.69,.13,1.02,body)
		face(1.4,-.54,1,.44)
		for _,s in sides do
			hinge(1.4+.34*s,.03,.13,function(t) return s*(.33+.21*sin(t+s)) end,function()
				b(0,.63,0,.16,1.3,.16,green)
				orb(0,1.36,0,.24,gold,"lit")
			end)
		end
		hinge(-.8,.31,0,function(t) return .24*sin(t) end,function()
			disc(0,0,0,1.6,1.7,deep)
			disc(0,0,.85,1.42,.19,body)
			for i=1,20 do
				local a,r=i*.49,.14+i*.061
				b(-sin(a)*r,cos(a)*r,.99,.19+r*.39,.24,.14,ice,a,"lit")
			end
		end)
		for i=-2,2 do hover(i*.72,-1.89,0,.11,i,function() b(0,0,0,.61,.32,1.12,deep) end) end
	elseif id==225 then -- Chippy
		b(0,0,0,3.54,3.58,1.31,deep,.08)
		b(0,0,.69,3.16,3.14,.28,body,.08)
		b(0,.19,.91,2.77,1.88,.18,ink,.08)
		for _,s in sides do
			for i=-1,1 do
				for _,q in {false,true} do
					local u,v=i*1.14,s*2.03
					b(q and u or v,q and v or u,0,q and .46 or .91,q and .91 or .46,.47,gold,.08)
				end
			end
			joint(function(t) return F(.64*s+.21*sin(t),.27,1.07)*A(0,0,.1*sin(t)) end,function()
				b(0,0,0,.47,.86,.14,ice,0,"lit")
				b(.06,.27,.11,.21,.23,.09,white)
			end)
		end
		for i=-1,1 do hover(i*.57,-1.08,1,.11,i,function() b(0,0,0,.38,.16,.12,white,0,"lit") end) end
	elseif id==226 then -- Patch
		orb(0,.51,-.47,1.22,deep)
		b(0,-.11,.58,2.19,1.55,1.59,body,-.04)
		b(0,-.12,1.41,1.89,1.1,.16,ink)
		for _,s in sides do
			orb(.48*s,-.1,1.53,.32,pink,"lit")
			feather(.62*s,-.72,1.1,.72,.44,pi+s*.28,deep,light)
			for j=1,4 do
				local a=(j-2.5)*.8
				hinge(.8*s,.24*a,-.09*j,function(t) return s*(a+.12*sin(2*t+j*pi)) end,function()
					bar(0,0,1.05*s,.31,0,.27,navy)
					orb(1.05*s,.31,0,.24,light)
					bar(1.05*s,.31,1.69*s,-.56,0,.24,body)
					orb(1.69*s,-.56,0,.14,pink,"lit")
				end)
			end
		end
	elseif id==227 then -- Ping
		b(0,-1.8,0,.75,.9,.81,navy)
		b(0,-2.16,0,2.84,.48,1.43,body)
		disc(0,.39,0,2.01,.71,body)
		disc(0,.39,.39,1.81,.16,ink)
		ring(0,.39,.5,1.15,.095,14,deep)
		for j=1,4 do
			local a=j*pi/2
			b(1.42*cos(a),.39+1.42*sin(a),.53,.63,.1,.11,ice,a)
		end
		hinge(0,.39,.64,function(t) return -t end,function()
			b(0,.85,0,.11,1.7,.12,green,0,"lit")
			orb(0,0,0,.19,white)
		end)
		for i=1,3 do
			local u=i*2.14
			local p=orb(.48*i*cos(u),.39+.48*i*sin(u),.67,.17,gold,"lit")
			animate(function(t) p.Transparency=.88*((t+(u-pi/2)/tau)%1) end)
		end
	elseif id==228 then -- Floppy
		b(0,0,0,2.9,3.39,.86,body)
		b(0,.94,.46,1.98,1.53,.22,navy)
		b(.38,.93,.58,.47,1.23,.1,white)
		b(0,-.86,.52,2.41,1.59,.23,white)
		face(0,-.8,.65,.56)
		for _,s in sides do
			hinge(s*1.39,.16,0,function(t) return s*(.13+.28*sin(2*t)) end,function()
				for i=0,2 do
					feather(0,-.41*i,0,1.42-.22*i,.72,-s*(.87+.34*i),ice,white)
				end
			end)
			hover(.86*s,-1.89,0,.17,s,function() b(0,0,0,.66,.42,.71,gold) end)
		end
	elseif id==229 then -- Sharkbyte
		b(0,.16,0,2.75,1.98,2.21,body)
		b(0,-.41,.84,2.51,.64,1.47,light)
		b(0,-.85,.64,2.11,.45,1.5,ink)
		for i=-2,2 do feather(.39*i,-.69,1.44,.37,.31,pi,white,white) end
		feather(0,1.04,-.35,1.47,1.58,-.34,deep,ice)
		for _,s in sides do
			b(.83*s,.47,1.15,.69,.22,.21,ink,s*.27)
			orb(.73*s,.46,1.27,.1,fire,"lit")
			hinge(1.28*s,-.26,0,function(t) return -s*(1.97+.19*sin(t)) end,function()
				feather(0,0,0,1.56,1,0,deep,light)
			end)
		end
		joint(function(t) return F(0,.32,-1.13)*A(0,.92*sin(t),0)*F(0,0,-.89) end,function()
			b(0,0,0,.69,.73,1.71,deep)
			for _,s in sides do feather(0,0,-.41,1.33,.75,s*pi/2,body,light) end
		end)
	elseif id==230 then -- Hydron
		b(0,0,0,2.61,3.62,2.61,body,0,"glass").Transparency=.62
		for _,s in sides do
			b(0,s*1.96,0,3.2,.51,3.2,navy)
			b(0,s*2.21,0,2.88,.14,2.88,ice,0,"lit")
			for _,q in sides do b(s*1.44,0,q*1.44,.27,3.71,.27,deep) end
		end
		for i=1,22 do
			joint(function(t)
				local a=i*.49+t
				return F(.89*cos(a),.14*(i-11.5),.89*sin(a))*A(0,-a,.2)
			end,function() b(0,0,0,.42,.24,.63,i%4==0 and white or light,0,"lit") end)
		end
	elseif id==231 then -- Aquabox
		b(0,0,0,4.32,3.33,2.52,body,0,"glass").Transparency=.66
		b(0,-1.66,0,4.49,.47,2.84,navy)
		b(0,1.63,0,4.34,.14,2.54,ice,0,"lit")
		for i=-2,2 do
			orb(.74*i,-1.26,.59,.31,i%2==0 and light or white)
			feather(.88*i,-1.4,-.56,1+.26*sin(i),.59,.16*i,green,ice)
		end
		for _,s in sides do
			joint(function(t) return F(.99*s*sin(t),s*.61+.18*cos(t*2),0)*A(0,.75*sin(t),.16*cos(t)) end,function()
				b(0,0,0,1.09,.77,.55,s==1 and gold or pink,.1)
				orb(.29*s,.11,.3,.11,ink)
				feather(-.47*s,0,0,.58,.68,s*pi/2,fire,white)
			end)
			for i=1,3 do
				hover(s*1.67,.83*i-.85,.5,.36,i,function() orb(0,0,0,.13,ice,"lit") end)
			end
		end
	elseif id==232 then -- Crabware
		b(0,-.47,0,2.63,1.44,1.72,body)
		b(0,-.93,.77,2.12,.47,.38,gold)
		for _,s in sides do
			bar(s*.56,.18,s*.74,1.04,0,.21,deep)
			orb(s*.74,1.04,0,.46,white)
			orb(s*.74,1.04,.36,.19,ink)
			bar(1.25*s,0,1.84*s,.82,0,.29,deep)
			disc(1.87*s,1.02,0,.61,.76,fire)
			for _,q in sides do
				hinge(1.87*s+.29*q,1.18,0,function(t) return q*.26*cos(2*t+s) end,function()
					feather(0,0,0,.98,.69,0,body,gold)
				end)
			end
			for i=1,3 do bar(s*.72*i*.54,-1,s*(.42+.59*i),-2.09+.19*i,.23*i,.25,body) end
		end
	elseif id==233 then -- Dewdrop
		orb(0,-.32,0,1.78,body,"glass")
		orb(0,-.32,0,1.32,deep)
		feather(0,.41,0,2.18,3.22,.04,body,light)
		face(0,-.46,1.5,.71)
		orb(-.73,.41,1.49,.3,white,"lit")
		for i=1,6 do
			orbit(0,0,.2,i%2==1 and 2.67 or 2.38,i*pi/3,1,function()
				orb(0,0,0,.15+.04*i,light,"glass")
				orb(0,0,0,.12,ice,"lit")
			end)
		end
	elseif id==234 then -- Bug. The mandibles snap just after the shell opens.
		orb(0,.1,0,1.48,deep)
		disc(0,.12,1.21,.93,.55,ink)
		orb(0,.16,1.47,.56,green,"lit")
		orb(.13,.12,1.91,.26,ink)
		for j=1,9 do
			local a=(j-5)*.59
			hinge(0,0,0,function(t) return a+.16*sin(t+j) end,function()
				bar(0,1.36,0,2.1,0,.24,body)
				b(0,2.2,0,.48,.48,.48,light,.4)
			end)
		end
		for _,s in sides do
			hinge(.46*s,-1,.49,function(t) return s*(.62-.61*pulse(t*2-.82)) end,function()
				bar(0,0,0,-.96,0,.49,body)
				feather(0,-.94,0,.74,.5,2.02*s,light,white)
			end)
		end
	elseif id==235 then -- Fracture. Four floating panes sample different reflections.
		for _,s in sides do
			for _,q in sides do
				local n=s+q*2
				joint(function(t)
					local a=t+.48*n
					return F(s*(1.07+.15*sin(t)),q*1.07,.59*sin(a))*A(.23*sin(a),.21*cos(a),.16*sin(t)*n/3)
				end,function()
					b(0,0,0,1.86,1.88,.41,deep,0,"glass")
					b(.86*s,0,.25,.18,1.93,.16,body)
					b(0,.87*q,.26,1.91,.18,.17,body)
					bar(-.51,-.49,.38,.53,.27,.15,ice,"lit")
					bar(.16,-.45,.49,-.07,.28,.09,white)
					feather(-.34*s,-.69*q,.1,.79,.43,q>0 and pi+.24 or .24,body,pink)
				end)
			end
		end
		b(0,0,-.4,1.36,1.36,.74,fire,pi/4,"lit")
	elseif id==236 then -- Ghostbyte
		b(0,.18,0,3.55,2.66,1.98,body)
		b(0,1.59,0,2.59,.78,1.58,light)
		b(0,2.03,0,1.44,.37,1.15,white)
		b(0,.55,1,3.06,1.11,.22,deep)
		for i=-2,2 do
			hover(.71*i,-1.37,0,.31,1.32*i,function()
				b(0,0,0,.69,1.15,1.74,body)
				b(0,-.68,0,.56,.32,1.51,deep,0,"glass")
			end)
		end
		for _,s in sides do
			b(.72*s,.51,1.18,.39,.69,.19,ice,0,"lit")
			hover(1.98*s,-.28,.27,.42,s,function() b(0,0,0,.79,.71,.83,light,.13) end)
		end
		b(0,-.39,1.05,.51,.28,.19,ink)
		for _,s in sides do b(1.27*s,-.41,1.05,.41,.13,.21,pink) end
	elseif id==237 then -- Spam. Teeth remain attached to the envelope flap.
		b(0,-.26,0,4.14,2.39,.65,body)
		b(0,.37,.38,3.78,1.28,.11,ink)
		for i=-3,3 do feather(.5*i,-.28,.51,.48,.43,0,white,gold) end
		for _,s in sides do
			bar(0,-.5,s*1.96,-1.39,.43,.13,deep)
			b(.85*s,1.19,0,1.33,.79,.69,light)
			b(.85*s,1.52,.19,1.41,.32,.54,fire,s*.37)
			orb(.85*s,1.18,.42,.18,ink)
		end
		joint(function(t) return F(0,.93,.54)*A(-1.28*pulse(t*2),0,0) end,function()
			for i=0,3 do b(0,-.18*i,0,4.18-i*.93,.24,.31,light) end
			for i=-2,2 do feather(.59*i,-.52+.14*math.abs(i),0,.39,.49,pi,white,fire) end
		end)
		hover(0,-1.93,0,.22,0,function() b(0,0,0,.85,.85,.19,ruby,pi/4,"lit") end)
	elseif id==238 then -- Panic
		b(0,-1.53,0,3.86,.79,2.21,ink)
		for i=-2,2 do b(.71*i,-1.53,1.14,.36,.67,.15,gold,-.43) end
		b(0,-.88,0,3.44,.56,2,deep)
		b(0,.31,0,2.64,1.95,1.95,body,0,"glass").Transparency=.65
		for j=-1,1 do
			for _,s in sides do b(1.28*s,.81+.49*j,0,.13,.09,1.55,fire,0,"lit") end
		end
		b(0,1.44,0,2.07,.46,1.67,fire,0,"glass")
		joint(function(t) return F(0,.33,0)*A(0,t*2,0) end,function()
			b(0,0,0,.73,1.71,.66,navy)
			for _,s in sides do b(0,0,.51*s,1.43,1.05,.34,white,0,"lit") end
		end)
		for _,s in sides do
			hinge(1.47*s,.77,0,function(t) return -s*(.47+.47*pulse(2*t)) end,function()
				b(0,.6,0,.29,.85,.39,body)
				orb(0,1.25,0,.18,gold,"lit")
			end)
		end
	elseif id==239 then -- Scanner. The beam and carriage share a rail.
		for _,s in sides do
			b(s*1.82,0,0,.39,4.35,.67,navy)
			for _,q in sides do
				b(1.51*s,2.11*q,.13,1.31,.41,.76,body)
				orb(1.82*s,2.11*q,.57,.16,white,"lit")
			end
		end
		b(0,0,0,2.82,3.32,.37,deep,0,"glass")
		for i=-4,4 do b(.29*i,0,.25,.14+.05*cos(3*i),2.1+.44*cos(7*i),.12,light) end
		joint(function(t) return F(0,1.69*sin(t),.51) end,function()
			for _,s in sides do
				b(1.88*s,0,0,.73,.68,1.24,deep)
				disc(1.88*s,0,.67,.22,.11,fire,"lit")
			end
			b(0,0,0,3.11,.09,.13,white,0,"lit")
			b(0,0,-.06,3.08,.24,.13,pink,0,"lit")
		end)
	elseif id==240 then -- Cutter
		hinge(0,0,0,function(t) return -t end,function()
			disc(0,0,0,1.87,.5,deep)
			disc(0,0,.27,1.56,.19,body)
			for j=1,10 do
				local a=j*tau/10
				feather(-1.74*sin(a),1.74*cos(a),0,1.03,1.09,a+.57,fire,gold)
				b(-1.16*sin(a),1.16*cos(a),.38,.16,.51,.13,ink,a+.43)
			end
		end)
		disc(0,0,0,.86,1.16,navy)
		disc(0,0,.59,.56,.21,white,"lit")
		b(0,0,.77,.59,.59,.22,ink,.79)
	elseif id==241 then -- Copper Golem. Steam escapes through a chimney on a shoulder.
		b(0,-.09,0,2.51,1.76,1.54,deep)
		disc(0,0,.81,.72,.26,ink)
		disc(0,0,.96,.53,.12,fire,"lit")
		for i=-1,1 do b(.26*i,0,1.06,.12,1,.14,navy) end
		hover(0,1.49,.11,.08,0,function()
			b(0,0,0,2.11,1.26,1.35,body)
			b(0,.59,0,2.36,.22,1.59,gold)
			b(0,0,.73,1.82,.48,.19,ink)
			for _,s in sides do b(s*.48,0,.86,.43,.21,.12,ice,-s*.13,"lit") end
		end)
		for _,s in sides do
			hover(.69*s,-1.42,0,.16,pi/2*s,function()
				b(0,0,0,.76,1.07,.88,navy)
				b(0,-.55,.18,1.11,.74,1.56,body)
			end)
			hinge(1.62*s,.38,0,function(t) return .24*s+.19*sin(t) end,function()
				b(0,0,0,.99,.96,1.37,body)
				b(0,-.71,0,.61,.89,.73,ink)
				b(0,-1.39,.11,.97,.94,1.19,deep)
				b(0,-1.1,.11,1.03,.22,1.25,gold)
			end)
		end
		b(-1.55,1.24,-.26,.5,1.48,.5,navy)
		for i=1,3 do
			local p=orb(-1.55,2.09,0,.15+i*.053,light,"glass")
			animate(function(t)
				local q=(t+i/3)%1
				move(p,F(-1.56-.34*q,2.05+.71*q,-.26))
				p.Transparency=q
			end)
		end
	elseif id==242 then -- Foundry. A suspended ladle tips toward the mould.
		b(0,-2.03,0,3.86,.5,2.11,navy)
		b(.46,-1.56,0,2.4,.51,1.72,deep)
		b(.46,-1.25,0,2.18,.21,1.39,gold,0,"lit")
		for _,s in sides do
			b(1.93*s,0,-.53,.39,3.97,.53,deep)
			b(1.93*s,0,-.24,.14,3.57,.14,body)
		end
		b(0,2.12,-.49,4.31,.54,.79,navy)
		for i=-3,3 do b(.53*i,2.12,-.04,.24,.46,.12,gold,-.31) end
		b(-.7,1.71,-.53,.39,.73,.45,navy)
		hinge(-.72,.89,0,function(t) return -.33-.83*pulse(t) end,function()
			b(0,-.1,0,1.91,1.13,1.32,deep)
			b(0,.44,0,2.15,.28,1.51,fire)
			b(0,.67,0,1.93,.19,1.35,gold,0,"lit")
			disc(0,0,.68,.39,.19,ink)
		end)
		for i=1,6 do
			local p=orb(.47,-i*.18,0,.18,gold,"lit")
			animate(function(t)
				local q=(i/6+3*t)%1
				move(p,F(.41+.26*q,.31-1.6*q*q,0))
				p.Transparency=1-pulse(tau*t-.48*q)
			end)
		end
	elseif id==243 then -- Reflex. The forewings and hindwings beat out of phase.
		for i=1,6 do
			orb(0,.49-.41*i,0,.46-.039*i,i%2==0 and body or deep)
		end
		orb(0,1.14,0,.77,body)
		for _,s in sides do
			orb(.43*s,1.39,.43,.36,gold,"glass")
			orb(.43*s,1.39,.73,.16,ink)
			bar(.29*s,1.79,.65*s,2.37,0,.1,navy)
			orb(.65*s,2.37,0,.15,ice,"lit")
			for _,q in sides do
				joint(function(t) return F(s*.23,.47*q,0)*A(0,s*.71*sin(3*t+q*.5),q*s*.37) end,function()
					b(1.18*s,0,0,2.04,.82,.22,light,0,"glass")
					b(2.28*s,0,0,.53,.54,.22,body,.79,"glass")
					bar(0,0,2.43*s,0,.16,.085,ice,"lit")
					for i=1,3 do bar(i*.55*s,0,(i*.55+.33)*s,.37*q,.13,.06,body) end
				end)
			end
		end
	elseif id==244 then -- Lens
		for _,s in sides do
			bar(0,-.31,1.47*s,-2.13,0,.29,deep)
			b(s*1.47,-2.14,0,.76,.35,.72,ink)
		end
		bar(0,-.39,0,-2.31,-.5,.29,navy)
		hinge(-.23,.57,.12,function(t) return .51+.23*cos(t) end,function()
			b(0,0,0,3.31,1.38,1.46,deep)
			for i=-1,1 do b(.73*i,0,0,.17,1.54,1.64,light) end
			b(-1.77,0,0,.55,.71,.74,ink)
			b(1.66,0,0,.54,1.83,1.88,body)
			disc(1.39,.08,.98,.69,.15,ink)
			disc(1.39,.08,1.09,.55,.16,ice,"glass")
			orb(1.26,.31,1.24,.13,white,"lit")
			for i=1,3 do b(i*.18-.69,-.47,.76,.09,.19,.11,gold) end
			b(-.94,.83,0,1.19,.36,.33,navy)
			b(-1.51,.83,0,.31,.51,.51,body)
		end)
		disc(-.23,-.14,.8,.42,.24,gold)
		disc(-.23,-.14,.97,.2,.16,navy)
	elseif id==245 then -- Spinwing
		b(-.41,0,0,2.85,1.92,1.91,body)
		b(-1.48,.13,.49,1.21,1.23,1.23,ice,0,"glass")
		b(-.29,.21,.99,.87,.96,.18,navy)
		b(-.29,.21,1.09,.68,.79,.13,light)
		b(1.49,.23,0,1.71,.58,.71,deep,.19)
		b(2.13,.62,0,.53,1.41,.84,gold,.29)
		for _,s in sides do bar(-.29+s*.59,-.76,-.29+s*1.05,-1.43,.57,.17,ink) end
		b(-.41,-1.49,.57,3.43,.19,.26,gold)
		for i=1,3 do b(.36+.24*i,.41,.99,.14,.56,.11,navy,.17) end
		b(-.39,-.61,.99,2.04,.21,.17,gold)
		orb(-1.79,-.56,.94,.18,white,"lit")
		orb(2.14,1.43,0,.14,fire,"lit")
		b(-.29,1.28,0,.35,.72,.35,navy)
		joint(function(t) return F(-.21,1.7,0)*A(0,t*2,0) end,function()
			b(0,0,0,4.87,.16,.31,light)
			b(0,0,0,.31,.16,4.87,navy)
			orb(0,0,0,.24,fire,"lit")
		end)
		hinge(2.14,.57,.49,function(t) return 2*t end,function()
			b(0,0,0,.16,1.34,.19,white)
			b(0,0,0,1.34,.16,.19,fire)
			orb(0,0,.14,.17,ink)
		end)
	elseif id==246 then -- Barometer
		disc(0,0,0,2.21,.99,deep)
		disc(0,0,.51,1.97,.19,white)
		for i=-8,8 do
			local a=i*.27
			local c=i< -4 and body or i>4 and fire or navy
			b(-1.64*sin(a),1.64*cos(a),.65,.15,i%2==0 and .44 or .23,.14,c,a)
		end
		b(0,-1.13,.68,1.39,.47,.18,ink)
		for i=-1,1 do b(.38*i,-1.13,.78,.22,.24,.06,ice,0,"lit") end
		hinge(0,0,.8,function(t) return 1.22*sin(t)+.15*sin(7*t) end,function()
			feather(0,0,0,1.64,.25,0,ruby,fire)
			b(0,-.29,0,.31,.51,.21,fire)
		end)
		disc(0,0,1,.26,.23,gold)
		b(0,2.28,0,.66,.54,.62,navy)
		b(0,2.59,0,.95,.21,.85,body)
	elseif id==247 then -- Bass. A sprung woofer drives the two columns of meters.
		b(0,0,0,3.54,4.14,1.3,deep,-.03)
		b(0,0,.7,3.19,3.88,.21,ink,-.03)
		disc(0,1.13,.97,.64,.31,body)
		disc(0,1.13,1.14,.42,.18,white)
		disc(0,1.13,1.25,.25,.19,navy)
		local function beat(t) return pulse(t*2)+.55*pulse(t*2-1.6) end
		joint(function(t) return F(0,-.64,1+.47*beat(t)) end,function()
			disc(0,0,0,1.21,.61,pink,"lit")
			disc(0,0,.17,1.13,.47,body)
			disc(0,0,.38,.84,.29,navy)
			disc(0,0,.57,.53,.27,light)
			b(0,0,.73,.47,.47,.08,white,pi/4,"lit")
		end)
		for _,s in sides do
			for i=1,7 do
				local p=b(s*1.93,.36*i-1.61,.14,.42,.22,.52,rainbow[i],0,"lit")
				animate(function(t) p.Transparency=(i/8>beat(t*tau+.12*s)+.17) and .8 or 0 end)
			end
			b(s*1.09,-2.16,0,.75,.32,1,ink)
		end
	elseif id==248 then -- Lyre
		b(0,-1.62,0,2.77,.62,.92,deep)
		b(0,-2.07,0,1.69,.55,.69,body)
		for _,s in sides do
			bar(1.11*s,-1.47,1.87*s,-.14,0,.41,body)
			bar(1.87*s,-.14,1.64*s,1.19,0,.37,body)
			bar(1.64*s,1.19,2*s,1.78,0,.34,gold)
			orb(2*s,1.78,0,.29,light)
			orb(1.84*s,-.14,0,.28,pink,"lit")
		end
		bar(-1.68,.82,1.75,1.53,0,.3,deep)
		for i=-3,3 do
			local x=i*.34
			joint(function(t)
				return F(x+.08*sin(t*4)*pulse(t-i*.62),-.17+.1*x,0)
			end,function() b(0,0,0,.09,2.53+.2*x,.12,ice,0,"lit") end)
			orb(x,1.26+.2*x,0,.16,light)
			hover(x,.16,.19,1,i*.62,function() b(0,0,0,.26,.26,.26,rainbow[i+4],.79) end)
		end
	elseif id==249 then -- Crucible. A second, cooler flame follows the first.
		b(0,-2.16,0,2.78,.41,1.71,ink)
		b(0,-1.58,0,.93,.86,.92,gold)
		for i=0,3 do
			b(0,-1.16+.31*i,0,1.38+.71*i,.34,1.16+.31*i,i==3 and body or deep)
		end
		b(0,-.07,0,3.31,.16,1.95,gold,0,"lit")
		for _,s in sides do
			bar(1.73*s,-.16,2.38*s,-.26,0,.24,gold)
			bar(2.38*s,-.26,2*s,-1.07,0,.24,body)
			bar(2*s,-1.07,1.01*s,-.88,0,.27,body)
		end
		for i=-2,2 do
			local hot=i%2==0
			hinge(.51*i,0,hot and .23 or -.39,function(t) return .15*i+.21*sin(2*t+i) end,function()
				feather(0,0,0,2.67-.56*math.abs(i),1.08,0,hot and fire or gold,hot and gold or white)
			end)
			hover(.79*i,1,.46,.74,2*i,function() b(0,0,0,.23,.23,.23,white,.71,"lit") end)
		end
	elseif id==250 then -- Firefly
		orb(0,.96,0,1.04,ink)
		b(0,.33,0,1.48,1.08,1.18,deep)
		orb(0,-.78,0,.95,body,"glass")
		local bulb=orb(0,-1.46,0,.77,gold,"lit")
		animate(function(t) bulb.Transparency=.58*(1-pulse(t*tau*2)) end)
		for _,s in sides do
			orb(s*.46,1.08,.82,.39,ice,"lit")
			bar(.37*s,1.8,.7*s,2.31,0,.12,body)
			orb(.7*s,2.31,0,.19,white)
			joint(function(t) return F(.51*s,.43,0)*A(0,.82*sin(3*t)*s,-s*1.19) end,function()
				feather(0,0,0,2.08,1.13,.18,body,light)
				feather(0,0,-.16,1.92,.81,-.43*s,deep,ice)
			end)
			b(.99*s,-.64,0,.53,1.34,.73,navy,-.16*s)
			hover(1.14*s,-1.36,0,.19,0,function()
				feather(0,0,0,1.05,.51,pi-.16*s,fire,gold)
			end)
		end
	elseif id==251 then -- Downpour
		for j=-2,2 do
			local r=1.18-.19*math.abs(j)
			orb(.94*j,1.14-.21*math.abs(j),0,r,j%2==0 and deep or body)
			orb(.91*j,.47,.51,.63,navy)
			for k=1,2 do
				local x=j*.94+.22*(-1)^k
				local p=b(x,-.86,0,.11,.52,.11,ice,-.19,"lit")
				animate(function(t)
					local q=(t*2+j*.24+k*.5)%1
					move(p,F(x+.36*(.5-q),.04-2.23*q,.24)*A(0,0,-.19))
					p.Transparency=q^3
				end)
			end
		end
		local flash={}
		for i,coords in {{.29,.49,-.48,-.77},{-.48,-.77,.44,-.64},{.44,-.64,-.39,-2.37}} do
			local x,y,u,v=table.unpack(coords)
			flash[i]=bar(x,y,u,v,1.16,.33,gold,"lit")
		end
		animate(function(t)
			local q=.82*(1-pulse(2*t*tau))
			for _,p in flash do p.Transparency=q end
		end)
	elseif id==252 then -- Thunderhead
		hinge(0,0,0,function(t) return -.23+.39*pulse(t) end,function()
			b(0,-.87,0,.49,2.73,.63,ink)
			for i=1,6 do b(0,.39-i*.38,0,.66,.16,.71,i==6 and light or body,.19) end
			b(0,-2.21,0,1.15,.39,.87,gold)
			b(0,1.08,0,3.14,1.45,1.63,navy)
			for _,s in sides do
				b(1.53*s,1.08,0,.49,1.82,1.91,body)
				b(1.82*s,1.08,0,.21,1.61,1.77,light,0,"lit")
				b(1.01*s,1.08,.81,.21,1.3,.16,deep)
			end
			b(0,1.08,.94,1.21,1.21,.27,gold,.78)
			b(0,1.08,1.09,.77,.77,.17,white,.78,"lit")
			for i=-2,2 do
				local x=i*.47
				bar(x,1.77,x+.19,2.21,.27,.11,ice,"lit")
				bar(x+.19,2.21,x-.11,2.48,.27,.11,white,"lit")
			end
		end)
	elseif id==253 then -- Folio. A turning leaf carries a constellation across the spine.
		b(0,0,0,.36,3.74,.81,gold)
		for _,s in sides do
			b(s*1.1,.15,0,2.15,3.46,.39,deep,.14*s)
			b(s*1.05,.18,.26,1.85,3.04,.28,light,.14*s)
			for j=-2,2 do
				b(s*1.06,.22+.44*j,.44,1.19+.23*sin(j),.13,.09,deep,.14*s)
			end
			b(s*1.43,-1.39,.49,.33,1.25,.14,fire,.14*s)
			feather(s*1.51,-1.94,.5,.49,.38,pi+.14*s,ruby,fire)
		end
		joint(function(t) return F(0,0,.49)*A(0,-pi*(.5+.5*cos(t)),0) end,function()
			b(.88,0,0,1.76,3.01,.12,navy)
			for _,s in sides do
				for i=1,5 do
					local x,y=.89+.49*sin(2*i),i*.5-1.52
					orb(x,y,.1*s,.12,gold,"lit")
					if i>1 then bar(x,y,.89+.49*sin(2*i-2),y-.5,.09*s,.05,ice,"lit") end
				end
			end
		end)
	elseif id==254 then -- Owlbyte. Head pans while the wing feathers flutter.
		orb(0,-.62,0,1.48,deep)
		orb(0,-.82,.64,.99,light)
		for _,s in sides do
			b(.61*s,-2.04,.43,.69,.36,.91,gold)
			hinge(s*.94,.01,-.12,function(t) return s*(.34+.32*cos(t)) end,function()
				for j=0,2 do feather(j*.29*s,0,-j*.21,1.73-j*.13,.84,pi+.13*s*j,body,ice) end
			end)
		end
		joint(function(t) return F(0,.74,.19)*A(0,.55*sin(t),.13*sin(2*t)) end,function()
			b(0,0,0,2.72,1.69,1.62,navy)
			for _,s in sides do
				feather(.79*s,.54,0,1.13,.95,-.49*s,deep,light)
				disc(.69*s,.07,.87,.69,.31,body)
				disc(.69*s,.07,1.07,.54,.14,gold,"lit")
				orb(.69*s,.07,1.19,.33,ink)
				orb(.69*s-.12,.21,1.48,.09,white)
			end
			feather(0,-.32,1.24,.5,.59,pi,gold,fire)
		end)
	elseif id==255 then -- Probe. Solar arrays track the star.
		b(0,0,0,1.51,2.29,1.51,white)
		b(0,0,.79,1.21,1.26,.24,navy)
		disc(0,0,.99,.43,.26,body,"glass")
		orb(0,0,1.07,.21,ice,"lit")
		for _,s in sides do
			bar(.56*s,0,2.47*s,0,0,.21,gold)
			joint(function(t) return F(s*1.87,0,0)*A(.89*sin(t),0,0) end,function()
				b(0,0,0,1.43,2.18,.19,deep)
				for i=-1,1 do
					for _,q in sides do b(.32*q,.66*i,.12,.58,.58,.13,body) end
				end
			end)
			b(.46*s,-1.42,0,.43,.72,.43,ink)
			hover(.46*s,-1.96,0,.19,s,function() b(0,0,0,.26,.81,.24,ice,0,"lit") end)
		end
		hinge(0,1,0,function(t) return .86*sin(t) end,function()
			bar(0,0,0,1.33,0,.15,navy)
			for j=-2,2 do b(.41*j,.48+.1*j*j,0,.47,.2,.79,body,.39*j) end
			orb(0,1.39,0,.19,fire,"lit")
		end)
	elseif id==256 then -- Sail
		bar(0,-1.26,0,2.39,0,.19,navy)
		orb(0,2.46,0,.21,white,"lit")
		for j=1,7 do
			local q=j/7
			joint(function(t) return F(0,2.38-3.18*q,.36*sin(t+q*2))*A(0,.28*sin(t+q*2),0) end,function()
				b(1.06*q,0,0,2.11*q,.47,.21,j%2==1 and body or light)
				b(-.95*q,0,0,1.78*q,.46,.22,j%2==1 and white or ice)
			end)
		end
		b(0,-1.23,0,4.47,.38,1.31,deep)
		b(0,-1.67,0,3.44,.55,1.16,navy)
		for j=-2,2 do disc(.61*j,-1.66,.61,.13,.11,gold,"lit") end
		for i=-2,2 do hover(i*.84,-2.2,0,.19,i,function() b(0,0,0,.78,.14,.43,ice,.13,"lit") end) end
	elseif id==257 then -- Hourglass
		for _,s in sides do
			b(0,2.07*s,0,3.54,.48,1.71,deep)
			b(0,2.33*s,0,3.18,.16,1.53,gold,0,"lit")
			b(1.55*s,0,0,.21,3.78,.41,body)
			for _,q in sides do
				bar(.19*q,0,1.18*q,1.72*s,0,.19,ice,"glass")
				orb(1.51*s,2.11*q,.95,.17,light)
			end
			for i=1,3 do
				b(0,s*(1.71-.19*i),0,2.02-i*.49,.22,.69,i==1 and deep or body)
			end
		end
		for i=1,10 do
			local p=b(0,0,0,.16,.16,.16,i%2==0 and white or gold,.7,"lit")
			animate(function(t)
				local y=2.75*((t+i/10)%1-.5)
				move(p,F(.57*y*sin(i*2.7),y,.41)*A(0,t*tau,.79))
			end)
		end
	elseif id==258 then -- Timekeeper
		disc(0,1,0,1.19,.87,deep)
		disc(0,1,.54,.99,.34,navy)
		for i=1,12 do
			local a=i*pi/6
			b(-.81*sin(a),1+.81*cos(a),.77,.08,.19,.09,gold,a,"lit")
		end
		for j=1,2 do
			hinge(0,1,.86+.13*j,function(t) return -t*j+.75*j end,function()
				b(0,.29,0,.12,j==1 and .57 or .88,.12,white,0,"lit")
			end)
		end
		b(0,-.71,0,1.12,1.31,.79,ink)
		b(0,-.55,.61,.68,.68,.21,gold,.79)
		for _,s in sides do
			feather(.62*s,-.04,0,2.51,1.46,pi+.26*s,body,light)
			hinge(.94*s,.19,-.32,function(t) return -s*(.92+.19*cos(t)) end,function()
				for i=0,2 do feather(.27*i*s,0,0,1.59-.19*i,.6,-.3*i*s,body,ice) end
			end)
			orb(1.28*s,-.61,.19,.31,white,"lit")
		end
	elseif id==259 then -- Devourer
		orb(0,0,0,1.51,"070418")
		ring(0,0,-.14,1.61,.19,18,gold,"lit")
		for i=1,19 do
			joint(function(t)
				local a=i*tau/19+t
				return A(0,0,.33)*F(2.51*cos(a),.61*sin(a),1.96*sin(a))*A(.19,-a,.14*cos(a))
			end,function() b(0,0,0,.44,.27,.87,i%3==0 and pink or body,0,"lit") end)
		end
		for j=1,5 do
			local p=b(0,0,0,.31,.31,.31,white,.79,"lit")
			animate(function(t)
				local q=(t+.2*j)%1
				local a=tau*(q+j/5)
				local r=2.98-1.92*q
				move(p,F(cos(a)*r,sin(a)*r,.51)*A(.41,0,a))
				p.Transparency=1-math.min(1,8*q)
			end)
		end
	elseif id==260 then -- Wormhole. Nested open frames fold into the mouth.
		for i=1,6 do
			local q=i/6
			joint(function(t)
				return F(.59*(1-q)*cos(t),.69*(1-q)*sin(t),2.93*(q-.5))*A(0,0,t+.21*i)
			end,function()
				local r=.32+q*1.88
				for j=1,6 do
					local a=j*pi/3
					b(-r*sin(a),r*cos(a),0,1.15*r,.19,.18,i%2==0 and body or deep,a,i%2==0 and "lit" or nil)
				end
				orb(0,r,.12,.16,white,"lit")
			end)
		end
		orb(0,0,-1.51,.59,ink)
	elseif id==261 then -- Shadow
		disc(0,.62,-.31,1.55,.21,fire,"lit")
		disc(0,.62,-.13,1.36,.22,"06051C")
		b(0,.2,.63,1.66,1.66,.89,deep,.79)
		for _,s in sides do
			feather(.59*s,.82,.56,1.09,.58,-.51*s,ink,body)
			b(.42*s,.24,1.12,.51,.16,.12,fire,.31*s,"lit")
			joint(function(t) return F(.66*s,0,.52)*A(0,.64*s*sin(t),-.76*s) end,function()
				for j=0,2 do
					bar(0,0,.47*j*s,-.47*j,0,.31,deep)
					feather(.47*j*s,-.47*j,0,2.37-.49*j,1.19,-.63*s,ink,body)
				end
			end)
		end
		for j=1,7 do
			joint(function(t) return F(.063*j*sin(2*t-.42*j),-.47-.29*j,.53) end,function()
				orb(0,0,0,.32-.022*j,j==7 and fire or deep,j==7 and "lit" or nil)
			end)
		end
	elseif id==262 then -- Conductor. The baton cues a row of floating terminals.
		b(0,-.24,0,1.29,1.89,.94,deep)
		b(0,-.13,.53,.74,1.33,.16,light)
		b(0,1.04,0,1.94,1.32,1.19,body)
		b(0,1.01,.61,1.66,.86,.21,ink)
		b(0,1.83,0,2.14,.28,1.38,ink)
		b(0,2.16,0,1.44,.55,1.23,navy)
		b(0,2.03,0,1.46,.21,1.25,gold)
		for _,s in sides do
			b(.39*s,1.01,.76,.17,.42,.09,ice,0,"lit")
			b(.21*s,.31,.71,.37,.31,.22,fire,.43*s)
			hinge(.56*s,.16,0,function(t) return s*(.4*sin(t*2+.45*s)+.17) end,function()
				bar(0,0,.96*s,0,0,.32,navy)
				orb(.99*s,0,0,.31,white)
				if s==1 then
					bar(.99,0,1.45,1.32,0,.12,gold)
					orb(1.45,1.32,0,.17,ice,"lit")
				end
			end)
		end
		for j=-3,3 do
			hover(.61*j,-1.89+.033*j*j,.61,.32,j*1.17,function()
				b(0,0,0,.51,.83,.57,navy)
				b(0,.35,0,.53,.14,.61,ice,0,"lit")
				b(0,-.14,.31,.23,.23,.11,gold,.78)
			end)
		end
	elseif id==263 then -- Datatree. Binary forks carry disks of storage.
		b(0,-2.16,0,3.54,.37,1.91,navy)
		b(0,-1.93,0,2.86,.13,1.37,green,0,"lit")
		b(0,-1.31,0,.68,1.21,.68,deep)
		for _,s in sides do
			bar(0,-.91,1.05*s,.13,0,.51,deep)
			for _,q in sides do
				local x=1.05*s
				local k=x+.61*q
				bar(x,.13,k,.83,0,.34,body)
				bar(k,.83,k,1.18,0,.28,body)
				hover(k,1.26+.54*(s~=q and 1 or 0),0,.12,k,function()
					b(0,0,0,1.03,1.04,.99,body,.18*k)
					b(0,0,.51,.74,.71,.19,navy,.18*k)
					orb(.12,.06,.65,.16,green,"lit")
					b(.21,.67,0,.55,.48,.61,light,.41)
				end)
				local p=orb(0,0,.32,.12,white,"lit")
				animate(function(t)
					local a=(t+.21*k)%1
					local u=math.min(1,a*2)
					local v=math.max(0,a*2-1)
					move(p,F(x*u+.61*q*v,-.91+1.04*u+.72*v,.26))
				end)
			end
		end
	elseif id==264 then -- Cardio. Faceted double pumps and a moving EKG dot.
		for _,s in sides do
			joint(function(t) return F(s*(.64+.16*pulse(t*2)),.21,0)*A(0,0,-s*.64) end,function()
				b(0,0,0,1.94,3.58,1.46,deep)
				b(0,.31,.61,1.71,2.81,.59,body)
				b(0,1.64,.07,1.34,.73,1.34,body)
				b(.39*s,1.07,.93,.31,.63,.11,pink,0,"lit")
				b(.86*s,.19,.69,.15,1.91,.37,ruby)
				orb(.65*s,1.31,.91,.16,white,"lit")
			end)
		end
		local nodes={{-2.39,0},{-1.42,0},{-.89,.71},{-.39,-1.08},{.16,1.33},{.77,-.49},{1.17,0},{2.39,0}}
		for i=2,#nodes do
			local a,c=nodes[i-1],nodes[i]
			bar(a[1],a[2],c[1],c[2],1.22,.13,white,"lit")
		end
		local p=orb(0,0,1.27,.23,gold,"lit")
		animate(function(t)
			local q=(t*2%1)*(#nodes-1)
			local i=math.floor(q)+1
			local a,c=nodes[i],nodes[i+1]
			local u=q%1
			move(p,F(a[1]+(c[1]-a[1])*u,a[2]+(c[2]-a[2])*u,1.3))
		end)
	elseif id==265 then -- Bastion. Base plates suspend two relay spires.
		for i=1,3 do b(0,-.81-.44*i,0,5.04-i*.91,.42,3.01-i*.57,i==1 and body or deep) end
		b(0,-.42,0,3.71,1.33,1.49,navy)
		b(0,-.54,.81,.94,1.27,.24,ink)
		for i=-1,1 do b(.27*i,-.41,.99,.1,1.03,.12,gold) end
		for _,s in sides do
			b(1.49*s,.26,0,1.04,2.43,1.25,body)
			for i=0,2 do b(1.49*s,-.62+i*.72,.69,.38,.42,.23,ice,0,"lit") end
			b(1.49*s,1.37,0,1.27,.29,1.47,deep)
			feather(1.49*s,1.51,0,.89,1.23,0,navy,light)
			orb(1.49*s,2.36,0,.14,gold,"lit")
		end
		for i=1,4 do
			local p=orb(0,0,0,.13,ice,"lit")
			animate(function(t)
				local x=2*((t+.25*i)%1)-1
				move(p,F(1.49*x,1.91+.43*x*x,0))
			end)
		end
		hover(0,.91,.21,.23,0,function()
			b(0,0,0,.87,.87,.82,deep,.79)
			b(0,0,.43,.48,.48,.19,ice,.79,"lit")
		end)
	elseif id==266 then -- Weaver
		for _,s in sides do
			b(1.93*s,0,0,.34,3.71,.56,navy)
			b(0,1.9*s,0,4.41,.45,.69,deep)
			b(0,2.13*s,0,3.71,.14,.49,body,0,"lit")
			for _,q in sides do disc(1.93*q,1.9*s,.38,.31,.23,gold) end
		end
		for i=-4,4 do
			local c=i%2==0 and body or pink
			local p=b(.37*i,0,0,.19,3.38,.16,c)
			animate(function(t)
				move(p,F(.37*i,0,.29*cos(t*tau+i*pi)))
			end)
		end
		for j=1,4 do
			for i=-1,1 do
				b(1.06*i,-1.89+.28*j,.37,.91,.19,.15,(j+i)%2==0 and light or deep)
			end
		end
		joint(function(t) return F(1.31*sin(t),.11+.31*cos(t*2),.63)*A(0,0,.28*cos(t)) end,function()
			b(0,0,0,.92,.44,.51,white)
			for _,s in sides do feather(.35*s,0,0,.49,.42,-s*pi/2,gold,white) end
		end)
	elseif id==267 then -- Lighthouse. A rotating lamp passes the portholes.
		b(0,-2.11,0,3.59,.48,2.12,navy)
		b(0,-1.82,0,2.81,.37,1.89,deep)
		for i=1,6 do
			local w=1.99-.11*i
			b(0,-1.81+.43*i,0,w,.44,w,i%2==1 and body or white)
			if i==1 or i==4 then disc(0,-1.81+.43*i,w*.5,.17,.14,navy) end
		end
		b(0,.87,0,2.23,.26,2.21,deep)
		for _,s in sides do
			for _,q in sides do b(.67*s,1.39,.67*q,.16,.91,.16,navy) end
		end
		b(0,1.94,0,1.83,.24,1.82,fire)
		b(0,2.21,0,1.14,.36,1.14,deep)
		orb(0,2.51,0,.24,gold)
		joint(function(t) return F(0,1.41,0)*A(0,t,0) end,function()
			orb(0,0,0,.47,white,"lit")
			for i=1,5 do
				b(0,0,.44*i,.25+.16*i,.21+.17*i,.39,gold,0,"lit").Transparency=.21+.11*i
			end
		end)
		for i=-2,2 do hover(i*.81,-1.88,1.21,.17,i,function() b(0,0,0,.77,.21,.34,ice,.17,"lit") end) end
	elseif id==268 then -- Abyss. The lure swings over a hinged lower jaw.
		orb(-.13,-.31,0,1.68,deep)
		b(-.15,-.41,1.32,2.73,1.27,.49,ink)
		for _,s in sides do
			orb(-.12+.81*s,.48,1.36,.41,body)
			orb(-.12+.81*s,.49,1.69,.22,ice,"lit")
			feather(1.16*s,-.27,0,1.37,1.29,-s*1.78,navy,light)
		end
		for i=-3,3 do feather(.37*i-.12,.14,1.63,.43,.27,pi,light,white) end
		joint(function(t) return F(-.14,-1.24,1.23)*A(.79*pulse(t),0,0) end,function()
			b(0,0,0,2.66,.49,1.16,body)
			for j=-2,2 do feather(j*.43,.21,.48,.47,.29,0,white,gold) end
		end)
		hinge(-.69,.97,.4,function(t) return .24*sin(t) end,function()
			bar(0,0,.11,1.16,0,.17,body)
			bar(.11,1.16,1.14,1.28,0,.17,body)
			bar(1.14,1.28,1.46,.78,0,.17,light)
			orb(1.46,.68,0,.35,green,"lit")
		end)
	elseif id==269 then -- Manta
		b(0,.12,0,1.48,2.61,.91,body)
		orb(0,1.18,0,.88,deep)
		face(0,1.26,.78,.4)
		for _,s in sides do
			bar(.46*s,1.62,1.15*s,2.11,0,.23,body)
			orb(1.15*s,2.11,0,.22,pink,"lit")
			joint(function(t) return F(.52*s,.31,0)*A(0,.66*sin(t)*s,0) end,function()
				for i=1,5 do
					local x=i*.39*s
					local h=2.86-.43*i
					b(x,i*.15,0,.47,h,.43,i%2==0 and light or body,-s*.19)
					orb(x+.06*s,i*.15+.18,.26,.12,white,"lit")
					orb(x-.04*s,i*.15+.43*h,0,.19,pink)
				end
			end)
		end
		for i=1,6 do
			joint(function(t) return F(i*.072*sin(t-i*.68),-1.11-i*.26,0) end,function()
				orb(0,0,0,.31-i*.022,i==6 and pink or deep)
			end)
		end
	elseif id==270 then -- Pearl. The nacre is exposed as the two valves open.
		for _,s in sides do
			joint(function(t)
				return F(0,-.87,0)*A(.58+s*(.67+.34*cos(t)),0,0)
			end,function()
				for i=-4,4 do
					local a=i*.26
					local len=2.93-.13*math.abs(i)
					local f=A(0,0,a)*F(0,len*.5,0)
					drawPart("Rib",f,.53,len,.37,i%2==0 and body or light)
					local x,y=-len*sin(a),len*cos(a)
					orb(x,y,0,.29,i%2==0 and pink or white)
				end
			end)
		end
		b(0,-1.39,-.61,1.69,.66,1.27,deep)
		for i=-2,2 do orb(i*.49,-1.74+.11*math.abs(i),0,.37,pink) end
		joint(function(t) return F(0,.23+.47*cos(t),1.15) end,function()
			orb(0,0,0,.94,white)
			orb(-.31,.41,.76,.22,ice,"lit")
		end)
	elseif id==271 then -- Octobyte
		orb(0,.86,0,1.49,body)
		b(0,.38,1.14,2.27,.91,.64,deep)
		for _,s in sides do
			orb(s*.51,.42,1.46,.31,white,"lit")
			orb(s*.51,.42,1.71,.16,ink)
			b(s*1.27,1.23,0,.47,.59,.79,light,.23*s)
		end
		for j=1,8 do
			local a=tau*j/8
			for i=1,5 do
				local q=i/5
				joint(function(t)
					local wave=sin(t*2+a+i*.63)
					local u=.86+q*1.44+.19*wave
					return F(cos(a)*u,-.04-2.16*q+.28*wave,sin(a)*u)*A(0,.31,wave*.47)
				end,function()
					local d=.81-.39*q
					b(0,0,0,d,d+.17,d,i==5 and pink or i%2==0 and body or deep,.13,i==5 and "lit" or nil)
				end)
			end
		end
	elseif id==272 then -- Zeppelin
		for j=-3,3 do
			local r=1.42-.089*j*j
			local p=b(.67*j,.67,0,.73,r*2,r*2,j%2==0 and white or body)
			p.Shape=Enum.PartType.Cylinder
		end
		for _,s in sides do
			bar(.66*s,-1.26,1.51*s,-.16,.33,.13,deep)
			b(.59*s,-1.41,0,.42,.33,.41,gold)
			feather(1.77,.67,0,1.29,.87,-pi/2+s*1.08,deep,fire)
		end
		b(0,-1.63,0,2.11,.96,1.17,deep)
		b(0,-2.11,0,1.73,.19,1.06,navy)
		for i=-1,1 do b(i*.59,-1.53,.61,.42,.48,.13,ice,0,"lit") end
		for _,s in sides do
			hinge(s*1.31,-1.66,.46,function(t) return 3*t*s end,function()
				b(0,0,0,.18,1.25,.19,white)
				orb(0,0,.12,.17,navy)
			end)
		end
	elseif id==273 then -- Windmill
		b(0,-1.54,0,3.71,.48,2.45,body)
		for i=-2,2 do orb(.64*i,-2+.09*i*i,0,.61,light) end
		b(0,-.21,0,1.77,2.44,1.54,white)
		b(0,-.87,.81,.69,.91,.22,deep)
		disc(0,.37,.91,.41,.25,navy)
		for i=1,3 do b(0,.8+i*.29,0,2.89-i*.61,.39,1.82,fire) end
		hinge(0,.37,1.13,function(t) return t end,function()
			for i=1,4 do
				local a=i*pi/2
				local x,y=-sin(a),cos(a)
				bar(0,0,2.09*x,2.09*y,0,.19,deep)
				b(1.43*x+.31*y,1.43*y-.31*x,0,.61,1.38,.15,gold,a)
				for k=1,3 do
					local r=.69+k*.36
					b(r*x+.31*y,r*y-.31*x,.11,.58,.11,.09,white,a)
				end
			end
			orb(0,0,.17,.31,body)
		end)
	elseif id==274 then -- Cloudwalker
		for i=-2,2 do
			local r=1.16-.17*math.abs(i)
			orb(.81*i,1.19-.17*math.abs(i),0,r,i%2==0 and white or light)
		end
		b(0,.33,0,3.14,.57,1.49,body)
		b(0,.82,.99,1.94,.76,.42,ink)
		for _,s in sides do
			b(.43*s,.82,1.27,.29,.41,.14,ice,0,"lit")
			joint(function(t)
				local q=sin(t)*s
				return F(s*.85,-.37+.22*q,.57*cos(t)*s)*A(-q*.46,0,.11*s)
			end,function()
				b(0,0,0,.51,1.16,.51,navy)
				disc(0,-.46,0,.41,.65,gold)
				b(0,-.98,0,.59,.91,.71,deep)
				b(0,-1.54,.23,1.11,.69,1.43,body)
				b(0,-1.84,.23,1.16,.17,1.51,white)
			end)
		end
		for j=1,4 do
			local p=orb(0,0,0,.17,ice,"lit")
			animate(function(t)
				local q=(t+j*.25)%1
				move(p,F(1.81*(-1)^j,-1.99*q,0))
				p.Transparency=q*q
			end)
		end
	elseif id==275 then -- Skybound
		hinge(0,.51,0,function(t) return .27*sin(t) end,function()
			for j=1,4 do
				local c=({gold,body,ice,deep})[j]
				feather(0,0,0,j%2==1 and 2.13 or 1.87,2.19,j*pi/2,c,white)
			end
			b(0,0,0,1.86,1.86,.45,body,.79)
			face(0,0,.23,.39)
			orb(0,-.42,.34,.19,white)
		end)
		for j=1,6 do
			joint(function(t) return F(.71*sin(t-.46*j),-.73-.31*j,.16)*A(0,0,.31*cos(t-.46*j)) end,function()
				b(0,0,0,.14,.51,.19,white)
				if j%2==0 then
					for _,s in sides do b(.31*s,0,0,.49,.34,.22,j==2 and body or gold,.37*s) end
				end
			end)
		end
	elseif id==276 then -- Aviator
		b(0,.17,0,1.34,1.24,2.95,body)
		b(0,.46,-1.41,.44,1.83,1.04,deep,.09)
		b(0,.38,-1.57,2.45,.19,.92,fire)
		b(0,.99,-.29,1.04,.57,.93,ice,0,"glass")
		for _,s in sides do
			b(0,.21+1.13*s,.12,4.83,.23,1.34,s==1 and body or deep)
			for _,q in sides do
				bar(s*1.72,-.83,s*1.72,1.27,q*.49,.14,gold)
				b(2.19*s,.21+q*1.13,.11,.25,.27,1.37,white)
			end
			bar(s*.32,-.86,s*.74,-1.69,.57,.19,navy)
			disc(.74*s,-1.66,.61,.41,.53,ink)
			disc(.74*s,-1.66,.91,.21,.14,gold)
		end
		disc(0,.13,1.49,.71,.39,navy)
		hinge(0,.13,1.81,function(t) return t*3 end,function()
			for i=1,3 do
				local a=i*tau/3
				b(-.81*sin(a),.81*cos(a),0,.29,1.41,.19,white,a)
				b(-1.41*sin(a),1.41*cos(a),0,.31,.23,.22,fire,a)
			end
			orb(0,0,.11,.27,gold)
		end)
	elseif id==277 then -- Honeybit
		for i=0,4 do
			local w=1.99-.14*(i-1)^2
			b(0,-.11-i*.41,0,w,.44,w*.83,i%2==0 and gold or ink)
		end
		feather(0,-1.84,0,.69,.6,pi,navy,gold)
		b(0,.96,0,2.29,1.59,1.75,body)
		face(0,1.03,.86,.61)
		b(0,.54,.91,.41,.19,.16,ink)
		for _,s in sides do
			bar(.48*s,1.69,.96*s,2.22,0,.14,navy)
			orb(.96*s,2.22,0,.21,gold,"lit")
			b(.81*s,.56,.91,.42,.18,.13,pink)
			joint(function(t) return F(.69*s,.19,-.52)*A(0,s*.71*cos(4*t),s*(.53+.19*sin(4*t))) end,function()
				disc(s*.92,0,0,.88,.22,ice,"glass")
				disc(.82*s,-.96,0,.56,.21,light,"glass")
				bar(0,0,1.52*s,.24,.14,.12,white,"lit")
				bar(0,0,.94*s,-1.13,.14,.12,white,"lit")
			end)
		end
	elseif id==278 then -- Venus. Opposing jaws catch an orbiting light.
		b(0,-1.93,0,2.12,.87,1.64,deep)
		b(0,-1.51,0,2.54,.26,1.98,gold)
		b(0,-.71,0,.46,1.56,.46,body)
		for _,s in sides do
			feather(0,-1.39,0,2.12,1.08,-1.04*s,body,green)
			hinge(0,.13,0,function(t) return -s*(.11+.69*(1-pulse(2*t))) end,function()
				b(.49*s,1.13,0,.84,2.26,1.34,deep)
				b(.17*s,1.14,.28,.54,1.94,1.01,fire)
				b(.34*s,2.21,0,.71,.46,.91,green)
				for i=1,4 do feather(0,.41*i,.79,.43,.27,s*pi/2,white,light) end
				orb(.91*s,1.43,.56,.24,ice,"lit")
			end)
		end
		hover(0,1.73,.91,.76,0,function()
			orb(0,0,0,.22,gold,"lit")
			for _,s in sides do b(.27*s,.21,0,.21,.38,.16,white,-.69*s) end
		end)
	elseif id==279 then -- Spore. The underside of the cap is a luminous gill fan.
		b(0,-1.96,0,2.48,.46,1.87,deep)
		b(0,-.77,0,1.14,2.21,1.15,white)
		face(0,-.72,.59,.31)
		hover(0,.55,0,.16,.4,function()
			b(0,.37,0,4.14,.74,2.85,body)
			b(0,.99,0,3.37,.64,2.54,deep)
			b(0,1.53,0,2.13,.53,1.74,body)
			for i=-3,3 do
				b(.53*i,.01,0,.24,.34,2.39,ice,0,"lit")
				orb(.54*i,.39+.54*(i%2),1.37,.18,white)
			end
			for i=-1,1 do orb(.61*i,1.48,.86,.18,pink,"lit") end
		end)
		for i=1,8 do
			local p=orb(0,0,0,.13,light,"lit")
			animate(function(t)
				local q=(t+i/8)%1
				move(p,F((.87+.97*q)*(-1)^i,.37-2.63*q,.89*sin(.79*i+q*3)))
				p.Transparency=q^3
			end)
		end
	elseif id==280 then -- Hummingbird
		b(.13,.02,0,1.53,2.1,1.34,body,-.61)
		b(.64,-.31,.48,.56,1.14,.62,pink,-.54)
		orb(.86,.91,0,.79,deep)
		orb(1.11,1.06,.64,.19,ink)
		orb(1.14,1.13,.79,.07,white,"lit")
		bar(1.39,.86,2.64,.69,0,.17,navy)
		for i=-1,1 do feather(-.23,-.52,.11*i,1.82,.58,2.57+i*.27,deep,ice) end
		for _,s in sides do
			joint(function(t)
				return F(-.16,.11,.44*s)*A(s*(.35+.65*sin(4*t)),0,.22-.31*cos(4*t))
			end,function()
				for i=1,4 do
					feather(-.14*i,.06*i,-.09*i,2.67-.19*i,.69,.24*i,body,i%2==0 and gold or green)
				end
			end)
		end
		for i=1,3 do
			hover(1.89+.31*sin(i),-.47*i,0,.19,i,function() orb(0,0,0,.13,ice,"lit") end)
		end
	elseif id==281 then -- Bonsai
		b(0,-2.16,0,2.74,.44,1.54,deep)
		b(0,-1.86,0,3.29,.29,1.92,ruby)
		b(0,-1.69,0,2.97,.11,1.76,green)
		local bark="663054"
		bar(-.57,-1.77,.16,-.77,0,.53,bark)
		bar(.16,-.77,-.36,.31,0,.42,bark)
		bar(-.36,.31,.48,1.44,0,.36,bark)
		bar(-.29,.31,-1.53,.61,0,.31,bark)
		bar(.16,-.71,1.37,-.31,0,.31,bark)
		bar(.41,1.32,-.79,1.59,0,.24,bark)
		for i,v in {{-1.42,.77,.71},{1.31,-.11,.76},{.59,1.47,.85},{-.74,1.74,.59}} do
			local x,y,r=table.unpack(v)
			b(x,y,0,2.3*r,.67*r,1.63*r,deep)
			b(x,y+.34*r,0,1.84*r,.78*r,1.36*r,body)
			for j=-1,1 do orb(x+j*r*.66,y+.43*r+.19*cos(j*4),.79*r,.28*r,pink) end
			local p=b(x,y,.94,.24,.28,.13,light,.79)
			animate(function(t)
				local q=(t+.25*i)%1
				move(p,F(x+.56*sin(t*tau+i),y+.51-q*2.39,.91)*A(0,t*tau,t*tau))
				p.Transparency=q*q
			end)
		end
	elseif id==282 then -- Penguin. Feet and flippers counterbalance the waddling body.
		hinge(0,-.46,0,function(t) return .16*sin(2*t) end,function()
			b(0,0,0,2.39,2.57,1.91,navy)
			b(0,-.19,.96,1.91,1.94,.39,white)
			b(0,1.71,0,2.23,1.54,1.79,ink)
			b(0,1.54,.86,1.91,1.12,.23,white)
			face(0,1.67,.98,.46)
			b(0,1.26,1.16,.59,.31,.47,gold)
			b(0,.81,.11,2.48,.42,2.09,fire)
			for i=-1,1 do b(i*.59,.78,1.19,.12,.27,.11,gold,.34) end
			b(.69,.31,1.22,.43,1.01,.22,ruby,.13)
			for _,s in sides do
				hinge(1.11*s,.43,0,function(t) return .53*s+.41*cos(t*2) end,function()
					b(0,-.72,0,.52,1.69,1.15,body)
					b(0,-1.48,0,.46,.47,.86,light)
				end)
			end
		end)
		for _,s in sides do
			hover(.61*s,-1.91,.31,.16,s*pi/2,function() b(0,0,0,.93,.43,1.52,gold) end)
		end
		b(0,-2.31,0,3.47,.31,2.19,ice,0,"glass")
	elseif id==283 then -- Drill
		b(0,1.57,0,2.37,1.13,2.14,navy)
		b(0,2.16,0,2.57,.29,2.27,body)
		b(0,.95,0,2.62,.31,2.36,deep)
		for i=-2,2 do b(.43*i,1.57,1.11,.21,.57,.13,gold,.34,"lit") end
		for _,s in sides do
			b(1.37*s,1.39,0,.46,.61,.73,ink)
			b(1.76*s,1.39,0,.46,1.09,.49,body)
		end
		joint(function(t) return F(0,-.04+.17*sin(2*t),0)*A(0,2*t,0) end,function()
			for i=1,24 do
				local q=i/24
				local a=q*tau*2.67
				local r=1.19-1.15*q
				b(r*cos(a),1.03-3.41*q,r*sin(a),.77-.26*q,.43,.77-.26*q,i%4==0 and white or body,.33,"glass")
			end
			b(0,-.59,0,.53,3.04,.53,ice,0,"lit")
		end)
	elseif id==284 then -- Spire
		b(0,-1.73,0,3.88,.41,2.51,deep)
		for i=-2,2 do feather(.67*i,-1.87,0,.91-.14*math.abs(i),.83,pi,light,ice) end
		for i=-1,1 do
			local x=i*1.35
			local h=i==0 and 3.03 or 1.97
			b(x,h*.5-1.55,0,1.17,h,1.24,body,0,"glass")
			b(x,h-1.57,0,1.31,.23,1.34,deep)
			feather(x,h-1.51,0,1.21,1.31,0,deep,ice)
			for j=0,1 do
				b(x,h-2.06-.69*j,.68,.39,.51,.17,navy)
				b(x,h-2.06-.69*j,.79,.19,.32,.11,white,0,"lit")
			end
		end
		b(0,-1.13,.71,.79,.79,.19,deep)
		for i=1,6 do
			local p=b(0,0,0,.17,.17,.17,white,.79,"lit")
			animate(function(t)
				local a=(t+i/6)*tau
				move(p,F(2.31*cos(a),.41+1.31*sin(a),1.11*sin(a))*A(.21,0,a))
			end)
		end
	elseif id==285 then -- Northstar
		b(0,-1.47,0,1.89,1.56,1.41,deep)
		hinge(0,-.14,.09,function(t) return .19*sin(t) end,function()
			b(0,0,0,2.18,1.91,1.63,body)
			b(0,-.61,.94,1.26,.77,.79,white)
			face(0,.14,.81,.57)
			orb(0,-.49,1.44,.27,fire,"lit")
			for _,s in sides do
				feather(.91*s,.36,0,1.16,.72,-1.06*s,deep,light)
				bar(.53*s,.86,1.32*s,1.47,0,.24,gold)
				bar(1.32*s,1.47,1.41*s,2.52,0,.23,light)
				bar(1.34*s,1.71,2.02*s,2.17,0,.21,light)
				bar(1.32*s,1.47,.91*s,2.16,0,.21,light)
				orb(2.02*s,2.17,0,.16,ice,"lit")
				orb(1.41*s,2.52,0,.16,white,"lit")
			end
		end)
		for j=-2,2 do orb(.41*j,-1.71+.1*j*j,.86,.27,j==0 and gold or white) end
	elseif id==286 then -- Stalactite. The travelling note moves the keys and valves.
		b(0,-1.54,0,4.19,.71,1.31,navy)
		b(0,-2,0,3.91,.31,1.17,deep)
		for j=-4,4 do
			local x=.46*j
			local h=3.76-.43*math.abs(j)
			local beat=function(t) return pulse(t-.69*j) end
			b(x,-1.31+h*.5,0,.39,h,.51,j%2==0 and body or light,0,"glass")
			b(x,h-1.33,0,.43,.21,.61,ice,0,"lit")
			hover(x,h-1.07,0,.11,-.69*j,function() orb(0,0,0,.18,white,"lit") end)
			joint(function(t) return F(x,-1.62-.21*beat(t),.86) end,function()
				b(0,0,0,.41,.34,.57,j%2==0 and white or ink)
				b(0,.21+.51*h,0,.29,.16,.19,gold,0,"lit")
			end)
		end
	elseif id==287 then -- Prism Phoenix
		b(0,.31,0,1.16,1.27,.85,fire,.78)
		b(0,-.33,0,.77,.71,.61,ruby,.78)
		feather(0,.91,.56,1.69,1.23,pi,fire,gold)
		orb(0,1.18,0,.59,gold)
		feather(0,1.14,.66,.54,.67,pi,fire,white)
		feather(0,1.51,0,.91,.46,0,fire,gold)
		for _,s in sides do
			orb(.26*s,1.27,.49,.11,ink)
			joint(function(t) return F(.36*s,.31,0)*A(0,s*.47*sin(t),s*.25*cos(t)) end,function()
				bar(0,0,1.03*s,.49,0,.39,gold)
				for j=1,4 do
					local angle=-s*(.16+.44*j)
					feather(.36*s,.23,-.14*j,2.24-.13*j,1.03,angle,rainbow[j],rainbow[j+1])
				end
			end)
		end
		for j=-2,2 do
			hinge(.17*j,-.46,0,function(t) return pi+.24*j+.23*sin(2*t-j*.34) end,function()
				feather(0,0,0,2.21-.25*math.abs(j),.69,0,rainbow[j+4],rainbow[j+5])
			end)
		end
	elseif id==288 then -- Spectrum Ark. Each of the seven sails has a separate mast.
		b(0,-.71,0,4.63,.43,1.48,navy)
		b(0,-1.13,0,3.74,.49,1.27,deep)
		b(0,-1.56,0,2.54,.44,.87,body)
		b(0,-1.81,0,1.51,.16,.76,ice,0,"lit")
		for i=-3,3 do
			local h=2.93-.29*math.abs(i)
			local x=.56*i
			local c=rainbow[i+4]
			b(x,-.57+h*.5,0,.13,h,.15,gold)
			orb(x,h-.46,0,.13,white,"lit")
			joint(function(t)
				return F(x,h*.5-.51,.11)*A(0,.53*sin(t+i*.56),0)
			end,function()
				b(0,0,0,.51,h-.38,.21,c,0,"glass")
				b(0,.36*h,.13,.51,.13,.13,c,0,"lit")
			end)
			disc(x,-1.11,.69,.14,.1,c,"lit")
			hover(x*.86,-2.09,0,.21,i,function() b(0,0,0,.26,.26,.26,c,.79,"lit") end)
		end
	elseif id==289 then -- Palette
		disc(-.29,.04,-.29,2.21,.64,deep)
		disc(-.29,.04,.06,2,.19,white)
		disc(.63,-.83,.21,.64,.29,ink)
		disc(.63,-.83,.36,.48,.14,body)
		for j=1,7 do
			local a=-.21+j*.69
			local x,y=-.29+1.52*cos(a),.04+1.52*sin(a)
			disc(x,y,.27,.39,.27,rainbow[j])
			orb(x-.12,y+.09,.44,.1,white,"lit")
		end
		joint(function(t)
			local a=.57+.21*sin(t)
			return F(.17+.37*sin(t),.09+.47*sin(2*t),.78)*A(0,0,-a)
		end,function()
			b(0,.85,0,.31,2.89,.38,navy)
			b(0,-.39,0,.49,.76,.53,gold)
			feather(0,-.72,0,1.22,.79,pi,body,pink)
		end)
		for i=1,7 do
			orbit(0,0,.16,2.57,i*tau/7,1,function() orb(0,0,0,.16,rainbow[i],"lit") end)
		end
	elseif id==290 then -- Stained Glass. The central rose turns behind a fixed frame.
		for _,s in sides do
			b(1.91*s,-.56,0,.27,3.47,.51,navy)
			bar(1.91*s,1.14,0,2.61,0,.29,gold)
			bar(1.91*s,1.14,0,2.61,.17,.09,white,"lit")
		end
		b(0,-2.21,0,4.19,.31,.69,deep)
		b(0,-1.36,0,3.64,1.46,.17,body,0,"glass")
		for i=-3,3 do
			b(.49*i,-1.47,.23,.36,1.13,.21,rainbow[i+4],0,"glass")
			orb(.49*i,-1.51,.39,.13,white,"lit")
		end
		ring(0,.44,.23,1.51,.23,12,navy)
		hinge(0,.44,.39,function(t) return t end,function()
			for i=1,7 do
				local a=i*tau/7
				b(-.94*sin(a),.94*cos(a),0,.72,.72,.24,rainbow[i],a+.79,"glass")
				bar(-.19*sin(a),.19*cos(a),-.81*sin(a),.81*cos(a),.09,.11,gold,"lit")
			end
			orb(0,0,0,.39,white,"lit")
		end)
	elseif id==291 then -- Celestial Crown
		b(0,-1.17,0,3.52,.56,1.41,gold)
		b(0,-1.53,0,3.16,.24,1.26,deep)
		b(0,-.86,0,3.79,.16,1.57,white,0,"lit")
		for j=-2,2 do
			local a=-.27*j
			local l=j==0 and 2.67 or math.abs(j)==1 and 1.71 or 2.08
			local x=.67*j
			feather(x,-.81,0,l,1.09,a,body,gold)
			orb(x-l*sin(a),-.81+l*cos(a),0,.21,white,"lit")
			b(x,-1.17,.76,.31,.31,.19,rainbow[j+4],.79,"glass")
		end
		for i=1,7 do
			joint(function(t)
				local a=t+i*tau/7
				return F(2.17*cos(a),2.29*sin(a),.83)*A(.51,t*2,.79)
			end,function()
				b(0,0,0,.57,.57,.57,rainbow[i],0,"glass")
				orb(0,0,0,.19,rainbow[i],"lit")
			end)
		end
	end
	local function apply(group,base,t)
		for _,child in group.children do
			local f=base*child.pose(t)
			for p,offset in child.parts do move(p,f*offset) end
			if #child.children>0 then apply(child,f,t) end
		end
	end
	if #root.children>0 then
		local function sample(t) apply(root,F(),t*tau) end
		sample(0)
		animate(sample)
	end
	return true
end
