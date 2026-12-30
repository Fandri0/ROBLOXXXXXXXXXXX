-- Individual silhouettes for the late campaign. Local axes match the HUD camera (+Z).
local V,F,A=Vector3.new,CFrame.new,CFrame.Angles
local sin,cos,pi,tau=math.sin,math.cos,math.pi,math.pi*2
local function flash(t) return math.max(0,cos(t*tau))^6 end
local function segment(a,b)
	local d=b-a
	return CFrame.lookAt((a+b)*.5,b,math.abs(d.Unit.Y)>.95 and Vector3.xAxis or Vector3.yAxis),d.Magnitude
end
local selected={
	[46]=true,[48]=true,[50]=true,[53]=true,[56]=true,[60]=true,[61]=true,
	[64]=true,[65]=true,[66]=true,[72]=true,[74]=true,[78]=true,[79]=true,
	[82]=true,[84]=true,[86]=true,[89]=true,[92]=true,[93]=true,[95]=true,
	[96]=true,[97]=true,[99]=true,[104]=true,[105]=true,[106]=true,[107]=true,
}
return function(row,part,move,animate,glass,shard,resize)
	local id=row.id
	if not selected[id] then return false end
	local function motion(sample)
		sample(0)
		animate(sample)
	end
	local function ball(name,f,d,c,lit)
		local p=part(name,f,d,d,d,c,lit)
		p.Shape=Enum.PartType.Ball
		return p
	end
	local drum=A(0,pi/2,0)
	local function disk(name,f,d,z,c,lit)
		local p=part(name,f*drum,z,d,d,c,lit)
		p.Shape=Enum.PartType.Cylinder
		return p
	end
	local function rod(name,a,b,w,c,lit)
		local pose,length=segment(a,b)
		return part(name,pose,w,w,length+.02,c,lit)
	end
	local function group()
		local offsets={}
		local function add(p,f)
			offsets[p]=f
			return p
		end
		local function set(f)
			for p,offset in offsets do move(p,f*offset) end
		end
		return add,set
	end
	local function ring(name,r,w,depth,n,c,lit)
		local add,set=group()
		for i=1,n do
			local f=A(0,0,i*tau/n)*F(0,r,0)
			add(part(name,f,2*r*math.tan(pi/n)+.03,w,depth,c,lit),f)
		end
		return set
	end

	if id==46 then
		-- Symbiosis. A pair of different koi chasing each other nose to tail.
		for index=0,1 do
			local body=index==0 and "00B2AE" or "FF6751"
			local fin=index==0 and "80FFFF" or "FFD24B"
			local add,set=group()
			for i=0,4 do
				local f=A(0,0,i*.315)*F(0,1.56,0)
				local w=1.38-.19*i
				add(part("Koi",f,.87,w,w*.81,i==2 and "FFF6C1" or body),f)
			end
			for _,s in {-1,1} do
				local f=F(.13,1.56+s*.36,.56)
				add(ball("Eye",f,.31,"102043"),f)
				add(ball("Glimmer",f,.11,"FFFFFF",true),f*F(.04,.04,.13))
				add(part("Fin",F(),.83,.32,.5,fin),A(0,0,.49)*F(0,1.56+.61*s,0)*A(0,0,-.55*s))
			end
			local tail={}
			for _,s in {-1,1} do tail[s]=shard("Tail",F(),.96,.68,body,fin) end
			motion(function(t)
				local f=A(.15*sin(t*tau),0,index*pi-t*tau+.48)
				set(f)
				for s,blade in tail do
					blade(f*A(0,0,1.43)*F(0,1.56,0)*A(0,0,pi/2+s*.49+.21*sin(2*tau*t)))
				end
			end)
		end
		ball("Seed",F(),.73,"FDFFA8",true)
	elseif id==48 then
		-- Astral. A jewel kite with hinged sapphire sails and a ribbon tail.
		local add,set=group()
		for _,s in {-1,1} do
			local tilt=s*.79
			local f=A(0,0,tilt)*F(0,1.3,0)
			add(part("Spar",f,.21,2.64,.25,"DDFDFF",true),f)
			for i=1,7 do
				local q=(i-.5)/7
				local h=(1-q)*2.87+.28
				local pose=F(s*q*2.35,.58+.59*q,0)*A(0,-s*.15,0)
				add(part("Sail",pose,.37,h,.27,i%2==1 and "1A61E7" or "12C4EA"),pose)
			end
			add(ball("Tip",F(),.36,"FFE699",true),F(s*2.22,1.25,0))
		end
		add(part("Crest",F(),1.1,1.1,.69,"FE4FC5"),F(0,.64,.31)*A(0,0,.78))
		add(ball("Star",F(),.53,"FFF7C6",true),F(0,.64,.73))
		local links={}
		for i=1,10 do links[i]=part("Tail",F(),i%3==0 and .75 or .17,.39,.2,i%3==0 and "F35CE5" or "82FEFF",i%3~=0) end
		motion(function(t)
			local f=F(0,.16*sin(t*tau),0)*A(.16,.33*sin(t*tau),-.22+.12*cos(t*tau))
			set(f)
			for i,p in links do
				local a=t*tau-i*.6
				move(p,f*F(.075*i*sin(a),.04-i*.28,.34*cos(a))*A(0,0,.46*cos(a)))
			end
		end)
	elseif id==50 then
		-- Labyrinth. A runner retraces a square spiral from the entrance to the gem.
		local base=A(-.18,.16,.09)
		part("Board",base,4.2,4.2,.88,"370F49")
		local path={V(-1.87,-1.87,.52),V(-1.87,1.87,.52),V(1.87,1.87,.52),V(1.87,-1.87,.52),
			V(-1.12,-1.87,.52),V(-1.12,1.13,.52),V(1.13,1.13,.52),V(1.13,-1.12,.52),
			V(-.37,-1.12,.52),V(-.37,.37,.52),V(.37,.37,.52),V(.37,-.37,.52)}
		for i=1,#path-1 do
			local a,b=base*path[i],base*path[i+1]
			rod("Circuit",a,b,.23,"FF3E94")
			ball("Turn",F(a),.29,"FF87C7",true)
		end
		part("Exit",base*F(.37,-.37,.59)*A(0,0,.78),.52,.52,.4,"FFB45D",true)
		for j=0,3 do
			local p=ball("Runner",F(),.46-.07*j,"FFF6AF",true)
			motion(function(t)
				local q=((t-j*.01)%1)*(#path-1)
				local k=math.floor(q)+1
				move(p,base*F(path[k]+(path[k+1]-path[k])*(q%1))*F(0,0,.21))
			end)
		end
	elseif id==53 then
		-- Phantom. A hood with a pitch-dark visor; its fringe fades into pixels.
		local add,set=group()
		for i=-3,3 do
			local h=3.21-.15*i*i
			add(part("Hood",F(),.546,h,1.85,math.abs(i)>=2 and "6352DF" or "4B37A8"),F(i*.55,.76-.064*i*i,0))
		end
		add(part("Mask",F(),2.69,1.73,.46,"0E0A31"),F(0,.33,.92))
		for _,s in {-1,1} do
			add(part("Gaze",F(),.43,.81,.21,"86FFFD",true),F(.72*s,.43,1.14)*A(0,0,.09*s))
			add(part("Cheek",F(),.46,.18,.21,"FB5FB7"),F(s*.98,-.12,1.15))
			add(part("Claw",F(),.79,.92,.79,"8677FE"),F(s*1.93,-.62,.76)*A(.2,0,.36*s))
		end
		local hem={}
		for i=-3,3 do
			hem[i]={part("Cloak",F(),.52,1.11,1.16,"4730AB"),part("Fade",F(),.37,.37,.37,"88C1FF",true)}
		end
		motion(function(t)
			local f=F(0,.16*sin(t*tau),0)*A(0,.21*cos(t*tau),.1*sin(t*tau))
			set(f)
			for i,pair in hem do
				local q=(t+i/7)%1
				local link=f*F(i*.52,-1.12+.33*sin(q*tau),0)
				move(pair[1],link)
				move(pair[2],link*F(0,-.6-.61*q,0)*A(q*pi,.4,.7))
				pair[2].Transparency=q
			end
		end)
	elseif id==56 then
		-- Aether. A concert harp plucks its own strings.
		local a,b,c=V(-1.71,-2.16,0),V(-1.71,2.05,0),V(2.06,1.39,0)
		rod("Pillar",a,b,.46,"FFBE44")
		rod("Soundbox",a,c,.47,"35BD91")
		rod("Neck",b,c,.36,"F89B3C")
		for _,p in {a,b,c} do ball("Knot",F(p),.71,"FFF1A3",true) end
		for i=1,8 do
			local q=i/9.3
			local top=b+(c-b)*q
			local bottom=a+(c-a)*q
			local topString=part("String",F(),.075,.075,1,"6CFFCA",true)
			local bottomString=part("String",F(),.075,.075,1,"6CFFCA",true)
			local spark=ball("Note",F(),.26,"FFF788",true)
			motion(function(t)
				local attack=flash(t-i/8)
				local mid=(top+bottom)*.5+V(.13*sin(7*t*tau)*attack,0,.51*attack)
				local f0,l0=segment(top,mid)
				local f1,l1=segment(mid,bottom)
				move(topString,f0) resize(topString,.075,.075,l0)
				move(bottomString,f1) resize(bottomString,.075,.075,l1)
				move(spark,F(mid))
			end)
		end
	elseif id==60 then
		-- Elysium. A floating four-column sanctuary with a radiant inner altar.
		for i=1,3 do
			part("Stair",F(0,-1.95+i*.23,0),4.69-i*.36,.24,2.24-i*.26,i==2 and "D99A36" or "EEF8EE")
		end
		for i=-3,3,2 do
			local x=i*.51
			part("Column",F(x,0,0),.35,2.54,.56,"FFF8CC")
			for _,s in {-1,1} do part("Cap",F(x,1.06*s,0),.59,.23,.73,"EBA932") end
			local light=part("Blessing",F(),.1,.57,.11,"F9FF84",true)
			motion(function(t) move(light,F(x,.78*cos(t*tau+i),.3)) end)
		end
		part("Entablature",F(0,1.37,0),4.05,.37,1.42,"FFE67A")
		shard("Pediment",F(0,1.51,0),1.01,4.13,"3FA580","8BE195")
		local star=part("Altar",F(),.82,.82,.82,"FAFB77",true)
		motion(function(t) move(star,F(0,.32*sin(t*tau),.34)*A(.51,t*tau,.78)) end)
		for i=-3,3 do
			local cloud=ball("Cloud",F(),.76+.18*cos(i*3),"F5FCE7")
			motion(function(t) move(cloud,F(.58*i,-2.06+.18*sin(t*tau+i),.41*cos(i))) end)
		end
	elseif id==61 then
		-- Benchmark. The two weighing pans seek equilibrium.
		part("Fulcrum",F(0,-.3,0),.29,4.16,.39,"11785C")
		disk("Base",F(0,-2.26,0)*A(pi/2,0,0),2.01,.36,"FFC35A")
		ball("Crown",F(0,1.99,0),.86,"86FF96",true)
		local beam=part("Beam",F(),3.99,.23,.23,"FFB92E")
		disk("Axle",F(0,1.31,.43),.52,.26,"FFC35A")
		disk("Pivot",F(0,1.31,.59),.27,.13,"613741")
		disk("Foot",F(0,-2.05,0)*A(pi/2,0,0),1.35,.27,"BA6C37")
		for i=1,7 do
			local p=part("Gauge",F(0,.98-i*.36,.24),i%2==1 and .39 or .23,.12,.17,"BCFF86",true)
			motion(function(t) p.Transparency=.69*(1-flash(t-i/7)) end)
		end
		local pans={}
		for _,s in {-1,1} do
			local add,set=group()
			pans[s]=set
			for _,dir in {-1,1} do
				local f,d=segment(V(0,0,0),V(dir*.67,-1.99,0))
				add(part("Chain",f,.075,.075,d,"FFE38D",true),f)
			end
			add(disk("Pan",F(),1.56,.21,"FFC548"),F(0,-2,0)*A(pi/2,0,0)*drum)
			add(disk("Rim",F(),1.34,.16,"955028"),F(0,-2.13,0)*A(pi/2,0,0)*drum)
			add(ball("Pin",F(),.39,"FFE671",true),F())
			if s==1 then add(ball("Sphere",F(),.91,"ABFF55"),F(0,-1.45,0))
			else add(part("Cube",F(),.7,.7,.7,"29D98A"),F(0,-1.49,0)*A(.14,.55,.12)) end
		end
		motion(function(t)
			local f=F(0,1.31,.27)*A(0,0,.34*cos(t*tau))
			move(beam,f)
			for s,set in pans do set(F(f*V(s*1.78,0,0))) end
		end)
	elseif id==64 then
		-- Cosmir. A copper shuttle banks away from its own ion trail.
		local add,set=group()
		add(part("Hull",F(),1.72,2.65,1.42,"FFE0B5"),F(0,.29,0))
		add(part("Band",F(),1.85,.49,1.51,"F9681F"),F(0,-.55,0))
		add(disk("Rim",F(),1.11,.26,"8A351F"),F(0,.54,.79)*drum)
		add(disk("Window",F(),.82,.33,"5CFFFF",true),F(0,.54,.8)*drum)
		local nose=shard("Nose",F(),1.12,1.84,"EF3625","FF9437")
		local fins={}
		for _,s in {-1,1} do
			fins[s]=shard("Stabilizer",F(),1.58,1.17,"C43221","FF8936")
			add(part("Vent",F(),.72,.44,.8,"522B40"),F(.47*s,-1.15,0))
		end
		local plumes={}
		for i=1,10 do plumes[i]=ball("Ion",F(),.51-.025*i,i%2==0 and "FFF767" or "FF9A2E",true) end
		motion(function(t)
			local f=A(.16*sin(t*tau),.19*cos(t*tau),-.39+.09*sin(t*tau))
			set(f) nose(f*F(0,1.53,0))
			for s,blade in fins do blade(f*F(s*1.1,-1.37,0)*A(0,0,s*.22)) end
			for i,p in plumes do
				local q=(t*2+i/10)%1
				move(p,f*F((-1)^i*.49*(1-q),-1.42-1.42*q,.12*sin(q*tau)))
				p.Transparency=q*q
			end
		end)
	elseif id==65 then
		-- Perseus. A winged blade with a rotating shield.
		disk("Buckler",F(),3.48,.65,"193F77")
		disk("Face",F(0,0,.29),3.29,.19,"2357B6")
		local trim=ring("Trim",1.58,.18,.17,18,"FEBE3A")
		trim(F(0,0,.35))
		local studs={}
		for i=1,8 do studs[i]=ball("Rivet",F(),.26,"FFFA8A",true) end
		local blade=shard("Blade",F(),3.31,1.02,"76CEFD","FFFFFE")
		local hilt=part("Hilt",F(),.37,1.06,.36,"A54C2A")
		local guard=part("Guard",F(),2.13,.32,.5,"FEAC31")
		local gem=ball("Pommel",F(),.63,"FFE866",true)
		local wings={}
		for _,s in {-1,1} do
			wings[s]={}
			for j=1,3 do wings[s][j]=shard("Wing",F(),2-.24*j,.56,"DA8631","FFE26F") end
		end
		motion(function(t)
			local a=t*tau
			local f=F(0,-.98+.24*cos(a),.73)*A(0,.38*sin(a),-.13*sin(a))
			blade(f) move(hilt,f*F(0,-.64,0)) move(guard,f) move(gem,f*F(0,-1.29,0))
			for i,p in studs do move(p,A(0,0,a+i*tau/8)*F(0,1.27,.46)) end
			for s,feathers in wings do
				for j,wing in feathers do wing(F(s*1.26,.81-.41*j,-.08)*A(0,0,-s*(.46+.33*j+.12*sin(a)))) end
			end
		end)
	elseif id==66 then
		-- Parallax. A two-eyed survey drone whose telescopes look at different depths.
		part("Bridge",F(0,.12,-.38),3.41,1.77,1.35,"163868")
		for _,s in {-1,1} do
			local x=1.16*s
			disk("Telescope",F(x,0,0),2.34,1.66,"279248")
			disk("Mount",F(x,0,.61),2.05,.74,"1F352C")
			for i=1,6 do
				local f=F(x,0,.98)*A(0,0,i*tau/6)*F(0,.91,0)
				part("Screw",f,.16,.12,.12,"A6E766")
			end
			local focus=disk("Lens",F(),1.56,.54,"5EFA98")
			local eye=disk("Aperture",F(),.79,.15,"0D233C")
			local glint=ball("Glare",F(),.28,"E0FFE3",true)
			rod("Stalk",V(.85*s,1,0),V(1.38*s,1.96,0),.15,"243251")
			ball("Radar",F(1.38*s,1.96,0),.54,"F4ED49",true)
			part("Strut",F(.92*s,-1.36,-.37),.42,1.47,.73,"33567D")
			part("Tread",F(s*1.17,-2.05,.08),1.08,.41,1.34,"93DE39")
			motion(function(t)
				local f=F(x,0,1.12+.315*s*cos(t*tau))
				move(focus,f*drum)
				local view=f*F(.26*sin(t*tau),.21*s*cos(t*tau),.28)
				move(eye,view*drum) move(glint,view*F(-.16,.19,.09))
			end)
		end
	elseif id==72 then
		-- Empyrean. A plumed bird rises on two independently fanning wings.
		part("Chest",F(0,-.15,0)*A(.14,0,.78),1.55,1.55,.97,"15885F")
		ball("Head",F(0,.86,0),1.61,"77E947")
		shard("Bib",F(0,-.1,.54)*A(0,0,pi),.92,1.01,"FF992E","FFF77B")
		for i=1,3 do
			part("Star",F((i-2)*.28,-.34,.88)*A(0,0,.78),.17,.17,.19,"FFFFAC",true)
		end
		shard("Beak",F(0,.88,.86)*A(0,0,pi),.68,.78,"FFAA1C","FFF586")
		for _,s in {-1,1} do
			ball("Eye",F(s*.42,1.02,.64),.33,"112C53")
			ball("Glint",F(s*.42-.05,1.09,.77),.115,"FFFFFF",true)
			for j=1,6 do
				local feather=shard("Plume",F(),2.37-j*.13,.68,j%2==1 and "1CBD6B" or "0C8F6A","BCF541")
				motion(function(t)
					local a=j*.24+.42+.29*sin(t*tau-j*.17)
					feather(F(s*.67,.38-j*.16,-.18)*A(.19,0,-s*a))
				end)
			end
		end
		for i=-1,1 do
			local tail=shard("Tail",F(),2.09-.29*math.abs(i),.67,"159FA4","FDFA79")
			motion(function(t) tail(F(.28*i,-.69,0)*A(.19*cos(t*tau),0,pi+i*.36+.19*sin(t*tau))) end)
			shard("Crest",F(i*.24,1.48,0)*A(0,0,-i*.45),.98-.19*math.abs(i),.46,"F69E22","FFEA4A")
		end
	elseif id==74 then
		-- Limit. Sand drains from one vessel into the other, then the frame inverts.
		local add,set=group()
		for _,s in {-1,1} do
			add(part("Plate",F(),3.37,.32,1.92,"8B5CFC"),F(0,s*2.35,0))
			add(part("Inlay",F(),3.17,.13,2.01,"FECB67",true),F(0,s*2.26,0))
			add(part("Rod",F(),.21,4.52,.32,"462689"),F(s*1.49,0,0))
			for _,d in {-1,1} do
				local pose,len=segment(V(.14*d,0,0),V(1.23*d,s*2.09,0))
				add(glass(part("Glass",pose,.18,1.04,len,"BD9AFF")),pose*A(0,0,pi/2))
			end
		end
		local layers={}
		for i=1,6 do
			layers[i]={
				part("Sand",F(),1,.21,.89,"FF9A37"),
				part("Dune",F(),1,.21,.89,"FFCB58"),
			}
		end
		local grains={}
		for i=1,10 do grains[i]=part("Grain",F(),.16,.22,.21,"FFF990",true) end
		motion(function(t)
			local q=math.min(1,t/.8)
			local f=A(0,0,pi*math.clamp((t-.8)/.2,0,1))
			set(f)
			for i,pair in layers do
				local h=(i-.5)*.198
				for j,p in pair do
					local fill=if j==1 then 1-q else q
					local sign=if j==1 then 1 else -1
					resize(p,2.19-h,.21,.89)
					move(p,f*F(0,sign*(2.11-h),0))
					p.Transparency=1-math.clamp(6*fill-i+1,0,1)
				end
			end
			for i,p in grains do
				local r=(3*t+i/10)%1
				move(p,f*F(.37*sin(i*3)*math.abs(r-.5),1.42-2.84*r,0))
			end
		end)
	elseif id==78 then
		-- Nexus. Bus traces converge from six little processing nodes.
		part("Board",A(.22,.15,.78),2.22,2.22,.86,"217577")
		part("Die",F(0,0,.49)*A(0,0,.78),1.47,1.47,.33,"08384F")
		local chip=part("Processor",F(),.79,.79,.43,"DFFF64",true)
		motion(function(t) move(chip,F(0,0,.79)*A(0,0,t*tau)) end)
		for i=1,6 do
			local f=A(0,0,i*tau/6)
			part("Trace",f*F(0,1.65,0),.23,1.11,.23,"0A485F")
			part("Pad",f*F(0,2.25,0),1.07,.91,.69,"76A628")
			part("Pin",f*F(0,2.25,.36),.71,.59,.19,"D2F943")
			local signal=part("Signal",F(),.34,.34,.34,"FEFEAE",true)
			motion(function(t)
				local q=(t*2+i/6)%1
				move(signal,f*F(0,2.26-1.27*q,.55))
				signal.Transparency=q*q
			end)
		end
	elseif id==79 then
		-- Chord. A miniature synthesizer plays a broken chord.
		local axis=F(0,-1.29,0)*A(.98,0,0)
		part("Case",axis,4.41,.63,2.19,"10264E")
		for i=1,9 do
			local white=part("Ivory",F(),.414,.27,1.74,"DDFFE1")
			local black
			if i~=3 and i~=7 and i~=9 then black=part("Ebony",F(),.26,.41,.92,"214067") end
			motion(function(t)
				local f=axis*F((i-5)*.454,.42-.18*flash(t-i/9),.09)
				move(white,f)
				if black then move(black,f*F(.22,.19,-.37)) end
			end)
		end
		local add,set=group()
		for _,s in {-1,1} do
			add(ball("Note",F(),.81,"66EA2B"),F(s*.95-.29,.38+.19*s,0))
			add(part("Stem",F(),.23,1.56,.27,"78FE4D"),F(s*.95,1.11+.19*s,0))
		end
		add(part("Bar",F(),2.17,.39,.39,"C0FF6F",true),F(0,1.92,0)*A(0,0,.19))
		motion(function(t) set(F(.17*cos(t*tau),.21*sin(t*tau),0)*A(0,.33*cos(t*tau),.11*sin(t*tau))) end)
	elseif id==82 then
		-- Meridian. A desk globe spins slowly inside a fixed brass meridian.
		local f=F(0,.41,0)*A(.21,0,-.39)
		ball("Ocean",f,3.54,"0C738B")
		local frame=ring("Meridian",2.14,.21,.23,18,"F9B43E")
		frame(f)
		part("Axle",f,.22,4.55,.22,"EEB048")
		part("Support",F(0,-2.05,0),.48,.85,.48,"A24A2B")
		disk("Stand",F(0,-2.43,0)*A(pi/2,0,0),2.37,.37,"F2A548")
		for i=-1,1 do
			local r=math.sqrt(1.81^2-i*i*.74)
			local lat=ring("Latitude",r,.11,.08,12,"77EDFE",true)
			lat(f*F(0,i*.87,0)*A(pi/2,0,0))
		end
		for i=1,16 do
			local a=i*tau/16
			local tile=part("Land",F(),.65,.54,.32,"27D596")
			motion(function(t)
				move(tile,f*A(.42*cos(a*3),a+t*tau,0)*F(0,.92*sin(a*3),1.63)*A(.45*sin(a*3),0,.41))
			end)
		end
	elseif id==84 then
		-- Archive. Hot pink pages pass from one side of an illuminated codex to the other.
		local f=A(-.24,.15,-.11)
		part("Spine",f,.53,4.17,.77,"870F63")
		for _,s in {-1,1} do
			local side=f*A(0,-s*.2,0)*F(1.1*s,0,0)
			part("Cover",side,2.25,4.13,.37,"D13185")
			part("Page",side*F(0,0,.24),2.1,3.73,.27,"FFDEC4")
			for i=1,6 do
				local w=.75+.63*math.abs(sin(i*s+.42))
				part("Text",side*F(0,1.56-.43*i,.41),w,.13,.09,"B63877")
			end
			part("Glyph",side*F(0,-1.34,.4)*A(0,0,pi/4),.37,.37,.11,"FF7B3A",true)
		end
		for i=1,2 do
			local leaf=glass(part("Leaf",F(),1.92,3.48,.075,"FF89D3"))
			motion(function(t)
				local q=(t+i*.5)%1
				move(leaf,f*F(0,0,.48)*A(0,-.22-q*(pi-.44),0)*F(.96,0,0))
				leaf.Transparency=.38+.62*math.abs(2*q-1)^6
			end)
		end
	elseif id==86 then
		-- Aeon. A double helix with pulses racing in opposite directions.
		for i=1,14 do
			local u=(i-1)/13
			local left=ball("Adenine",F(),.72,"FF9625")
			local right=ball("Thymine",F(),.72,"FFDA4A")
			local rung=part("Pair",F(),2.57,.14,.18,"FFF794",true)
			motion(function(t)
				local f=A(0,tau*(u*1.38-t),0)*F(0,(u-.5)*4.84,0)
				local r=1.22+.27*flash(t-u)
				move(left,f*F(r,0,0)) move(right,f*F(-r,0,0))
				move(rung,f) resize(rung,r*2,.14,.18)
				rung.Transparency=.74-.66*flash(t+u)
			end)
		end
	elseif id==89 then
		-- Infinite. A continuous figure-eight, its crossing separated in depth.
		local function infinity(a)
			return V(1.39*sin(a*2),2.35*sin(a),.74*cos(a))
		end
		local add,set=group()
		for i=1,40 do
			local a,b=infinity((i-1)*tau/40),infinity(i*tau/40)
			local f,len=segment(a,b)
			add(part("Loop",f,.61,.56,len+.21,i<=20 and "F0C928" or "74BC39"),f)
		end
		local sparks={}
		for i=1,10 do sparks[i]=ball("Runner",F(),.69-.046*i,"FEFFAE",true) end
		motion(function(t)
			local f=A(.15*cos(t*tau),.2*sin(t*tau),-.29)
			set(f)
			for i,p in sparks do move(p,f*F(infinity(t*tau-i*.16)+V(0,0,.22))) end
		end)
	elseif id==92 then
		-- Tesseract. Three independently rotating layers of a mechanical puzzle.
		for j=-1,1 do
			local add,set=group()
			for i=-1,1 do
				for k=-1,1 do
					if i==0 and k==0 then continue end
					local f=F(i*1.13,0,k*1.13)
					add(part("Cell",f,1.055,1.05,1.055,"113458"),f)
					local color=({"4CFFD2","189CB8","B3FF58"})[(i+j+2*k)%3+1]
					if k~=0 then add(part("Mark",F(),.88,.88,.1,color),f*F(0,0,.53*k)) end
					if i~=0 then add(part("Mark",F(),.1,.88,.88,color),f*F(.53*i,0,0)) end
					if j==1 then add(part("Top",F(),.86,.11,.86,color),f*F(0,.53,0)) end
				end
			end
			motion(function(t)
				local q=(t+j*.2)%1
				local a=pi*.25*(1-cos(tau*q))
				set(A(.38,.47,.13)*F(0,j*(1.15+.24*flash(q-.18)),0)*A(0,a*(-1)^j,0))
			end)
		end
		ball("Core",F(),1.02,"F5FF8C",true)
	elseif id==93 then
		-- Multiverse. Three linked windows showing a planet, a mountain and a sun.
		local f={}
		for i=1,3 do
			local a=(i-1)*tau/3
			f[i]=F(1.52*sin(a),1.52*cos(a),0)
			local orb=ring("Window",1.14,.19,.32,13,({"D67BFF","55D1FE","F886BE"})[i])
			orb(f[i])
			disk("Sky",f[i],2.08,.27,"252060")
		end
		ball("Planet",f[1]*F(0,0,.19),1.07,"827AFF")
		local belt=ring("Orbit",.7,.12,.12,10,"FFCF44",true)
		motion(function(t) belt(f[1]*F(0,0,.26)*A(0,0,.38)*A(1.05,0,t*tau)) end)
		for j=-1,1 do
			shard("Peak",f[2]*F(.38*j,-.49,.33),1.16-.37*math.abs(j),.8,"3A8ACB","FFEBF3")
		end
		ball("Nova",f[3]*F(0,0,.28),.92,"FFA534",true)
		for j=1,6 do
			local ray=part("Ray",F(),.21,.31,.23,"FFE551",true)
			motion(function(t) move(ray,f[3]*A(0,0,j*tau/6+t*tau)*F(0,.69,.34)) end)
		end
		local link=ball("Traveller",F(),.55,"ECFFFF",true)
		motion(function(t) move(link,F(1.52*sin(t*tau),1.52*cos(t*tau),.85)) end)
	elseif id==95 then
		-- Portal. The stone arch encloses a rippling surface. Sparks travel through it.
		for _,s in {-1,1} do
			for i=1,5 do
				local f=F(1.74*s,.86-i*.59,0)
				part("Stone",f,.62,.56,.98,i%2==0 and "136778" or "204974")
				part("Rune",f*F(0,0,.51)*A(0,0,pi/4),.22,.22,.11,"6FFFDE",true)
			end
		end
		for i=-4,4 do
			local f=F(0,.24,0)*A(0,0,i*pi/9)*F(0,1.74,0)
			part("Arch",f,.59,.65,1.01,i%2==1 and "177F84" or "29487D")
		end
		part("Key",F(0,2.09,.49)*A(0,0,.78),.71,.71,.67,"B8F857",true)
		part("Step",F(0,-2.32,0),4.49,.37,1.47,"176594")
		for i=-5,5 do
			local h=3.63-.052*i*i
			local p=glass(part("Surface",F(),.26,h,.19,i%2==0 and "38EFDB" or "2486AC"))
			local glint=part("PortalLight",F(),.19,.47,.22,"D8FFEF",true)
			motion(function(t)
				local q=t*tau+i*.84
				local f=F(i*.254,-2.1+h*.5,.34*sin(q))
				move(p,f)
				move(glint,f*F(0,(h*.5-.29)*cos(q),.13))
			end)
		end
	elseif id==96 then
		-- Everest. A signal flag on a snowy volcanic mesa.
		for i=1,3 do
			local width=4.48-i*.59
			part("Mesa",F(0,-.96-i*.41,0)*A(0,i*.32,0),width,.45,width*.66,"A64437")
			part("Lava",F(0,-.76-i*.41,0)*A(0,i*.32,0),width+.07,.11,width*.68,"FF6925",true)
		end
		for i=-2,2 do
			local f=F(i*.75,-1.23,.23*math.abs(i))*A(0,.15*i,-.063*i)
			local h=3.12-.91*math.abs(i)
			shard("Rock",f,h,2.01-.18*math.abs(i),"983339","FF8654")
			shard("Snow",f*F(0,h*.64,.09),h*.36,.82-.06*math.abs(i),"FDE4DA","FFFEEF")
		end
		part("Flagpole",F(0,2.11,0),.11,1.32,.11,"663655")
		for i=1,6 do
			local cloth=part("Pennant",F(),.23,.62,.11,i==3 and "FFFFFF" or "FF312B")
			motion(function(t) move(cloth,F(i*.2,2.42+.1*cos(t*tau-i*.6),.17*sin(t*tau-i*.6))) end)
		end
		for i=1,10 do
			local p=part("Ash",F(),.18,.18,.18,"FFC327",true)
			motion(function(t)
				local q=(t+i/10)%1
				move(p,F((-1)^i*(1.9+.3*q),-1.11+2.56*q,.57*cos(i))*A(q*pi,.4,.7))
				p.Transparency=q*q
			end)
		end
	elseif id==97 then
		-- Duplex. Connected towers and two lift cars acting as counterweights.
		local f=A(-.16,.22,0)
		for _,s in {-1,1} do
			local tower=f*F(1.34*s,.11*s,0)
			part("Tower",tower,1.43,4.36,1.33,"71442B")
			part("Roof",tower*F(0,2.1,0),1.57,.32,1.49,"FCA824")
			for i=1,6 do
				for j=-1,1,2 do
					local p=part("Window",tower*F(.3*j,2.19-i*.61,.67),.39,.38,.09,"FFFF83",true)
					motion(function(t) p.Transparency=.13+.63*flash(t+(i+j*s)/6) end)
				end
			end
			local rail=f*F(.47*s,0,.67)
			part("Rail",rail,.14,4.33,.16,"F9EA5C")
			local car=part("Lift",F(),.68,.78,.62,"FF9229")
			local glassPane=part("Door",F(),.48,.46,.12,"A6FFFF",true)
			motion(function(t)
				local pose=rail*F(0,s*1.61*sin(t*tau),.2)
				move(car,pose)
				move(glassPane,pose*F(0,0,.31))
			end)
		end
		part("Skybridge",f*F(0,1.82,-.33),2.56,.38,.49,"FFF199",true)
		part("Foundation",f*F(0,-2.16,0),4.39,.35,1.68,"FEAA2C")
	elseif id==99 then
		-- Absolute. A black monolith inscribed with mint glyphs.
		local base=A(-.15,.32,0)
		part("Monolith",base,2.2,3.98,1.36,"0C2232")
		for _,s in {-1,1} do
			shard("Facet",base*F(0,s*1.94,0)*A(0,0,s==1 and 0 or pi),.87,2.18,"0D6157","73F189")
			part("Spine",base*F(s*.98,0,.7),.12,3.91,.13,"76FA94",true)
			for i=-2,2 do
				local wing=part("Satellite",F(),.56,.54,.56,"18AD7F")
				motion(function(t)
					local u=t*tau+i*.63
					move(wing,F(s*(1.6+.59*math.abs(cos(u))),i*.78,.91*sin(u))*A(.48,u,.69))
				end)
			end
		end
		for i=1,7 do
			for j=1,3 do
				local f=base*F((j-2)*.38,1.92-i*.48,.74)*A(0,0,((i+j)%3-1)*pi/4)
				local p=part("Glyph",f,.12,.34,.12,"B1FF80",true)
				motion(function(t) p.Transparency=.69*(1-flash(t-i/7)) end)
			end
		end
	elseif id==104 then
		-- Oblivion. An abyssal mouth with two rows of mechanical teeth.
		disk("Void",F(0,0,-.31),3.49,.62,"0D142A")
		local spiral=ring("Maw",1.24,.32,.28,14,"482381")
		motion(function(t) spiral(A(.3*sin(t*tau),.24*cos(t*tau),t*tau)) end)
		for i=1,14 do
			local a=i*tau/14
			local scale=part("Carapace",F(),.98,.93,1.05,i%2==0 and "4B8F37" or "193E42")
			local tooth=shard("Tooth",F(),1.15,.79,"C0FF6E","FEFFAD")
			motion(function(t)
				local u=t*tau
				local f=A(0,0,a+.16*cos(u))*F(0,2.11+.29*sin(u),0)
				move(scale,f)
				tooth(f*F(0,-.18,.57)*A(.16+.51*cos(u),0,pi))
			end)
		end
		for i=1,10 do
			local p=part("Prey",F(),.21,.23,.23,"FFE485",true)
			motion(function(t)
				local q=(t+i/10)%1
				move(p,A(0,0,q*tau+i)*F(0,1.43*(1-q),.41+1.79*(1-q))*A(q*pi,.52,.7))
				p.Transparency=q
			end)
		end
	elseif id==105 then
		-- Mirage. A floating castle and its inverted reflection drift apart.
		for _,s in {-1,1} do
			local add,set=group()
			local walls=s==1 and "FB90CF" or "673199"
			local roof=s==1 and "C03498" or "5364C1"
			add(part("Bridge",F(),3.88,.41,1.34,walls),F(0,.35,0))
			for j=-1,1 do
				local h=1.44-.42*math.abs(j)
				local x=j*1.23
				add(part("Keep",F(),1,h,.91,walls),F(x,.51+h*.5,0))
				add(part("Turret",F(),.86,.86,.76,roof),F(x,.46+h,0)*A(0,0,.78))
				add(part("Window",F(),.28,.54,.12,"FFE8A9",true),F(x,.46+h*.5,.48))
				add(ball("Beacon",F(),.24,"F6FB9B",true),F(x,1.07+h,0))
			end
			motion(function(t) set(F(.24*s*sin(t*tau),.13*s,0)*A(0,.25*cos(t*tau),s==1 and 0 or pi)) end)
		end
		for i=1,12 do
			local cloud=ball("Mist",F(),.67-.16*cos(i),"FCB1FA")
			motion(function(t)
				local u=(i/12+t)*tau
				move(cloud,F(2.42*cos(u),.13*sin(3*u),.92*sin(u)))
			end)
		end
	elseif id==106 then
		-- Singular. Two funnels of matter meet at a dark pinch point.
		local axis=A(.12,0,.31)
		ball("EventHorizon",F(),1.81,"130E2C")
		for _,s in {-1,1} do
			local lip=ring("Throat",1.81,.22,.21,14,"97FCFF",true)
			motion(function(t) lip(axis*F(0,s*(2.14+.09*cos(t*tau)),0)*A(1.57,0,t*tau*s)) end)
			for i=1,24 do
				local p=part("Infall",F(),.54,.41,.51,i%3==0 and "50FECB" or "039FB7",i%4==0)
				motion(function(t)
					local q=(i/24+t)%1
					local r=.49+1.31*(1-q)^2
					local f=axis*A(0,2*q*tau+i*pi,0)*F(r,s*(2.13-1.93*q),0)
					move(p,f*A(.52,0,.78))
					p.Transparency=1-math.min(1,12*q,12*(1-q))
				end)
			end
		end
	elseif id==107 then
		-- Genesis. A luminous tree roots into a miniature planet.
		ball("World",F(0,-1.51,0),2.65,"2457C6")
		local ocean=ring("CloudBelt",1.28,.22,.26,15,"52DDE3")
		motion(function(t) ocean(F(0,-1.51,0)*A(1.24,.46,t*tau)) end)
		rod("Trunk",V(0,-.55,0),V(0,1.35,0),.52,"5432A5")
		rod("Sap",V(0,-.55,.27),V(0,1.35,.27),.14,"EEFBFF",true)
		for i=1,7 do
			local a=tau*i/7
			local branch=V(1.63*cos(a),1.09+.47*sin(a*3),1.07*sin(a))
			local root=V(1.23*cos(a),-1.19,1.23*sin(a))
			rod("Root",V(0,0,0),root,.19,"73DAFF",true)
			rod("Bough",V(0,.14,0),branch,.3,"7435C4")
			local bud=ball("Canopy",F(branch),1.24,i%2==0 and "14D7C6" or "12ADD2")
			local fruit=ball("Fruit",F(),.34,"FFDA44",true)
			motion(function(t)
				local f=F(branch+V(.15*sin(t*tau+a),.17*cos(t*tau+a),0))
				move(bud,f)
				move(fruit,f*F(.21,-.35,.45))
			end)
		end
		ball("Crown",F(0,1.65,0),1.91,"2ED7B5")
		local star=part("Star",F(),.68,.68,.68,"FFF474",true)
		motion(function(t) move(star,F(0,2.31+.14*sin(t*tau),.47)*A(.52,t*tau,.78)) end)
	end
	return true
end
