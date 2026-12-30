-- Use the same normalized pose and scale as Sculpture, including still thumbnails.
local V,F,A=Vector3.new,CFrame.new,CFrame.Angles
local sin,cos,pi,tau=math.sin,math.cos,math.pi,2*math.pi
return function(row,part,move,animate,glass,shard)
	local id=row.id
	local function motion(sample)
		sample(0)
		animate(sample)
	end
	if not ((id>=108 and id<=125) or (id>=160 and id<=178)) then return false end
	local function tint(s,v,add)
		return Color3.fromHSV((row.hue/360+(add or 0))%1,s,v):ToHex()
	end
	local deep,body,hot,ice=tint(.76,.39),tint(.85,.94),tint(.45,1,.053),tint(.14,1)
	local gold,coal="FFCF56","1F1A45"
	-- Pose callbacks describe local space. Sculpture samples scale once per frame.
	local function piece(name,x,y,z,c,lit,fn,kind)
		local p=part(name,F(),x,y,z,c,lit,kind=="wedge")
		if kind=="ball" then p.Shape=Enum.PartType.Ball
		elseif kind=="glass" then glass(p)
		elseif kind=="drum" then p.Shape=Enum.PartType.Cylinder end
		motion(function(t) move(p,fn(t)) end)
		return p
	end
	local function node(name,d,c,lit,fn)
		return piece(name,d,d,d,c,lit,fn,"ball")
	end
	local function gem(name,r,c,fn)
		return piece(name,r,r,r,c,false,function(t)
			return fn(t)*A(.62,t*tau,.78)
		end,"glass")
	end
	local function ring(name,n,r,w,c,fn,open,lit)
		local arc=open or tau
		for i=1,n do
			local a=(i-.5)*arc/n-arc/2
			local rest=A(0,0,a)*F(0,r,0)
			piece(name,2.01*r*math.tan(arc/(2*n)),w,w,i%4==0 and ice or c,lit~=false,
				function(t) return fn(t)*rest end)
		end
	end
	local function boxFrame(name,r,w,c,fn)
		for axis=1,3 do
			for _,x in {-1,1} do for _,y in {-1,1} do
				local spin=if axis==1 then A(0,0,0) elseif axis==2 then A(0,pi/2,0) else A(pi/2,0,0)
				local rest=spin*F(x*r,y*r,0)
				piece(name,w,w,r*2+w,c,axis==2,function(t) return fn(t)*rest end)
			end end
		end
	end
	local function spark(name,n,r,c,fn)
		for i=1,n do
			local rest=A(0,0,tau*i/n)
			local ray=shard(name,F(),r,.68,c,i%2==0 and gold or ice)
			motion(function(t) ray(fn(t)*rest) end)
		end
	end
	if id==108 then -- Two cages pulse in opposite directions around a glass key.
		boxFrame("Cipher",1.56,.19,body,function(t) return A(.32,t*tau,.24) end)
		boxFrame("Key",.86,.13,hot,function(t) return A(-t*tau,.38,-.72) end)
		gem("Bit",.78,ice,function(t) return F(0,.29*sin(t*tau),0) end)
	elseif id==109 then -- A moving slit between two halves of a mirrored mask.
		for _,s in {-1,1} do
			for i=-3,3 do
				local w=1.96-.087*i*i
				piece("Mask",w,.44,.69,i==0 and deep or body,false,function(t)
					local x=.34+.22*cos(t*tau+i*.48)
					return F(s*(x+w/2),i*.5,0)*A(0,s*.32,s*(i*.025-.07))
				end,"glass")
			end
			piece("Scan",1.31,.12,.19,ice,true,function(t)
				return F(s*1.15,.42+.14*sin(t*tau),.47)*A(0,s*.28,s*.19)
			end)
		end
		node("Trace",.51,gold,true,function(t) return F(0,2.1*sin(t*tau),.59) end)
	elseif id==110 then -- A mechanical combination drum.
		for i=-2,2 do
			ring("Dial",9,1.14,.66,i%2==0 and hot or deep,function(t)
				return A(0,-.32,.27)*F(i*.82,0,0)*A(tau*t*(i%2==0 and 1 or -1),pi/2,0)
			end,nil,false)
		end
		piece("Spindle",4.55,.65,.65,gold,true,function(t) return A(0,-.32,.27) end,"drum")
	elseif id==111 then
		piece("Vault",3.9,3.8,1.7,deep,false,function() return F(0,0,-.66) end,"glass")
		for i=-1,1 do
			piece("Latch",.55,.28,.66,hot,true,function(t)
				return F(-1.86+.25*cos(t*tau),i*1.25,.21)
			end)
		end
		ring("Lock",12,1.11,.26,body,function(t) return F(0,0,.51)*A(0,0,1.62*sin(t*tau)) end)
		for i=1,3 do
			piece("Handle",.32,1.67,.31,gold,false,function(t)
				return F(0,0,.81)*A(0,0,1.62*sin(t*tau)+i*tau/3)*F(0,.63,0)
			end)
		end
		node("Knob",.69,ice,true,function() return F(0,0,.93) end)
	elseif id==112 then
		for i=0,3 do
			local r=2.18-i*.46
			for j=0,3 do
				piece("Decoder",.18,r*1.82,.38,i%2==0 and body or hot,j%2==0,function(t)
					local q=sin(t*tau+i*.75)
					return F(0,0,.33*i-.44)*A(0,.25*q,.69+.57*q+j*pi/2)*F(r,0,0)
				end)
			end
		end
		gem("Rune",.85,ice,function(t) return A(0,0,t*tau) end)
	elseif id==113 then
		for i=0,2 do
			ring("Enigma",13,1.41+.36*i,.23+i*.06,i==0 and gold or body,function(t)
				return A(.57+i*.41,tau*t+i*tau/3,tau*t)
			end,pi*1.75,false)
		end
		node("Singularity",1.21,ice,true,function() return F() end)
	elseif id==114 then
		local function handle(t) return F(0,.15*cos(t*tau),0)*A(.14,0,-.4+.12*sin(t*tau)) end
		piece("Wand",.28,3.8,.28,gold,false,function(t) return handle(t)*F(0,-.74,0) end)
		gem("CrownJewel",1.24,hot,function(t) return handle(t)*F(0,1.35,0) end)
		ring("Scepter",12,1.1,.19,gold,function(t) return handle(t)*F(0,1.36,0)*A(0,t*tau,0) end)
		for i=0,3 do
			piece("Grip",.57,.14,.56,ice,true,function(t) return handle(t)*F(0,-2.16+i*.36,0) end)
		end
	elseif id==115 then
		boxFrame("Monarch",1.26,.24,body,function(t) return A(.42,t*tau,.38) end)
		node("Pearl",1.62,ice,true,function() return F() end)
		for i=1,7 do
			local tip=shard("Diadem",F(),1.08,.82,deep,gold)
			motion(function(t)
				tip(A(0,i*tau/7-t*tau,0)*F(0,1.24+.16*sin(t*tau+i),1.69)*A(.44,0,0))
			end)
		end
	elseif id==116 then
		for i=1,9 do
			for _,side in {-1,1} do
				local lower=side==-1
				piece("Facet",1.27,lower and 2.45 or 1.31,1.9,i%2==0 and hot or body,false,function(t)
					local r=1.07+.18*sin(t*tau)
					return A(.12*cos(t*tau),t*tau+i*tau/9,0)*F(0,lower and -.77 or 1.11,r)*A(lower and pi or 0,0,0)
				end,"wedge")
			end
		end
		ring("Brilliance",15,2.13,.14,ice,function(t) return F(0,.43,0)*A(pi/2,0,-t*tau) end)
	elseif id==117 then
		for _,s in {-1,1} do
			spark("Victory",5,1.38,body,function(t)
				return F(s*1.22,s*.56*cos(t*tau),s*.32)*A(0,.21,s*t*tau)
			end)
		end
		ring("Halo",14,2.54,.12,gold,function(t) return A(1.11,0,sin(t*tau)) end)
	elseif id==118 then
		piece("Throne",2.9,.53,2.7,gold,false,function() return F(0,-.75,0) end)
		for i=-2,2 do
			local h=3.45-.4*math.abs(i)
			piece("Spire",.48,h,.62,i==0 and gold or body,false,function(t)
				return F(.55*i,h/2-.76+.13*sin(t*tau+i),-1.11)*A(-.23,0,-.06*i)
			end)
		end
		for _,s in {-1,1} do
			piece("Guard",.46,1.05,2.19,deep,false,function() return F(s*1.36,-.03,0) end)
			node("Seal",.5,ice,true,function(t) return F(s*1.36,.63+.18*cos(t*tau),.91) end)
		end
		for i=1,3 do
			piece("Stair",3.1+i*.36,.31,2.4+i*.45,body,i==2,function() return F(0,-.88-.36*i,0) end)
		end
		gem("Heir",.94,hot,function(t) return F(0,.31+.19*sin(t*tau),.42) end)
	elseif id==119 then
		for i=1,9 do
			local a=tau*i/9
			local n=shard("Sovereign",F(),i%3==0 and 2.58 or 1.89,1.04,body,gold)
			motion(function(t)
				n(A(0,a+t*tau,0)*F(0,-.95,1.47)*A(.42+.23*sin(t*tau+a),0,0))
			end)
		end
		ring("Regalia",12,1.55,.47,gold,function(t) return F(0,-.93,0)*A(pi/2,0,-t*tau) end,nil,false)
		gem("Sigil",1.18,ice,function(t) return F(0,1.89+.22*cos(t*tau),0) end)
	elseif id==120 then
		for i=0,3 do
			ring("Mach",11,2.1-i*.4,.26,i==0 and ice or hot,function(t)
				return A(0,-.52,.55)*F((i-1.5)*1.12+.32*sin(t*tau-i),0,0)*A(t*tau,pi/2,0)
			end)
		end
		piece("Wave",4.94,.39,.39,body,false,function() return A(0,-.52,.55) end,"drum")
	elseif id==121 then
		for i=-4,4 do
			local h=3.54-.25*math.abs(i)
			local leaf=shard("FireFan",F(),h,.81,body,i%2==0 and gold or hot)
			motion(function(t)
				leaf(F(0,-1.34,.3*sin(i))*A(.19*cos(t*tau+i),0,i*(.29+.066*cos(t*tau))))
			end)
			node("Ember",.23,gold,true,function(t)
				local q=(t+i*.38)%1
				return F(i*.51+.18*cos(t*tau),2.37-4.9*q,.8)
			end)
		end
		gem("Flint",1.24,deep,function() return F(0,-1.44,.52) end)
	elseif id==122 then
		for i=-4,4 do
			local h=4.02-.4*math.abs(i)
			local function at(t)
				return F(.58*i,.48*sin(i*1.51+t*tau*2),0)*A(.16,0,.1*sin(t*tau))
			end
			piece("Bass",.46,h,.81,i%2==0 and body or deep,false,at)
			for _,s in {-1,1} do
				piece("Peak",.49,.18,.84,hot,true,function(t) return at(t)*F(0,s*h/2,0) end)
			end
		end
	elseif id==123 then
		for i=1,4 do
			for j=0,3 do
				local w=.45+(4-i)*.51
				piece("Pylon",w,.75,w,body,false,function(t)
					local a=j*pi/2
					return A(0,t*tau+.42*sin(t*tau+i),0)*F(w*.5*cos(a),i*.86-2.16,w*.5*sin(a))
				end,"glass")
			end
		end
		gem("Beacon",.74,ice,function(t) return F(0,2.19+.23*sin(t*tau),0) end)
	elseif id==124 then
		for i=1,14 do
			local a=i*tau/14
			local fang=shard("Rupture",F(),1.54,.87,deep,i%2==0 and hot or gold)
			motion(function(t)
				local b=t*tau+a
				fang(A(.32,0,a-t*tau)*F(0,.92+.67*sin(b*3),.65*cos(b*2))*A(.57*sin(b),0,.41))
			end)
		end
		node("Reversal",1.52,body,true,function() return F() end)
	elseif id==125 then
		for i=1,3 do
			local function orbit(t) return A(.42+i*.38,t*tau,i*tau/3) end
			ring("Plasma",14,2.37,.19,i==1 and gold or body,orbit)
			node("Electron",.56,ice,true,function(t) return orbit(t)*A(0,0,2*tau*t)*F(0,2.37,0) end)
		end
		node("Sun",1.77,gold,true,function() return F() end)
		gem("Crust",1.72,body,function(t) return A(t*tau,.45,0) end)
	elseif id==160 then
		-- Crescent moon. Taper both horns around the shadow and let the star cross it.
		for i=-9,9 do
			local q=i/9
			local width=.15+1.02*(1-q*q)
			local f=A(0,0,.39+q*2.08)*F(-2.51+width*.5,0,0)
			local rim=part('Crescent',f,width,.56,.58,'9B57FF')
			local edge=part('Moonlight',f,.11,.58,.64,'FFE9A0',true)
			motion(function(t)
				local at=A(.13*sin(t*tau),.2*cos(t*tau),.12*sin(t*tau))*f
				move(rim,at)
				move(edge,at*F(width*.43,0,0))
			end)
		end
		local moon=part('Shadow',F(),2.78,2.78,2.78,'251857')
		moon.Shape=Enum.PartType.Ball
		local a=part('Dawn',F(),.19,1.03,.22,'FFF7BB',true)
		local b=part('Dawn',F(),.9,.18,.22,'FFF7BB',true)
		motion(function(t)
			move(moon,F(.16+.48*sin(t*tau),.2,-.32))
			local f=F(.67+1.25*cos(t*tau),.33+1.36*sin(t*tau),1.45)*A(0,0,t*tau)
			move(a,f) move(b,f)
		end)
	elseif id==161 then
		local function hull(t) return A(.18+.19*sin(t*tau),.36*cos(t*tau),.4) end
		piece("Satellite",1.17,1.51,1.14,gold,false,hull)
		node("Receiver",.72,ice,true,function(t) return hull(t)*F(0,1.03,0) end)
		for _,s in {-1,1} do
			piece("Boom",1.74,.17,.22,ice,true,function(t) return hull(t)*F(s*1.41,0,0) end)
			for i=1,3 do for j=-1,1 do
				piece("Solar",.55,.47,.12,j==0 and "2064DF" or deep,false,function(t)
					return hull(t)*F(s*(.55+i*.6),0,0)*A(.57*sin(t*tau),0,0)*F(0,.52*j,0)
				end,"glass")
			end end
		end
		ring("Radio",12,2.38,.1,hot,function(t) return A(.98,.36,t*tau) end)
	elseif id==162 then
		gem("Phobos",1.92,deep,function(t) return A(.52,0,t*tau) end)
		for i=1,27 do
			local r=.86+i*.067
			piece("Spiral",.4,.4,.64,i%2==0 and ice or body,i%4==0,function(t)
				return A(0,.36,0)*A(0,0,i*.42+t*tau)*F(r,0,(i-14)*.119)*A(.7,0,.2)
			end)
		end
	elseif id==163 then
		for i=1,5 do for j=0,6 do
			local y=(j-3)*.74
			local r=1.79-.09*(j-3)^2
			node("Thread",.48,(j==0 or j==6) and hot or body,j%2==0,function(t)
				return A(0,i*tau/5+j*1.02+t*tau,0)*F(0,y,r)
			end)
		end end
		node("CoreGlass",1.67,ice,true,function() return F() end)
	elseif id==164 then
		local function trail(t) return F(.24*sin(t*tau),.24*cos(t*tau),0)*A(.13,.35,-.84) end
		for i=-3,3 do
			local d=3.63-.23*i*i
			local plume=shard("Meteor",F(),d,.84,body,gold)
			motion(function(t) plume(trail(t)*F(0,-1.34,.12*i)*A(.14*sin(i+t*tau),0,.19*i)) end)
		end
		gem("Ice",1.64,hot,function(t) return trail(t)*F(0,-1.36,.1) end)
	elseif id==165 then
		node("Fireball",2.5,gold,true,function() return F() end)
		for i=1,3 do
			ring("Wake",12,1.43+.32*i,.16+.06*i,i==1 and ice or body,function(t)
				return A(.37*i,0,i*tau/3-2*t*tau)*F(.13,0,0)
			end,pi*1.24,false)
		end
	elseif id==166 then
		gem("Asteroid",2.29,deep,function(t) return A(t*tau,.8,.41) end)
		for i=1,14 do
			local d=.55+.19*(i%3)
			piece("Ore",d,d*.86,d, i%3==0 and gold or body,i%4==0,function(t)
				return A(.54*tau*sin(t*tau+i),i*2.41,0)*F(0,0,1.9+.43*cos(t*tau+i))*A(.71,.61,i)
			end)
		end
	elseif id==167 then
		for _,s in {-1,1} do
			for i=1,5 do
				local tip=shard("Tide",F(),2.52,1.32,body,i%2==0 and ice or hot)
				motion(function(t)
					tip(A(0,i*tau/5+s*t*tau,0)*F(0,s*.14,1.18)*A(-s*.45,0,s==1 and 0 or pi))
				end)
			end
		end
		ring("Storm",15,2.23,.23,"58FFF7",function(t) return A(1.37,.14,t*tau) end)
	elseif id==168 then
		for i=1,3 do
			boxFrame("Titan",.36+i*.51,.17,i==2 and gold or body,function(t)
				return A(.7*sin(t*tau+i*.84),.41*cos(t*tau+i),i*.36)
			end)
		end
	elseif id==169 then
		node("Jupiter",3.7,body,false,function() return F() end)
		for _,s in {-1,1} do
			ring("CloudBand",16,1.82,.33,s==1 and gold or hot,function(t)
				return A(.22,0,.32)*F(0,s*.53,0)*A(pi/2,0,s*t*tau)
			end,nil,false)
		end
		node("RedEye",.87,"FF4B38",true,function(t) return A(0,0,.32)*A(0,t*tau,0)*F(0,-.52,1.73) end)
		node("Io",.62,ice,true,function(t) return A(0,.3,t*tau)*F(2.64,0,0) end)
	elseif id==170 then
		for i=1,16 do
			local a=tau*i/16
			local h=if i%4==0 then 1.86 elseif i%2==0 then 1.08 else .66
			piece("Starlight",.33,h,.56,i%4==0 and ice or body,i%2==0,function(t)
				return A(0,0,a-t*tau)*F(0,1.12+h*.45+.22*cos(tau*t*2+i),0)
			end)
		end
		node("Rigel",1.94,"8EEBFF",true,function() return F() end)
	elseif id==171 then
		for _,s in {-1,1} do
			for i=1,8 do
				local a=(i-4.5)*.35
				local fang=shard("Antares",F(),1.14+.26*sin(i),.83,deep,"FF6D42")
				motion(function(t)
					fang(F(s*(.55+.25*sin(t*tau)),0,0)*A(0,.35*sin(t*tau+i),a-s*pi/2)*F(0,1.37,0))
				end)
			end
		end
		gem("Flare",1.41,gold,function(t) return A(.64,0,t*tau) end)
	elseif id==172 then
		spark("RoyalStar",6,1.61,gold,function(t) return A(0,.22,t*tau) end)
		for _,s in {-1,1} do
			ring("Binary",14,2.38,.18,hot,function(t)
				return A(s*.33,s*.89,.48*sin(t*tau))
			end)
			node("SolarTwin",.69,ice,true,function(t)
				return A(s*.33,s*.89,.48*sin(t*tau))*A(0,0,s*t*tau)*F(0,s*2.38,0)
			end)
		end
	elseif id==173 then
		for i=0,11 do
			local petal=shard("Canopus",F(),2.49,.94,i%2==0 and deep or body,ice)
			motion(function(t)
				petal(A(0,0,tau*(i/12+t))*A(.19+.62*sin(t*tau+i*pi),0,0))
			end)
		end
		node("Canopy",1.33,gold,true,function() return F(0,0,.4) end)
	elseif id==174 then
		for _,s in {-1,1} do
			local function center(t) return A(.6,.32,t*tau)*F(1.32*s,0,0) end
			node("Centaur",1.72,s==1 and deep or gold,s==-1,center)
			ring("Penumbra",14,1.24,.21,s==1 and ice or hot,function(t)
				return center(t)*A(.21,t*tau,s*.4)
			end)
		end
	elseif id==175 then
		for i=1,6 do
			local function axis(t) return A(.52,t*tau,.37)*(i<=4 and A(0,0,i*pi/2) or A(i==5 and pi/2 or -pi/2,0,0)) end
			local function at(t) return axis(t)*F(0,1.16+.42*sin(t*tau),0) end
			piece("Deneb",1.91,.54,1.91,i%3==0 and hot or body,false,at,"glass")
			piece("FacetLight",1.49,.13,.32,ice,true,function(t) return at(t)*F(0,.36,0) end)
		end
		node("Dawn",1.31,gold,true,function() return F() end)
	elseif id==176 then
		for _,s in {-1,1} do
			for i=1,8 do
				local d=.18+.115*(9-i)
				piece("Jet",d,.33,d,i%2==0 and body or ice,true,function(t)
					return A(.33,0,.73)*F(.13*sin(i+t*tau*2),s*(.22+i*.34),0)*A(0,t*tau+i,0)
				end)
			end
		end
		node("Blazar",1.71,coal,false,function() return F() end)
		ring("Accretion",19,2.05,.47,hot,function(t) return A(1.31,0,.72)*A(0,0,t*tau*2) end)
	elseif id==177 then
		for x=-2,2 do for y=-2,2 do
			if math.abs(x)+math.abs(y)>3 then continue end
			local phase=(x+2*y)*.86
			piece("Mosaic",.82,.82,.79,(x+y)%2==0 and body or hot,x==y,function(t)
				local a=phase+t*tau
				return A(.31*sin(t*tau),.39*cos(t*tau),.74)*F(x*.96,y*.96,.76*sin(a))*A(.51*cos(a),0,0)
			end)
		end end
	elseif id==178 then
		spark("Supergiant",8,2.93,body,function(t) return A(.18,.23,t*tau) end)
		spark("Corona",6,2.19,gold,function(t) return F(0,0,.39)*A(-.23,-.33,-t*tau) end)
		node("WhiteHot",1.95,ice,true,function() return F(0,0,.18) end)
		ring("Photon",16,2.66,.14,hot,function(t) return A(1.21,.57,t*tau) end)
	else
		return false
	end
	return true
end
