-- Signature collectibles. Every pose is a function of one cycle, including t=0
-- for the index, small inventory slots and the reduced-motion garden.
local V,F,A=Vector3.new,CFrame.new,CFrame.Angles
local sin,cos,pi,tau=math.sin,math.cos,math.pi,2*math.pi
local function flash(t) return math.max(0,cos(t*tau))^8 end
local function spectrum(q) return Color3.fromHSV(q%1,.85,1):ToHex() end
local function link(a,b)
	local d=b-a
	local up=math.abs(d.Unit.Y)>.95 and Vector3.xAxis or Vector3.yAxis
	return CFrame.lookAt((a+b)*.5,b,up),d.Magnitude
end
local selected={
	[1]=true,[11]=true,[21]=true,[30]=true,[39]=true,[47]=true,[55]=true,[62]=true,
	[68]=true,[73]=true,[88]=true,[100]=true,[203]=true,[221]=true,[223]=true,
}
return function(row,part,move,animate,glass,shard,resize)
	local id=row.id
	if not selected[id] then return false end
	local function motion(sample)
		sample(0)
		animate(sample)
	end
	local block=part
	local function ball(name,f,r,c,lit)
		local p=part(name,f,r,r,r,c,lit)
		p.Shape=Enum.PartType.Ball
		return p
	end
	-- Cylinders face forward (+Z), so the assembly can rotate around its axle.
	local drum=A(0,pi/2,0)
	local function disk(name,f,d,depth,c,lit)
		local p=part(name,f*drum,depth,d,d,c,lit)
		p.Shape=Enum.PartType.Cylinder
		return p
	end
	local function bar(name,a,b,w,d,c,lit)
		local f,len=link(a,b)
		return block(name,f,w,d,len+.025,c,lit)
	end
	-- Record rigid local offsets once. No part lookups or model rebuilds per frame.
	local function assembly()
		local offsets={}
		local function attach(p,offset)
			offsets[p]=offset
		end
		local function set(f)
			for p,offset in offsets do move(p,f*offset) end
		end
		return attach,set
	end
	local function belt(name,n,r,w,d,c,lit)
		local attach,set=assembly()
		local length=2*r*math.tan(pi/n)+.035
		for i=1,n do
			local f=A(0,0,i*tau/n)*F(0,r,0)
			attach(block(name,f,length,w,d,c,lit),f)
		end
		return set
	end

	if id==1 then
		-- Pulse. A stepped blue heart with two bright lobes and a white EKG.
		local profile={{-2.19,1.56},{-1.7,2.1},{-1.16,2.1},{-.62,1.57},{-.09,1.05}}
		for i=-4,4 do
			local b=profile[math.abs(i)+1]
			local y=(b[2]+b[1])*.5
			local x=i*.49
			local f=F(x,y,0)
			local h=b[2]-b[1]
			local back=block("HeartEdge",f,.53,h+.29,1.07,"15268F")
			local front=block("Heart",f,.5,h,.9,i<0 and "008BFA" or "0056D5")
			local shine=block("Charge",f,.48,.3,.22,"48FFFF",true)
			motion(function(t)
				local beat=flash(2*t-.13)+.52*flash(2*t-.39)
				local pose=F(x*(1-.055*beat),y*(1-.075*beat)+.1*beat,0)
				move(back,pose*F(0,-.045,-.12))
				move(front,pose*F(0,0,.2))
				move(shine,pose*F(0,h*.5-.16,.6))
				shine.Transparency=.58-.56*flash(2*t-.061*i)
			end)
		end
		local beats={{-2,0},{-1.12,0},{-.69,.54},{-.22,-.91},{.29,1.1},{.8,0},{1.96,0}}
		for i=1,#beats-1 do
			local a,b=beats[i],beats[i+1]
			local p=bar("Heartbeat",V(a[1],a[2],.76),V(b[1],b[2],.76),.18,.18,"E7FFFF",true)
			motion(function(t) p.Transparency=.33*(1-flash(t*2-i*.09)) end)
		end
		for _,s in {-1,1} do
			local arc=block("EchoLine",F(),.16,1,.26,"5AFAFF",true)
			motion(function(t)
				local q=(2*t+.34)%1
				move(arc,F(s*(2.34+.66*q),.43,0))
				resize(arc,.16,.37+1.6*math.sqrt(q),.26)
				arc.Transparency=q*q
			end)
		end
	elseif id==11 then
		-- Cascade. Four floating server drawers. The data stream descends through the rack.
		local yaw=A(-.085,.34,0)
		local housing="103556"
		for _,s in {-1,1} do
			block("RackRail",yaw*F(s*1.63,0,-.73),.25,4.52,.46,housing)
			block("Bus",yaw*F(s*1.63,0,-.47),.13,4.24,.11,"48FFBB",true)
			block("Cap",yaw*F(0,s*2.15,0),3.49,.33,1.97,"228197")
			block("Trim",yaw*F(0,s*2.17,.98),3.37,.13,.08,"9AFFEA",true)
		end
		for i=1,4 do
			local attach,set=assembly()
			attach(block("Server",F(),3,.72,1.66,housing),F())
			attach(block("Bay",F(),2.85,.56,.14,"12A596"),F(0,0,.87))
			for j=1,3 do
				attach(block("Vent",F(),.16,.33,.15,"06315A"),F(-1.28+j*.26,0,.93))
			end
			local lamp=ball("DriveLight",F(),.31,"C0FF6D",true)
			attach(lamp,F(1.09,0,1.01))
			attach(block("Port",F(),.9,.26,.18,"15293C"),F(.23,0,.93))
			motion(function(t)
				local pulse=flash(t-.17*(i-1))
				set(yaw*F(0,2.38-i*.95,.48*pulse))
				lamp.Transparency=.7*(1-pulse)
			end)
		end
		for i=0,6 do
			local chip=block("Packet",F(),.24,.43,.14,"79FFBA",true)
			motion(function(t)
				local q=(t+i/7)%1
				move(chip,yaw*F(.23+.19*sin(q*2*tau),2.16-4.32*q,1.68))
				chip.Transparency=1-sin(q*pi)^.5
			end)
		end
	elseif id==21 then
		-- Quensar. The three hinges lock in succession around a cut amethyst.
		for i=0,2 do
			local axis=A(0,0,tau*i/3)
			local attach,set=assembly()
			attach(block("Lock",F(),3.64,.52,.62,"5724A9"),F())
			attach(block("Inlay",F(),3.59,.18,.11,"D49AFF",true),F(0,.055,.34))
			for _,s in {-1,1} do
				attach(block("Clamp",F(),.32,.68,.78,"B268FF"),F(1.44*s,0,0))
			end
			local pivot=disk("Hinge",axis*F(0,2.17,0),.88,.89,"8437E8")
			local pin=disk("Rivet",axis*F(0,2.17,.48),.43,.12,"A6FFFF",true)
			motion(function(t)
				local spread=flash(t-i/3)
				set(axis*F(0,-1.16-.46*spread,.23*spread)*A(0,.54*spread,0))
				local hinge=axis*F(0,2.17+.19*spread,0)*drum
				move(pivot,hinge)
				move(pin,hinge*F(-.48,0,0))
			end)
		end
		for i=0,3 do
			for _,s in {-1,1} do
				local wing=shard("GemFace",F(),s==1 and 1.22 or .85,.76,"922BD4","54E5FA")
				motion(function(t)
					local f=A(0,t*tau+i*pi/2,0)*F(0,.12*sin(t*tau),.47)
					wing(f*A(-s*.41,0,s==1 and 0 or pi))
				end)
			end
		end
		ball("GemLight",F(),.67,"FCEBFF",true)
	elseif id==30 then
		-- Clodis. The hotter inner petals unfurl a fraction after the red blades.
		ball("Photosphere",F(),2.33,"FF8205")
		disk("Sunspot",F(0,0,.69),1.96,.29,"FFBF07")
		ball("Sun",F(0,0,.79),1.56,"FFDE45",true)
		for i=0,11 do
			local angle=i*tau/12
			local tip=shard("Flare",F(),i%2==0 and 1.69 or 1.24,.96,"E22D1D","FF6727")
			local fire=shard("Corona",F(),1.15,.56,"FF8F00","FFF278")
			motion(function(t)
				local wake=flash(t-i/12)
				local f=A(0,0,angle+.13*sin(t*tau))
				tip(f*F(0,.96+.26*wake,0)*A(.16*cos(t*tau+angle),0,.46-.5*wake))
				fire(f*F(0,.83+.27*flash(t-i/12-.1),.43)*A(.44-.46*wake,0,-.27))
			end)
		end
	elseif id==39 then
		-- G-Plex. A thick woven trefoil with three independent data couriers.
		local function knot(t)
			local u=t*tau
			return V((sin(u)+2*sin(2*u))*.86,(cos(u)-2*cos(2*u))*.86+.28,-sin(3*u)*.94)
		end
		local attach,set=assembly()
		local n=48
		for i=1,n do
			local a,b=knot((i-1)/n),knot(i/n)
			local f=CFrame.lookAt((a+b)*.5,b,(a+b).Unit)
			local len=(b-a).Magnitude
			attach(part("Weave",f,.87,.82,len+.11,i%4==0 and "076852" or "00AF85",false,false,i/n),f)
			if i%2==0 then
				local edge=f*F(0,.414,0)
				local diode=part("Trace",edge,.85,.08,len+.065,"90FFB5",true,false,i/n)
				attach(diode,edge)
				motion(function(t) diode.Transparency=.45*(1-flash(3*t-i/n*3)) end)
			end
		end
		local riders={}
		for i=1,3 do
			riders[i]=ball("Courier",F(),.58,"C8FF72",true)
		end
		motion(function(t)
			local twist=A(.14*sin(t*tau),.2*cos(t*tau),0)
			set(twist)
			for i,p in riders do move(p,twist*F(knot(t+i/3)+V(0,0,.4))) end
		end)
	elseif id==47 then
		-- DeepSync. A curled glass breaker carries a small baleen whale.
		for j=0,row.giant and 3 or 2 do
			local r=2.44-j*.34
			local echo=j==3
			for i=1,15 do
				local q=(i-.5)/15
				local a=-1.87+q*4.10
				local f=F(.07+.68*q-r*cos(a),r*sin(a),-.19-j*.18)
					*A(0,0,-a)
				local p=glass(part(echo and "Echo" or "Breaker",f,.49,r*.315,.85,
					({"064ACF","008DEE","15D0F9","5970FF"})[j+1],false,false,q))
				local foam
				if j==0 and i>6 then foam=ball("Foam",F(),.28+.17*sin(i*1.6),"ACFFFF",true) end
				motion(function(t)
					local lift=flash(t-q)
					local pose=F(0,.105*lift,echo and -.43+.26*sin(t*tau) or 0)*f
					move(p,pose)
					if foam then move(foam,pose*F(-.13-.26*lift,0,.37)) end
				end)
			end
		end
		local attach,set=assembly()
		attach(block("Whale",F(),1.7,.95,.94,"173999"),F())
		attach(block("Snout",F(),.44,.72,.84,"2665DE"),F(.94,-.09,0))
		attach(block("Belly",F(),1.73,.27,.87,"B2F4FF"),F(.17,-.46,0))
		attach(block("Blowhole",F(),.84,.22,.71,"2665DE"),F(.29,.49,0))
		attach(block("Tail",F(),.67,.52,.52,"1665E5"),F(-1.07,.08,0)*A(0,0,-.37))
		for _,s in {-1,1} do
			attach(ball("Eye",F(),.21,"061231"),F(.55,.02,.46*s))
			attach(ball("Glint",F(),.076,"FFFFFF",true),F(.59,.065,.553*s))
			attach(block("Flipper",F(),.82,.29,.3,"6CEDFF"),F(-.44,-.38,.58*s)*A(0,.2*s,.5))
		end
		local tailA=block("Fluke",F(),.76,.26,.38,"0FE9F5")
		local tailB=block("Fluke",F(),.69,.23,.36,"78EAFD")
		motion(function(t)
			local f=F(.24+.27*sin(t*tau),-.31+.33*cos(t*tau),.86)*A(.14,.12*sin(t*tau),.12+.17*sin(t*tau))
			set(f)
			local tail=f*F(-1.33,.18,0)*A(0,0,-.34+.42*sin(t*tau))
			move(tailA,tail*A(0,0,.74)*F(-.29,0,0))
			move(tailB,tail*A(0,0,-.74)*F(-.29,0,0))
		end)
	elseif id==55 then
		-- Orion. A celestial longbow with an arrow and paired feather fans.
		for _,s in {-1,1} do
			for i=1,5 do
				local blade=shard("Feather",F(),2.29-.22*i,.74,"2588E6","D6F8FF")
				local f=F(s*(.19+.13*i),1.1-.39*i,-.41)
				motion(function(t)
					blade(f*A(.23*sin(i+t*tau),0,-s*(.55+i*.24+.11*cos(t*tau))))
				end)
			end
			local last=V(0,1.22,0)
			for i=1,5 do
				local q=i/5
				local nextPoint=V(2.62*q,.96+.29*cos(q*pi)-1.5*q*q,.16)
				bar("Bow",last*V(s,1,1),nextPoint*V(s,1,1),.3,.28,"FFA31C")
				last=nextPoint
			end
			local cord=block("Bowstring",F(),.085,.085,1,"FFEC86",true)
			motion(function(t)
				local f,d=link(last*V(s,1,1),V(0,-1.34-.82*flash(t),.16))
				move(cord,f) resize(cord,.085,.085,d)
			end)
		end
		local arrow=shard("Arrowhead",F(),1.03,1.14,"FF9210","FFF4B0")
		local rod=block("Shaft",F(),.19,3.54,.22,"FFE05B",true)
		motion(function(t)
			local f=F(0,.42-.82*flash(t),.22)
			move(rod,f)
			arrow(f*F(0,1.62,0))
		end)
		ball("BowStar",F(0,0,.36),.87,"6DDEFF")
		for i=1,3 do ball("OrionBelt",F((i-2)*.6,(i-2)*.21,.82),.25,"FFFFD4",true) end
	elseif id==62 then
		-- Saturn. Two thin, independently tilted orbits and banded atmosphere.
		ball("Globe",F(),3.15,"F58A39")
		local axis=A(.29,0,.44)
		for i=-3,3 do
			local y=i*.37
			local d=2*math.sqrt(1.59^2-y*y)
			disk("Atmosphere",axis*F(0,y,0)*A(pi/2,0,0),d,.19,i%2==0 and "FFE09D" or "BD5432")
		end
		local ring=belt("Ring",24,2.24,.45,.12,"EFB064")
		local ice=belt("Ice",24,2.64,.12,.1,"72E9FF",true)
		local moon=ball("Moon",F(),.72,"BDA0FA")
		local trail={}
		for i=1,7 do
			trail[i]=ball("MoonTrail",F(),.245-.023*i,"F2DFFF",true)
		end
		local dust={}
		for i=1,10 do
			dust[i]=block("Asteroid",F(),.17,.23,.25,i%2==0 and "FFC565" or "A0542D")
		end
		motion(function(t)
			local angle=t*tau
			local f=axis*A(1.16+.1*sin(angle),0,angle)
			ring(f)
			ice(f*A(.09,0,-2*angle))
			local orbit=A(0,0,-.83)*A(.48,0,angle+.97)
			move(moon,orbit*F(0,2.68,0))
			for i,p in trail do move(p,orbit*A(0,0,-.16*i-.1)*F(0,2.68,0)) end
			for i,p in dust do
				move(p,f*A(0,0,i*tau/#dust)*F(0,2.92+.08*sin(i),.08*cos(i))*A(i,angle,i*.6))
			end
		end)
	elseif id==68 then
		-- Nimbus. A cloud stag. The antlers become constellations under its halo.
		local attach,set=assembly()
		attach(block("Brow",F(),1.99,1.47,1.26,"7FD2F8"),F(0,-.16,0))
		attach(block("Crown",F(),1.48,.65,1.14,"DEF5FF"),F(0,.63,0))
		attach(block("Snout",F(),1.29,.94,1.31,"DFFFFF"),F(0,-.98,.33))
		attach(block("Nose",F(),.86,.45,.41,"142C69"),F(0,-1.11,1.01))
		attach(block("Blaze",F(),.37,1.4,.34,"F6FCFF"),F(0,.11,.52))
		attach(block("Star",F(),.49,.49,.21,"FFCF53",true),F(0,.39,.7)*A(0,0,pi/4))
		for _,s in {-1,1} do
			attach(block("Eye",F(),.47,.56,.14,"092B6E"),F(.65*s,-.22,.64))
			attach(block("Shine",F(),.19,.18,.1,"53FFFF",true),F(.68*s,-.14,.73))
			attach(block("Ear",F(),.99,.48,.5,"C6EBFD"),F(1.31*s,.25,0)*A(0,0,s*.45))
			attach(block("EarLining",F(),.68,.21,.08,"D797FF"),F(1.33*s,.25,.26)*A(0,0,s*.45))
			local nodes={
				V(.54*s,.67,0),V(1.32*s,1.21,0),V(1.89*s,1.96,-.24),
				V(1.16*s,2.15,0),V(2.29*s,1.39,.02),V(2.45*s,1.96,.16),
			}
			for i,v in nodes do
				if i>1 then
					local origin=nodes[({0,1,2,2,2,5})[i]]
					local f,d=link(origin,v)
					attach(block("Antler",f,.17,.17,d,"FFD578"),f)
				end
				attach(ball("Constellation",F(),.28,i%2==0 and "FAFFBB" or "8FFFFF",true),F(v))
			end
		end
		local ring=belt("Halo",14,.91,.16,.13,"FFFF9D",true)
		motion(function(t)
			set(F(0,.11*sin(t*tau),0)*A(.08*cos(t*tau),.3*sin(t*tau),.076*cos(t*tau)))
			ring(F(0,1.85+.22*sin(t*tau),.13)*A(1.29,0,t*tau))
		end)
		for i=1,7 do
			local p=ball("Cloud",F(),1.03-.11*cos(i*2),"C7EDFF")
			motion(function(t)
				local u=i*tau/7+t*tau
				move(p,F(sin(u)*1.46,-1.91+.25*cos(u*3),.69*cos(u)))
			end)
		end
	elseif id==73 then
		-- Pendulum. Time runs backwards. Two counterrotating brass gears frame the weight.
		local base=F(0,.66,0)
		disk("Case",base,3.87,.74,"97442F")
		disk("Bezel",base*F(0,0,.28),3.7,.32,"FFC243")
		disk("Dial",base*F(0,0,.43),3.29,.16,"241547")
		for i=1,12 do
			local f=base*A(0,0,i*tau/12)*F(0,1.39,.54)
			block("Hour",f,.14,i%3==0 and .44 or .26,.12,"FFF0A3",i%3==0)
		end
		local minute=block("Minute",F(),.125,1.48,.13,"7DFBFF",true)
		local hour=block("Hand",F(),.21,1.09,.12,"FFC03B")
		ball("Axle",base*F(0,0,.82),.38,"FFD26D")
		local rod=block("Lever",F(),.19,2.48,.19,"FCCB65")
		local bob=disk("Weight",F(),.99,.34,"FFB11D")
		local inset=disk("Inlay",F(),.67,.14,"59F5CF",true)
		motion(function(t)
			local u=t*tau
			move(hour,base*A(0,0,u+1.15)*F(0,.39,.62))
			move(minute,base*A(0,0,u*6-.3)*F(0,.57,.79))
			local swing=F(0,.3,-.57)*A(0,0,.56*sin(2*u))
			move(rod,swing*F(0,-1.24,0))
			move(bob,swing*F(0,-2.53,0)*drum)
			move(inset,swing*F(0,-2.53,.21)*drum)
		end)
		for _,s in {-1,1} do
			local attach,set=assembly()
			attach(disk("Gear",F(),1.27,.28,"CD6827"),drum)
			attach(disk("Hub",F(),.66,.35,"40224F"),drum)
			attach(disk("Bolt",F(),.29,.39,"FCEB92",true),drum)
			for i=1,10 do
				attach(block("Tooth",F(),.26,.41,.26,"FFC344"),A(0,0,i*tau/10)*F(0,.65,0))
			end
			motion(function(t) set(F(s*1.91,-.79,.02)*A(0,0,tau*t*s)) end)
		end
	elseif id==88 then
		-- Hypercube. Rotate the 16 vertices in the XW plane and project them
		-- into 3D. Neighbours differ in exactly one coordinate, giving 32 beams.
		local nodes,points,edges={},{},{}
		for i=0,15 do
			local c=i<8 and "32F8FE" or "FFC44E"
			nodes[i]=ball("Vertex",F(),.31,c,true)
			for k=0,3 do
				local bit=2^k
				if bit32.btest(i,bit) then continue end
				local hue=k==3 and "F865D0" or i<8 and "1493FF" or "712FFF"
				local p=block("Dimension",F(),.14,.14,1,hue,k==3)
				table.insert(edges,{p,i,i+bit})
			end
		end
		local core=glass(block("Prism",F(),1.15,1.15,1.15,"D685FF"))
		ball("Singularity",F(),.69,"D1FFFF",true)
		motion(function(t)
			local angle=t*tau
			local co,si=cos(angle),sin(angle)
			local f=A(.47+.25*si,.39+.32*co,.37)
			move(core,f*A(angle,angle,0))
			for i,p in nodes do
				local x,w=if i%2==0 then -1 else 1,if i<8 then -1 else 1
				local y=bit32.btest(i,2) and 1 or -1
				local z=bit32.btest(i,4) and 1 or -1
				local projected=V(x*co-w*si,y,z)*(3.22/(3-x*si-w*co))
				points[i]=f*projected
				move(p,F(points[i]))
			end
			for _,edge in edges do
				local pose,len=link(points[edge[2]],points[edge[3]])
				resize(edge[1],.14,.14,len)
				move(edge[1],pose)
			end
		end)
	elseif id==100 then
		-- Grokot. Obsidian fault lines split to reveal a blinking digital eye.
		local tilt=A(0,0,-.27)
		for _,s in {-1,1} do
			for i=-4,4 do
				local width=1.27-.18*math.abs(i)
				local plate=block("Fault",F(),width,.65,.87,i%2==0 and "150E35" or "321457")
				local seam=block("Crack",F(),.13,.64,.98,s==1 and "FF2C9F" or "32E5FF",true)
				motion(function(t)
					local blink=flash(t-.52)
					local gap=.31+(.98-.045*i*i)*(1-blink)+.13*sin(i*3+t*tau)
					local pose=tilt*F(s*gap,.563*i,.28*sin(3*i))*A(.19*s,.25*s,-.13*s*i)
					move(plate,pose*F(s*width*.5,0,0))
					move(seam,pose)
				end)
			end
		end
		local socket=disk("Socket",F(),2.73,.41,"0C0D27")
		local iris=disk("Iris",F(),2,.24,"DF28AD",true)
		local pupil=disk("Pupil",F(),1.27,.15,"0A102A")
		local glint=ball("Lens",F(),.29,"FFF3FD",true)
		local cut=block("Slit",F(),.18,.92,.16,"FFB9FD",true)
		local lashes={}
		for i=1,16 do
			lashes[i]=block("Scan",F(),.12,i%2==0 and .49 or .28,.095,"47EBFF",i%2==0)
		end
		motion(function(t)
			local u=t*tau
			local q=flash(t-.52)
			local blink=1-.97*q
			local f=F(.21*sin(u),.13*sin(u*2),.73-.75*q)
			move(socket,F(0,0,.37-.95*q)*drum)
			move(iris,f*drum)
			move(pupil,f*F(0,0,.17)*drum)
			move(cut,f*F(0,0,.29))
			move(glint,f*F(-.29,.29,.26))
			resize(cut,.18,.92*blink,.16)
			glint.Transparency=q
			for i,p in lashes do
				move(p,f*A(0,0,i*tau/16-u)*F(0,1.2-.26*q,.08))
			end
			iris.Transparency=q
			pupil.Transparency=q
		end)
	elseif id==203 then
		-- Leviathan. A continuous helical spine tapers towards the tail.
		-- The head looks outward while the fins trail the local tangent.
		local function spine(q,t)
			local phase=2.58*pi*q+.39*sin(t*tau)-1.04
			local r=1.53+.22*cos(q*tau*2-t*tau)
			return V(r*sin(phase),1.49-3.89*q+.16*cos(q*2*tau+t*tau),-r*cos(phase))
		end
		for i=1,24 do
			local q=i/24
			local d=1.09-.67*q
			local body=block("Scale",F(),d,d,.84,i%2==0 and "068E9D" or "05617A")
			local ridge=block("Ridge",F(),.29,.24,.89,i%3==0 and "FFAF39" or "42FFDC",true)
			local fin
			if i%2==0 then fin=part("Fin",F(),.19,.67,.67,"0DD5B3",false,true) end
			motion(function(t)
				local a,b=spine(q-1/24,t),spine(q,t)
				local pose=CFrame.lookAt((a+b)*.5,b)
				move(body,pose)
				move(ridge,pose*F(0,d*.48,0))
				if fin then move(fin,pose*F(0,d*.65,0)*A(.21,0,.22*sin(t*tau-i))) end
			end)
		end
		local attach,set=assembly()
		attach(block("Skull",F(),1.32,1.08,1.24,"0D9C9C"),F())
		attach(block("Muzzle",F(),1.19,.51,.73,"1DDCBB"),F(0,-.14,.78))
		attach(block("Jaw",F(),1.11,.22,.77,"DBFFE4"),F(0,-.57,.79))
		for _,s in {-1,1} do
			attach(block("Gaze",F(),.38,.26,.23,"FFCE3D",true),F(s*.44,.2,.6)*A(0,0,s*.32))
			attach(block("Brow",F(),.58,.15,.27,"124A68"),F(s*.44,.38,.63)*A(0,0,s*.32))
			attach(block("Horn",F(),.23,.72,.34,"FFB542"),F(s*.44,.57,-.2)*A(-.57,0,-s*.25))
			attach(block("Fang",F(),.15,.28,.18,"FDFFF1"),F(s*.4,-.44,1.05))
		end
		motion(function(t)
			set(F(spine(0,t))*A(.14+.13*sin(t*tau),.72+.21*cos(t*tau),-.12))
		end)
		local pearl=ball("Pearl",F(),1.65,"75FFE9",true)
		local cradle=belt("Cradle",12,1.04,.16,.17,"FFAD38")
		motion(function(t)
			local f=F(0,.27*sin(t*tau),0)
			move(pearl,f)
			cradle(f*A(.72,.49,t*tau))
		end)
	elseif id==221 then
		-- Aurora Lux. A floating polar island under rippling curtains of light.
		for i=1,4 do
			local side=3.41-.64*(i-1)
			block("Basalt",F(0,-.74-.46*i,0)*A(0,.42,0),side,.53,side*.77,"232266")
		end
		block("Snow",F(0,-.91,0)*A(0,.42,0),3.49,.18,2.77,"B6F4FF")
		for i=-2,2 do
			local height=({1.09,1.68,1.13,1.52,.88})[i+3]
			local base=F(i*.66,-.83,.11+.35*cos(i*2))*A(0,.11*i,0)
			shard("Mountain",base,height,1.41,"353BCC","4972DE")
			shard("Snowcap",base*F(0,height*.6,.034),height*.4,.65,"E7EDFF","BAF7FF")
		end
		for i=1,20 do
			local q=(i-1)/19
			local c=spectrum(.36+q*.58)
			local p=glass(part("Aurora",F(),.28,1.5,.24,c,false,false,q))
			local rim=part("Veil",F(),.28,.14,.29,c,true,false,q)
			motion(function(t)
				local angle=(t+q*.92)*tau
				local height=1.12+.55*sin(angle*2)
				local f=F((q-.5)*4.21,1.32+.41*cos(angle),-.53+.63*sin(angle))*A(0,.18,.12*cos(angle))
				move(p,f) resize(p,.28,height,.24)
				move(rim,f*F(0,-height*.5,0))
			end)
		end
		ball("PolarMoon",F(1.34,1.58,.71),1.02,"FFFFDB",true)
		for i=0,3 do
			block("PoleStar",F(-1.22,1.56,.69)*A(0,0,i*pi/2)*F(0,.27,0),.14,.57,.13,"FFFFB2",true)
		end
	elseif id==223 then
		-- Omni Rainbow. Seven tiny worlds orbit a dark gravitational lens.
		-- Each world has its own silhouette and axial spin.
		ball("Horizon",F(),2.56,"140D35")
		local halo=belt("Lens",20,1.31,.24,.37,"FFF0AB",true)
		local ring=belt("Disk",18,1.72,.24,.16,"B16AFF",true)
		motion(function(t)
			halo(A(.17*cos(t*tau),.3*sin(t*tau),t*tau))
			ring(A(0,0,.41)*A(1.24+.15*sin(t*tau),0,-t*tau))
		end)
		for i=1,7 do
			local h=(i-1)/7
			local c=spectrum(h)
			local moon=part("World",F(),.98,.98,.98,c,false,false,h)
			moon.Shape=Enum.PartType.Ball
			local attach,set=assembly()
			attach(moon,F())
			if i==1 then
				for k=1,6 do
					attach(block("SunSpire",F(),.19,.33,.2,"FF9045",true),A(0,0,k*tau/6)*F(0,.52,0))
				end
			elseif i==2 then
				attach(disk("PlanetRing",F(),1.44,.084,"FFE396",true),A(1.17,0,.23)*drum)
			elseif i==3 then
				for k=1,4 do
					attach(block("Hive",F(),.32,.45,.27,"FFEF75"),A(0,0,k*pi/2)*F(0,.47,0))
				end
			elseif i==4 then
				for k=1,4 do
					attach(ball("Island",F(),.36,"3CAD80"),A(0,0,k*pi/2)*F(0,.31,.26))
				end
			elseif i==5 then
				attach(block("IceCap",F(),.73,.21,.76,"D9FCFF"),F(0,.34,0))
				attach(block("IceCap",F(),.62,.16,.71,"B3FFFF"),F(0,-.36,0))
			elseif i==6 then
				for k=-1,1 do
					attach(disk("Cloud",F(),1-.09*math.abs(k),.11,"9975FF"),F(0,k*.24,0)*A(pi/2,0,0)*drum)
				end
			else
				attach(block("Moonstone",F(),.86,.87,.85,"FF86E4"),A(.22,.38,.78))
			end
			local tail=part("Trail",F(),.23,.57,.2,c,true,false,h)
			motion(function(t)
				local angle=(t+h)*tau
				local f=A(0,0,angle)*F(0,2.37+.10*sin(3*angle),.61*cos(angle*2))
				set(f*A(.49,t*tau,0))
				move(tail,f*F(.82,-.15,0)*A(0,0,1.24))
			end)
		end
	end
	return true
end
