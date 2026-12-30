-- Rarity changes the silhouette. Finishes change material, inlay and orbiting
-- pieces. Neither is derived from the transient intensity of the reward show.
local V,F,A=Vector3.new,CFrame.new,CFrame.Angles
local pi,tau,sin,cos=math.pi,2*math.pi,math.sin,math.cos
local sides={-1,1}
local motes={"Spark","Coin","Diamond","Crystal","Pixel"}
local metal={"214BB1","03715C","2469D4","7531BD","F39612","B71A48","F8B849","5A21A8","175FCC","157581","664AD6","34184C"}
local lights={"77F6FF","96FFC9","65EEFF","FFA0FF","FFE27A","FF8839","FFFADE","E5ACFF","85FFF4","81FFCE","FFE28B","FF5ADB"}
local function hue(h,s,v) return Color3.fromHSV(h%1,s,v):ToHex() end
return function(row,frame,part,move,animate)
	local tier,id,skin=frame.tier,row.id,row.skin or 1
	local edge,glow=metal[tier],lights[tier]
	local tone=hue(row.hue/360,.77,.94)
	local dark=hue(row.hue/360+.03,.72,.28)
	local span=frame.radius
	local w=math.min(1,span/2.5)
	local half=frame.half
	local function orb(name,f,d,c,lit)
		local p=part(name,f,d,d,d,c,lit)
		p.Shape=Enum.PartType.Ball
		return p
	end
	local function hinge(name,at,x,y,z,c,lit,wedge)
		local p=part(name,at(0),x,y,z,c,lit,wedge)
		animate(function(t) move(p,at(t)) end)
		return p
	end
	local function diamond(name,f,d,c,lit)
		return part(name,f*A(0,0,pi/4),d,d,.46*d,c,lit)
	end
	-- An undercarriage fitted to the actual volume of the core. The two
	-- opposing faces remain visible at rest even in the smallest thumbnails.
	local foot=math.max(.14,2.96-half)
	local n=tier<4 and 1 or tier<9 and 2 or 3
	local shape=id%4
	for i=1,n do
		local y=-3+(i-.5)*foot/n
		local r=w*(.28+(.32+.11*shape)*i/n+.22*(n-1))
		local plate=part("Keel",F(0,y,0)*A(0,.25*shape,0),r*1.7,.67*foot/n,r*1.16,i==1 and edge or dark)
		if shape==1 or shape==3 then
			plate.Shape=Enum.PartType.Cylinder
			plate.Size=V(.65*foot/n,r*1.68,r*1.68)
			plate.CFrame=plate.CFrame*A(0,0,pi/2)
		end
		local wire=part("Conduit",F(0,y-.34*foot/n,.02)*A(0,.25*shape,0),r*1.28,.074,r*1.18,glow,true)
		animate(function(t) wire.Transparency=.13+.33*(1+sin(t*tau-i)) end)
	end
	-- Each tier has its own outline language, independent of the motion setting.
	if tier<=2 then
		-- Small signal fins and a physical status indicator.
		local ports=tier==1 and {0} or sides
		for _,s in ports do
			local x=.38*s
			local dy=math.max(.14,2.8-half)
			part("Receiver",F(x,2.79-dy*.5,0),.09,dy,.09,dark)
			orb("LinkLight",F(x,2.82,0),.32,glow,true)
		end
	elseif tier<=4 then
		for _,s in sides do
			for i=1,tier-1 do
				local a=s*(.17+.27*(i-1))
				local q=.72+.3*i
				hinge(tier==3 and "Prong" or "PrismFin",function(t)
					return A(0,0,a+.037*s*sin(t*tau+i))*F(0,2.95-q*.5,-.34)
						*A(0,s*pi/2,0)
				end,.31,q,.38,if i==1 then glow else tone,i==1,true)
			end
		end
	elseif tier==5 then
		-- A three-point crown with a cut stone set in its brow.
		part("Diadem",F(0,2.17,-.23),2.18,.27,.54,edge)
		for i=-1,1 do
			local f=F(.83*i,2.19,-.23)*A(0,0,-.34*i)
			local d=i==0 and .78 or .54
			for _,s in sides do
				part("Crown",f*F(.14*s,d*.5,0)*A(0,s*pi/2,0),.44,d,.28,if s==1 then edge else glow,false,true)
			end
		end
		diamond("Ruby",F(0,2.2,.09),.39,"FF425E",true)
	elseif tier==6 or tier==7 then
		for _,s in sides do
			for i=1,4 do
				local k=i/4
				local function fan(t)
					local q=sin(t*tau+i*.48)
					return F(s*w*(1+.83*k),1.78-1.6*k+.12*q,-.9)
						*A(.17,s*pi*.5,0)*A(s*(.29+.72*k+.1*q),0,0)
				end
				hinge(tier==6 and "Phoenix" or "FlightFeather",fan,.28,2.16-.62*k,.49*w,
					i==1 and glow or i%2==0 and edge or tone,i==1,true)
			end
		end
		if tier==7 then
			for i=1,12 do
				local f=A(0,i*tau/12,0)*F(0,2.85,.94)
				part("Halo",f,.49,.13,.21,i%3==0 and edge or glow,i%3~=0)
			end
		else
			diamond("Ember",F(0,2.6,0),.53,glow,true)
		end
	elseif tier==8 or tier==9 then
		-- An orrery with a moon at the zenith, or a branching constellation.
		if tier==8 then
			local moon=orb("Dawn",F(0,2.56,0),.85,tone)
			moon.Material=Enum.Material.SmoothPlastic
			local f=F(0,2.56,0)*A(0,0,-.29)*A(0,0,pi/2)
			part("SaturnRing",f,.095,1.76,1.76,glow,true).Shape=Enum.PartType.Cylinder
		else
			diamond("NorthStar",F(0,2.61,0),.51,glow,true)
		end
		for _,s in sides do
			local last=V(0,2.62,-.52)
			for i=1,3 do
				local v=V(s*span*.25*i,2.32-.28*(i-1)^2+.18*cos(id+i*s),-.7)
				local p=orb("Satellite",F(v),tier==8 and .38+.11*(i%2) or .27,i%2==0 and tone or glow,true)
				if tier==9 then
					part("Starmap",CFrame.lookAt((v+last)*.5,last),.07,.07,(v-last).Magnitude,glow,true)
				end
				last=v
				animate(function(t) p.Transparency=.27*(1+sin(t*tau+i*s)) end)
			end
		end
	elseif tier==10 then
		for i=-3,3 do
			local f=A(0,0,i*.257*w)*F(0,2.66,-.69*w)
			local major=i%3==0
			part("Hour",f,major and .27 or .14,major and .65 or .42,.33,major and "FFE588" or glow,major)
			if not major then diamond("Escapement",f*F(0,-.46,0),.136,glow,true) end
		end
		for _,s in sides do
			local d=math.min(1.34,.4+foot)
			part("Chain",F(s*.91,-2.61+d*.5,-.21),.072,d,.072,"FEC05F")
			diamond("Counterweight",F(s*.91,-2.61,-.21),.4,edge)
		end
	elseif tier==11 then
		-- Two incomplete paths disappear behind the body and cross at the top.
		for _,s in sides do
			for i=1,8 do
				local u=i/9
				local f=F(s*span*.74*sin(pi*u),2.86-5.72*u,w*(-.79+.52*s*cos(tau*u)))
					*A(0,.16,s*math.cos(pi*u)*.64)
				local p=part("InfinityRail",f,.13,.68,.19,i%2==1 and edge or glow,i%2==0)
				animate(function(t) p.Transparency=.31*(1+sin(t*tau-s*u*tau)) end)
			end
		end
		diamond("LoopKey",F(0,2.6,-.49),.54,glow,true)
	else
		-- A different upper horizon for each Secret world. Finite, solid
		-- struts support the shape, rather than a particle cloud at its edges.
		local eclipse=id==100 or id==103 or id==104 or id==106 or id==113
		local reef=id>=201 and id<=203
		local garden=id>=211 and id<=213
		local crystal=id>=216 and id<=218
		local rainbow=id>=221 and id<=223
		local n=if reef then 5 elseif crystal then 3 elseif rainbow then 7 else 6
		for i=1,n do
			local a=(i-(n+1)*.5)/n
			local x=span*1.45*a
			local c=rainbow and hue(i/n,.82,1) or i%2==0 and tone or edge
			local y=2.61-2.85*a*a
			if eclipse then
				local f=F(x,y,-.55)*A(0,0,-a*.93)
				part("Fracture",f,.31,.7,.36,dark)
				part("Fissure",f*F(0,.14,.19),.115,.43,.045,glow,true)
			elseif reef or garden then
				local d=.4+.2*cos(a*pi)
				local bud=orb(reef and "Foam" or "Bud",F(x,y,-.5),d,c)
				local eye=diamond(reef and "FoamLight" or "Anther",F(x,y,-.15),.14,glow,true)
				animate(function(t)
					local f=F(x,y+.075*sin(t*tau+5*a),-.5)
					move(bud,f) move(eye,f*F(0,.05,.32)*A(0,0,pi/4))
				end)
			else
				local h=crystal and 1.6 or .77
				local f=F(x,y+.37-h*.5,-.62)*A(0,0,-a*.64)
				part("Skyline",f,.38*w,h,.47,c)
				part("Skylight",f*F(0,.29*h,.248),.22*w,.27*h,.05,glow,true)
			end
		end
		-- Floating underside with several descending luminous seams.
		for _,s in sides do
			for j=1,3 do
				local h=math.min(1.51,.49+foot*.6)*(1.12-.21*j)
				local f=F(s*span*(.14+.15*j),-2.92+h/2+.24*j,-.46)*A(0,0,-.13*s*j)
				part("Mantle",f,.39*w,h,.51,j%2==0 and dark or tone)
				part("Vein",f*F(0,-.05,.26),.12*w,h*.82,.072,j%2==0 and glow or "7AFCFF",true)
			end
		end
	end
	-- Finish-specific jewellery. XL adds two folding outriggers.
	if skin>1 or row.giant then
		for _,s in sides do
			local f=F(span*.67*s,-1.67,.33)*A(0,0,s*.65)
			if skin==2 then
				part("GiltGuard",f,.84*w,.39,.33,"FFBE31").Material=Enum.Material.Metal
				diamond("Seal",f*F(0,0,.2),.25*w,"FFF3AF",true)
			elseif skin==3 or skin==4 then
				for j=1,3 do
					local p=part(skin==3 and "CutGlass" or "Beryl",f*F(s*(j-2)*.24*w,.19*(j%2),0)
						*A(0,0,skin==3 and pi/4 or s*.24),.32*w,skin==3 and .32*w or .86,.29,glow)
					p.Material=Enum.Material.Glass p.Transparency=.19
				end
			elseif skin==5 then
				for i=1,5 do
					part("SpectralTile",f*F(w*(i-3)*.22,.16*cos(i),0),.2*w,.39,.23,glow,true,false,i/5)
				end
			end
			if row.giant then
				for k=1,3 do
					hinge("Outrigger",function(t)
						return F(s*span*(.54+.078*k),.7*k-1,-.38)
							*A(0,s*pi/2,0)*A(s*(.42+.18*sin(t*tau)),0,0)
					end,.22*w,1.07*w,.3*w,if k==3 then glow else tone,k==3,true)
				end
			end
		end
	end
	local count=math.min(9,2+math.floor(tier/2)+(skin>1 and 2 or 0))
	local d=({.15,.28,.24,.14,.21})[skin]*math.max(.62,w)
	for i=1,count do
		local p=part(motes[skin],F(),skin==2 and .088 or d,skin==4 and .55*w or d,d,glow,skin~=2,false,i/count)
		if skin==2 then p.Shape=Enum.PartType.Cylinder p.Material=Enum.Material.Metal end
		animate(function(t)
			local q=(i/count+t)%1
			local a=q*tau
			local v=V(.82*span*cos(a),2.51*sin(a),.28*span*sin(a*2+id))
			local tilt=if skin==2 then A(0,a,pi/2) elseif skin==3 then A(0,.32*sin(a),pi/4) else A(.25,a,.32)
			move(p,F(v)*tilt)
		end)
	end
end
