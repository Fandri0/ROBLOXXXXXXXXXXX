-- One construction for thumbnails, placement, the garden and the reveal. The optional
-- second result samples an absolute pose; no tweens, connections or accumulated drift.
local V,F,A,C=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromHex
local sin,cos,pi,tau=math.sin,math.cos,math.pi,2*math.pi
local white=C('FFFFFF')
local function unit(x) return math.clamp(x,0,1) end
local function crest(x) return math.max(0,cos(tau*x))^6 end
local function rainbow(a,lit) return Color3.fromHSV(a%1,lit and .52 or .84,1) end
local hues={0,.115,.536,.413}
local motes={'Spark','Coin','Diamond','Crystal','Pixel'}
local function segment(a,b)
	return CFrame.lookAt((a+b)*.5,b),(a-b).Magnitude+.035
end
return function(row,cf)
	local m=Instance.new('Model') m.Name='Core' m.WorldPivot=cf
	local id,skin=row.id,row.skin
	local steps,spectrum={},{}
	local origin,scale=cf,1
	local function animate(fn) table.insert(steps,fn) end
	local function move(p,f)
		p.CFrame=origin*(f+(scale-1)*f.Position)
	end
	local function part(name,pose,x,y,z,color,lit,wedge,phase)
		local p=Instance.new(wedge and 'WedgePart' or 'Part')
		p.Name=name p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false p.CastShadow=false
		p.Size=V(x,y,z) p.CFrame=cf*pose
		local c=color and C(color) or Color3.fromHSV(row.hue/360,.8,1)
		if skin==5 then
			local offset=phase or (pose.X+pose.Y*1.6)*.11
			c=rainbow(offset,lit)
			table.insert(spectrum,{p,offset,lit})
		elseif skin>1 then
			local _,_,b=c:ToHSV()
			c=Color3.fromHSV(hues[skin],lit and .45 or .88,.44+.56*b)
		end
		p.Color=c p.Material=lit and Enum.Material.Neon or Enum.Material.SmoothPlastic
		if not lit and not wedge then p.TopSurface=Enum.SurfaceType.Studs end
		p.Parent=m
		return p
	end
	local function glass(p)
		p.Material=Enum.Material.Glass p.Transparency=.18 p.Reflectance=.1
		return p
	end
	-- Two sloped facets and a fine seam, sharing a local hinge.
	local function shard(name,base,len,w,dark,hot)
		local pieces={}
		for _,s in {-1,1} do
			local offset=A(0,s*pi/2,0)*F(0,len*.5,-w/4)
			pieces[part(name,base*offset,.44,len,w/2,s==1 and dark or hot,false,true)]=offset
		end
		local seam=F(0,len*.41,.24)
		pieces[part('Seam',base*seam,.062,len*.79,.07,hot,true)]=seam
		return function(f) for p,offset in pieces do move(p,f*offset) end end
	end
	if id==1 then -- Pulse: contract two arcs before writing the next white stroke.
		for _,s in {-1,1} do
			local arc={}
			for i=0,13 do
				local f=A(0,s*.29,s*(i-6.5)*.198)*F(s*1.99,0,0)
				arc[part('Arc',f,.7,.475,.88,i<5 and '3852ED' or i<10 and '039FF7' or '32F8FF')]=f
				local edge=f*F(-s*.27,0,.449)
				arc[part('Edge',edge,.09,.423,.05,'70F8FF',true)]=edge
			end
			animate(function(t)
				local offset=F(s*(.19-.53*crest(t)),0,0)
				for p,f in arc do move(p,offset*f) end
			end)
		end
		local stroke=part('Stroke',A(0,0,.55),.38,2.4,.4,'FFFFFF',true)
		animate(function(t)
			local q=(t+.12)%1
			move(stroke,F(0,math.min(q,.55)*1.6-.25,.1)*A(0,0,.55))
			stroke.Size=V(.38,.25+2.32*crest(q-.14),.4)*scale
			stroke.Transparency=unit((q-.23)*4)
		end)
	elseif id==11 or id==13 then -- Staircase / glitch slices
		for i=-2,2 do
			local stair=id==11
			local f=F(stair and 0 or .43*sin(i*2),i*.84,0)*A(-.15,stair and i*.46 or 0,0)
			local slab=part('Slice',f,3.09,.54,3.09,stair and '10BC8D' or 'DE218A')
			if stair then glass(slab) end
			local edge=F(0,.29,0)
			local rim=part('Step',f*edge,3.12,.08,3.12,stair and '96FF99' or 'FF76BA',true)
			animate(function(t)
				local pose
				if stair then
					local lift=.5-.5*cos(t*tau)
					pose=F(0,i*(.66+.36*lift),0)*A(-.15,i*.56*lift,0)
					rim.Transparency=.79*(1-crest(t-(i+2)/5))
				else
					local shift=unit((t-.18)*3)*unit((.87-t)*22)
					pose=F((-1)^i*(.5+.12*i)*shift,i*.79,0)*A(-.15,0,0)
				end
				move(slab,pose) move(rim,pose*edge)
			end)
		end
	elseif id==21 then
		for j=1,3 do
			local f=A(0,0,j*tau/3)
			local bar=part('Bracket',f*F(0,-1.23,0),4.52,.62,.65,'9844F4')
			local tip=part('Joint',f*F(2.07,-.92,.17),.47,1.22,.69,'D6A3FF',true)
			animate(function(t)
				local spread=.5+.5*cos(tau*t)
				local pose=f*F(0,-.52*spread,.5*(j-2))*A(0,.61*spread,.29*spread)
				move(bar,pose*F(0,-1.23,0)) move(tip,pose*F(2.07,-.92,.17))
			end)
		end
	elseif id==30 or id==31 then
		local fan=id==31
		local palette={'953FFF','FF69AA','37C4FF','FFB914'}
		for i=1,12 do
			local a=fan and (i-6.5)*.245 or i*tau/12
			local coral=i%2==1
			local c=fan and palette[i%4+1] or coral and 'FF4662' or 'FF7B09'
			local pivot=F(0,fan and -1.52 or 0,0)
			local ray=shard('Ray',pivot*A(0,0,a)*F(0,.53,0),coral and 1.91 or 2.46,.82,c,coral and 'FF9884' or 'FFD724')
			animate(function(t)
				local pulse=crest(t-i/12)
				local angle=fan and a*(.78-.22*cos(tau*t)) or a
				local r=fan and .52 or coral and .14+1.02*pulse or .52-.24*cos(tau*t)
				ray(pivot*A(.14*sin(i),0,angle)*F(0,r,0))
			end)
			if fan then
				local pose=F((i%4-1.5)*.81,1+math.floor((i-1)/4)*.79,-.81)
				local tile=part('Mosaic',pose,.75,.73,.11,c,true)
				animate(function(t) tile.Transparency=.16+.72*(1-crest(t-i/12)) end)
			end
		end
		part('Sun',F(0,fan and -1.52 or 0,.3)*A(0,0,pi/4),.84,.84,.64,'FFF381',true)
	elseif id==39 then
		local function knot(t)
			return V((sin(t)+2*sin(2*t))*.92,-(cos(t)-2*cos(2*t))*.92-.32,-sin(3*t)*.94)
		end
		for i=1,54 do
			local a,b=knot((i-1)*tau/54),knot(i*tau/54)
			local mid=(a+b)*.5
			local f=CFrame.lookAt(mid,b,mid.Unit)
			part('Ribbon',f,.93,.81,(b-a).Magnitude+.17,i%3==0 and '11DA89' or '09B781',false,false,i/54)
			local seam=part('Trace',f*F(0,-.392,0),1,.09,(b-a).Magnitude+.11,'B4FF93',true,false,i/54)
			animate(function(t) seam.Transparency=.84*(1-crest(t-i/54)) end)
		end
	elseif id==2 then
		local drop=part('Drop',F(0,1.51,0),.55,.55,.55,'D3FFFF',true)
		animate(function(t) move(drop,F(0,2.62-3.68*unit(t*2.35)^2,0)) drop.Transparency=unit((t-.41)*7) end)
		for j=1,3 do
			local ring={}
			for i=1,16 do
				local pose=A(.32,0,0)*A(0,i*tau/16,0)
				local p=part('Ripple',pose*F(0,0,j*.82),j*.34,.16,.22,'29DFFF',j==2)
				ring[p]=pose
			end
			animate(function(t)
				local q=(t-.36-(j-1)/3)%1
				local radius=.51+2.48*q
				for p,f in ring do
					move(p,f*F(0,0,radius)) p.Size=V(.408*radius,.16,.22)*scale p.Transparency=q^3
				end
			end)
		end
	elseif id==12 then
		for _,s in {-1,1} do
			local rot=A(0,.28*s,s*pi/2)
			local prism=shard('Prism',F(2.4*s,0,0)*rot,1.62,3.2,'028BC2','82FFFF')
			animate(function(t) prism(F(s*(2.33-.56*cos(t*tau)),0,0)*rot) end)
		end
		for i,c in {'FF6192','FFB64D','BFFF3A','33DEFF','B976FF'} do
			local beam=part('Spectrum',A(0,0,(i-3)*.21),2.52,.15,.17,c,true)
			animate(function(t)
				local spread=.5-.5*cos(t*tau)
				move(beam,A(0,0,(i-3)*.26*spread)) beam.Size=V(1.05+2.44*spread,.15,.17)*scale
			end)
		end
	elseif id==22 or id==23 then
		for i=1,32 do
			local spiral=id==22
			local a=i*tau/16
			local f=A(0,a,0)*F(spiral and i*.056+.65 or i<=16 and 1.21 or 2.2,spiral and i*.13-2 or 0,0)
			local h=spiral and .54 or 2+1.17*sin(a*3)+.54*cos(a*2)
			local body=part('Band',f,.35,h,spiral and 1 or .37)
			local cap=part('Beat',f*F(0,h/2,0),.37,.13,.39,'FFFF9B',true)
			animate(function(t)
				local pose
				if spiral then
					local q=crest(t-i/32)
					pose=A(0,t*tau+.32*q,0)*f*F(.45*q,.27*q,0)
				else
					h=1.6+.88*sin(3*a+tau*t*(i<=16 and 2 or 3))+.26*cos(a*2-tau*t)
					pose=F(0,h*.5-1+.83*crest(t-.9),0)*f
					body.Size=V(.35,h,.37)*scale
				end
				move(body,pose) move(cap,pose*F(0,h/2,0))
			end)
		end
	elseif id==40 then
		for j=1,5 do
			for i=1,4 do
				local a=i*pi/2+.11*j
				local f=F(0,0,1.9-.63*j)*A(0,0,a)*F(2.73-.32*j,0,0)
				local frame=glass(part('Frame',f,.26,5.63-.64*j,.37,'287DFF'))
				local dawn=part('Dawn',f,.12,5.63-.64*j,.42,'FFB28F',true)
				animate(function(t)
					local pose=F(0,0,.38*sin(t*tau-.59*j))*f
					move(frame,pose) move(dawn,pose) dawn.Transparency=1-crest(t-(j+cos(a))/6)
				end)
			end
		end
	elseif id==41 then
		for _,s in {-1,1} do
			for j=1,4 do
				local axis=A(0,0,j*pi/2)
				local star=shard('Star',F(s*1.18,s*.54,0)*axis,1.78,.85,s==1 and '6453FF' or '16AFFF','F2BAFF')
				animate(function(t)
					local x=s*(.5+.5*cos(t*tau))
					star(F(x*1.18,x*.54,s*.08)*A(0,x*.74,t*tau*s)*axis)
				end)
			end
		end
	elseif id==47 then
		local colors={'2756FF','3234BE','6E45FF','0B85FF','14D7FC'}
		local function wave(back)
			local base=back and F(1.16,.41,-1.19) or F()
			for j=0,back and 2 or 4 do
				local r=1.16+(back and .62 or .368)*j
				local function at(t)
					local a=-2.26+t*(4.48-.092*j)
					return V(-.12-r*cos(a)+.72*t+.69*(1-t)^7,r*sin(a),.24*sin(t*4)-j*.106)
				end
				for i=1,14 do
					local pose,d=segment(at((i-1)/14),at(i/14))
					local f=base*pose
					local bar=glass(part(back and 'Echo' or 'Wave',f,.409,.432,d,colors[j+1],false,false,i/14))
					local color=bar.Color
					animate(function(t)
						local pulse=crest(t-i/16-(back and .22 or 0))
						move(bar,F(0,.19*pulse,0)*f)
						if skin~=5 then bar.Color=color:Lerp(skin==1 and C('5DFFFF') or white,.67*pulse) end
					end)
				end
			end
		end
		wave(false) if row.giant then wave(true) end
	elseif id==100 then
		for _,s in {-1,1} do
			local function wedge(x) return A(0,0,.34+(s==1 and pi or 0))*F(x,-2.61,0) end
			local split=shard('Rift',wedge(.89),5.31,1.34,'0F0B27','421269')
			animate(function(t) split(wedge(.73+.59*crest(t-.41))) end)
		end
		for i=1,8 do
			local function bolt(w)
				return segment(V(w*(-1)^i,(i-5)*.63,.32),V(-w*(-1)^i,(i-4)*.63,.32))
			end
			local pose,d=bolt(.26)
			local p=part('Bolt',pose,.145,.16,d,'FFFFFF',true)
			animate(function(t)
				local f,len=bolt(.19+.42*crest(t-.41))
				move(p,f) p.Size=V(.145,.16,len)*scale p.Transparency=.9*(1-crest(t-.37-i*.038))
			end)
		end
	elseif id==3 then -- Bit: eight corners lock together on a luminous data point.
		part('Data',A(.45,0,pi/4),1.35,1.35,1.35,'DAB9FF',true)
		for i=0,7 do
			local corner=V(i%2*2-1,math.floor(i/2)%2*2-1,math.floor(i/4)*2-1)
			local function pose(t)
				return A(.37,tau*t+.53,.34)*F(corner*(1.02+.32*crest(t-i/8)))
			end
			local cell=part('Corner',pose(0),1.49,1.49,1.49,i%3==0 and 'B954FF' or '7A27EE')
			animate(function(t) move(cell,pose(t)) end)
		end
	elseif id==6 then -- Shard: the outer splinters rise in sequence.
		for i=-2,2 do
			local function pose(t)
				return F(i*.36,-2.16+.63*crest(t-i/5),-.17*math.abs(i))*A(.19*i,0,-.37*i)
			end
			local lift=shard('Splinter',pose(0),4.85-1.11*math.abs(i),1.45,'FF530F','FFB740')
			animate(function(t) lift(pose(t)) end)
		end
	elseif id==14 then -- Channel: opposite points of a four-way relay send packets.
		part('Hub',A(0,0,pi/4),1.33,1.33,1.33,'FFBDE4',true)
		for j=1,4 do
			local angle=A(0,0,j*pi/2+.24)
			local ray=shard('Port',angle*F(0,.66,0),1.85,1.52,'B81082','FF4FAB')
			local packet=part('Packet',angle*F(0,2.7,0),.48,.48,.48,'FFE4F9',true)
			animate(function(t)
				local q=(t+j*.5)%1
				ray(angle*F(0,.62+.29*crest(q),0))
				move(packet,angle*F(0,1.15+1.93*q,.49)) packet.Transparency=q^4
			end)
		end
	elseif id==16 then -- Module: a chip between two counter-rotating clamps.
		part('Chip',A(.1,.35,.2),1.74,1.74,1.74,'FFE576',true)
		for _,s in {-1,1} do
			for i=-4,4 do
				local f=A(0,0,i*.264)*F(s*2.15,0,0)
				local clamp=part('Contact',f,.64,.54,1.05,math.abs(i)==4 and 'FFF0B7' or 'FFB900',math.abs(i)==4)
				animate(function(t) move(clamp,A(s*.43*sin(t*tau),s*t*tau,0)*f) end)
			end
		end
	elseif id==24 then -- Vector: a rising arrow and two stacked chevrons.
		local tip=shard('Tip',F(0,.14,0),2.29,4.35,'00B672','9BFF41')
		animate(function(t) tip(F(0,.22+.56*crest(t),0)) end)
		for j=1,2 do
			for _,s in {-1,1} do
				local f=F(.96*s,.54-j*1.14,0)*A(0,0,-s*.55)
				local bar=part('Chevron',f,2.27,.55,.72,j==1 and '35EE72' or 'B6FF8A',j==2)
				animate(function(t) move(bar,F(0,.54*crest(t+j*.14),0)*f) end)
			end
		end
	elseif id==27 then -- Spectrum: a beam fans out into seven colour bands.
		local base=F(0,-1.37,0)
		part('Splitter',base*A(0,0,pi/4),1.38,1.38,1.1,'FFB12D')
		for i,c in {'FF2654','FF8616','FFDE27','7AFF26','17ECFF','2688FF','B04FFF'} do
			local function pose(t) return base*A(0,0,(i-4)*(.27+.12*cos(t*tau))) end
			local band=part('Laser',pose(0)*F(0,1.95,0),.45,3.54,.48,c)
			local light=part('Flare',pose(0)*F(0,3.79,0),.64,.64,.6,c,true)
			animate(function(t)
				local f=pose(t) move(band,f*F(0,1.95,0)) move(light,f*F(0,3.79+.41*crest(t-i/7),0))
			end)
		end
	elseif id==32 then -- Tapestry: the fabric ripples diagonally through a diamond weave.
		local palette={'FFCF12','D63653','6F177D','FF790C'}
		for i=-2,2 do
			for j=-2,2 do
				local ring=math.abs(i)+math.abs(j)
				local f=A(0,0,.24)*F(.87*i,.87*j,0)
				local tile=part('Weave',f,.8,.8,.38,palette[ring%4+1],ring%4==0)
				animate(function(t)
					local w=sin(t*tau-.96*i-.67*j)
					move(tile,f*F(0,0,.69*w)*A(.21*w,-.47*w,0))
				end)
			end
		end
	elseif id==42 then -- Kaleidoscope: twin six-sided irises fold through one another.
		part('Prism',A(.54,.44,.77),1.36,1.36,1.36,'FFF3BC',true)
		for _,s in {-1,1} do
			for j=1,6 do
				local function pose(t)
					return A(0,0,j*tau/6+s*(pi/12+tau*t))*F(0,.57+.31*sin(t*tau),s*.39)*A(.34*s*cos(t*tau),0,s*.22)
				end
				local blade=shard('Facet',pose(0),2.21,1.23,s==1 and 'DC0636' or 'FF6417',s==1 and 'FF6661' or 'FFDC47')
				animate(function(t) blade(pose(t)) end)
			end
		end
	elseif id==4 then -- Ray: a pink binary star linked by a fine beam.
		local link=part('Link',F(),3,.12,.14,'FFB5E4',true)
		local function tilt(t) return A(0,.54*sin(t*tau),.47+.38*cos(t*tau)) end
		animate(function(t) move(link,tilt(t)) end)
		for _,s in {-1,1} do
			local function pivot(t) return tilt(t)*F(s*1.41,0,0) end
			local heart=part('Heart',pivot(0),.7,.7,.7,'FFE2FD',true)
			animate(function(t) move(heart,pivot(t)*A(.36,0,t*tau)) end)
			for i=1,4 do
				local axis=A(0,0,i*pi/2)
				local ray=shard('Ray',pivot(0)*axis,i%2==0 and 1.24 or 1.79,.74,'DB2374','FF76CE')
				animate(function(t) ray(pivot(t)*A(0,0,s*t*tau)*axis) end)
			end
		end
	elseif id==7 then -- Stroke: a brush of slices paints a travelling slash.
		for j=-3,3 do
			local function pose(t)
				return A(0,.32,.55)*F(j*.61,.65*cos(tau*t+j*.71),.17*j)
			end
			local h=4-.58*math.abs(j)
			local strip=part('Stripe',pose(0),.48,h,.87,j%2==0 and '1762F3' or '394CC1')
			local nib=part('Nib',pose(0)*F(0,h/2,0),.49,.38,.9,'8BEBFF',true)
			animate(function(t)
				local f=pose(t) move(strip,f) move(nib,f*F(0,h/2,0))
			end)
		end
	elseif id==15 or id==43 then -- Quartz geode / Prismar, crowned with gold prisms.
		local royal=id==43
		local count=royal and 7 or 4
		for _,s in {-1,1} do
			local core=shard('Crystal',A(0,0,s==-1 and pi or 0),2.56,2.38,royal and 'FF812B' or '056CBC',royal and 'FFE64A' or '30EAFF')
			animate(function(t) core(A(0,t*tau,s==-1 and pi or 0)*F(0,.28*crest(t),0)) end)
		end
		for j=1,count do
			local a=j*tau/count
			local function orbit(t)
				if royal then return A(.42,t*tau+a,0)*F(2.21,.38*sin(2*a+t*tau),0)*A(0,0,-.38) end
				return A(0,a+.62*sin(t*tau),0)*F(1.02,-1.46,0)*A(0,0,-.58-.18*cos(t*tau))
			end
			local point=shard('Spire',orbit(0),royal and 1.69 or 2.67,.88,royal and 'D15B09' or '008FDC',royal and 'FFD74F' or '7DF7FF')
			animate(function(t) point(orbit(t)) end)
			if royal then
				local gem=glass(part('Crown',orbit(0)*F(0,-.56,0),.86,.86,.86,'FFAE26'))
				animate(function(t) move(gem,orbit(t)*F(0,-.56,0)*A(.5,a+t*tau,.7)) end)
			end
		end
	elseif id==17 then -- Coil: a spring closes around a white-hot spindle.
		part('Spindle',F(),.39,4.52,.39,'FFF3A1',true)
		for i=0,35 do
			local function turn(t)
				return A(0,(i/12+t)*tau,0)*F(1.74,(i-17.5)*(.105+.035*cos(t*tau)),0)
			end
			local copper=part('Turn',turn(0),.57,.58,1.04,i%4==0 and 'FFF968' or 'F6B51A',i%4==0)
			animate(function(t) move(copper,turn(t)) end)
		end
	elseif id==25 then -- Photon: a bright five-pointed star alternately expands and contracts.
		part('Nucleus',A(.45,.27,.68),1.53,1.53,1.53,'FFF291',true)
		for j=1,10 do
			local a=j*pi/5
			local axis=A(0,0,a)
			local beam=shard('Photon',axis*F(0,.56,0),j%2==0 and 2.11 or 1.07,1.25,'FF840E','FFCC28')
			animate(function(t) beam(A(0,0,.24*sin(t*tau))*axis*F(0,.54+.39*cos(t*tau+a*5),0)) end)
		end
	elseif id==28 then -- Neon: a violet loop chases its own luminous reflection.
		for i=1,24 do
			local a=i*tau/24
			local f=A(0,0,a)*F(2.17,0,0)
			local tube=part('Tube',f,.6,.59,.79,'A91DEC')
			local edge=part('Gas',f*F(0,0,.44),.23,.57,.17,'FF81FF',true)
			animate(function(t)
				local pose=A(.37*cos(t*tau),.41*sin(t*tau),0)*f*F(0,0,.43*sin(3*a-t*tau))
				move(tube,pose) move(edge,pose*F(0,0,.44)) edge.Transparency=.8*(1-crest(t-i/24))
			end)
		end
	elseif id==33 then -- Soliton: two opposing crests pass through each other.
		for _,s in {-1,1} do
			for i=-9,9 do
				local function wave(t)
					local q=(i+9)/24-t
					local h=crest(q)
					return F(s*i*.29,s*(1.68*h-.39),s*.39)*A(0,0,.81*sin(tau*q)*h^.5)
				end
				local tile=part('Crest',wave(.22),.29,.78,.62,s==1 and '0077FF' or '1DEAFF')
				local line=part('Foam',wave(.22)*F(0,s*.39,0),.3,.14,.64,'AAFAFF',true)
				animate(function(t) local f=wave(t) move(tile,f) move(line,f*F(0,s*.39,0)) end)
			end
		end
	elseif id==5 then -- Signal: a travelling peak runs across seven glass meters.
		for j=-3,3 do
			local function pose(t)
				return F(j*.68,-.72+1.12*crest(t-j/8)+.39*cos(2*tau*t+j),0)
			end
			local bar=glass(part('Level',pose(0),.55,2.52,.83,'98F412'))
			local mark=part('Peak',pose(0)*F(0,1.31,0),.57,.28,.84,'F5FF79',true)
			animate(function(t)
				local f=pose(t) move(bar,f) move(mark,f*F(0,1.31,0))
			end)
		end
	elseif id==8 then -- Tick: a clock spring advances in eight little clicks.
		for i=0,29 do
			local r=.44+i*.071
			local function pose(t)
				local turn=(math.floor(t*8)+unit(t*40%5)^.5)/8
				return A(0,0,i*.34-turn*tau)*F(r,0,i*.052-.76)
			end
			local key=part('Tick',pose(0),.45,.29+r*.24,.65,i%4==1 and 'ADFFB5' or '16C96A',i%4==1)
			animate(function(t) move(key,pose(t)) end)
		end
	elseif id==18 or id==29 then -- Knot threads a trefoil; Sketch traces a star in ink.
		local ink=id==29
		local function point(a)
			if ink then
				local r=1.86+.74*cos(5*a)
				return V(r*sin(a),r*cos(a),.46*sin(5*a))
			end
			return V(.83*(sin(a)+2*sin(2*a)),.83*(cos(a)-2*cos(2*a)),.85*sin(3*a))
		end
		for j=1,42 do
			local f,len=segment(point((j-1)*tau/42),point(j*tau/42))
			local w=ink and .32 or .55
			local line=part('Thread',f,w,w,len+.09,ink and '0CFFE8' or '44E944',j%3==0)
			animate(function(t)
				if ink then
					line.Transparency=.88*((t-j/42)%1)^3
				else
					move(line,A(.36*cos(t*tau),.6*sin(t*tau),t*tau)*f)
				end
			end)
		end
		if ink then
			local pen=shard('Nib',F(point(0))*A(0,0,-.7),1.42,.65,'135289','93FFF6')
			animate(function(t) pen(F(point(t*tau))*A(0,0,-.7)) end)
		end
	elseif id==20 then -- Pixel: a four-colour mosaic flips along a diagonal.
		for i=0,3 do for j=0,3 do
			local f=F((i-1.5)*1.13,(j-1.5)*1.13,0)
			local tile=part('PixelTile',f,1.04,1.04,.68,({'FE44C5','8C319F','FF91D8','FF305E'})[1+(i+2*j)%4])
			animate(function(t)
				local q=unit(((t-(i+j)*.09)%1)*3)
				move(tile,f*F(0,0,.96*sin(pi*q))*A(0,pi*q,0))
			end)
		end end
	elseif id==26 then -- Azimuth: a two-tone compass needle in a tilted orbit.
		local tilt=A(.47,0,0)
		for j=1,16 do
			local north=j%4==0
			part('Bearing',tilt*A(0,0,j*pi/8)*F(0,2.45,0),.53,north and .95 or .39,.47,north and 'BBFFFF' or '1873CB',north)
		end
		for _,s in {-1,1} do
			local function pose(t) return tilt*A(0,0,pi*s/2+tau*t+.44*sin(2*tau*t)) end
			local needle=shard('Needle',pose(0),2.26,1.36,s==1 and '174BBD' or '14C7FF','A4FFFF')
			animate(function(t) needle(pose(t)) end)
		end
	elseif id==34 then -- Pulsar: two jets pierce a rippling violet disc.
		local tilt=A(.31,0,-.46)
		part('Star',tilt,1.59,1.59,1.59,'F4D6FF',true).Shape=Enum.PartType.Ball
		for _,s in {-1,1} do
			local axis=tilt*A(0,0,s==1 and 0 or pi)
			local jet=shard('Jet',axis,2.64,.86,'8651ED','E2BDFF')
			animate(function(t) jet(axis*F(0,.61*crest(2*t),0)) end)
		end
		for i=1,20 do
			local function pose(t)
				local a=tau*(t+i/20)
				return tilt*A(0,a,0)*F(2.07+.45*crest(2*t),.31*sin(3*a),0)
			end
			local node=part('Disc',pose(0),.88,.41,.69,i%2==1 and 'B174FF' or '6126C4',i%2==1)
			animate(function(t) move(node,pose(t)) end)
		end
	elseif id==44 then -- Lumis: an eclipse inside a revolving crown of green glass.
		local axis=A(0,pi/2,0)
		part('Sun',axis,.62,3.98,3.98,'DCFF6A',true).Shape=Enum.PartType.Cylinder
		local shadow=part('Moon',F(.35,.29,.45)*axis,.48,3.58,3.58,'183740')
		shadow.Shape=Enum.PartType.Cylinder shadow.TopSurface=Enum.SurfaceType.Smooth
		animate(function(t) move(shadow,F(.6*cos(t*tau),.33*sin(t*tau),.45)*axis) end)
		for j=1,12 do
			local function pose(t)
				return A(0,0,j*pi/6+t*tau)*F(0,2.06+.23*sin(2*tau*t+j*pi/2),0)
			end
			local ray=shard('Corona',pose(0),j%2==1 and 1.16 or .63,.79,'68C619','C4FF5C')
			animate(function(t) ray(pose(t)) end)
		end
	elseif id==45 then -- Fractal: a tri-fold pyramid of recursive shards spirals around its core.
		local outer={}
		for j=1,3 do
			local a=pi/2+(j-1)*tau/3
			local home=V(2.18*cos(a),2.18*sin(a),0)
			local set=shard('Macro',F(home.x,home.y-.85,0),1.72,1.5,'167A68','9BFFE2')
			outer[#outer+1]={set,home,j}
		end
		local inner={}
		for j=1,3 do
			local a=pi/2+pi/3+(j-1)*tau/3
			local home=V(1.02*cos(a),1.02*sin(a),.4)
			for k=1,3 do
				local b=(k-1)*tau/3+j*.4
				local set=shard('Tiny',F(home.x,home.y,home.z)*A(0,0,b)*F(.36,0,0),.82,.68,k%2==0 and '25A88F' or '43D8B5','D8FFF4')
				inner[#inner+1]={set,home,b,j,k}
			end
		end
		part('Core',F(0,0,0)*A(0,0,pi/4),.9,.9,.9,'F1FFE9',true)
		local links={}
		for j=1,3 do
			local a=pi/2+(j-1)*tau/3
			links[j]={part('Link',A(0,0,a)*F(0,1.25,-.3),.12,2.5,.14,'B8FFE7',true),j,a}
		end
		local spores={}
		for j=1,9 do
			spores[j]={part('Spore',F(),.28,.28,.28,j%3==0 and 'FFE278' or (j%3==1 and '7FFFF0' or 'C8A8FF'),j%2==0),j}
		end
		animate(function(t)
			local spin=t*tau*.06
			for _,o in outer do
				local set,home,j=o[1],o[2],o[3]
				local pulse=.12*crest(t-j*.14)
				local pos=A(0,0,spin)*home
				set(F(pos.x,pos.y-.85+.22*pulse,0)*A(0,0,spin+.18*sin(tau*t+j)))
			end
			for _,o in inner do
				local set,home,b,j,k=o[1],o[2],o[3],o[4],o[5]
				local pos=A(0,0,-spin*1.8+.22*sin(tau*t))*home
				local pop=.24*crest(t-(j-1)*.4-(k-1)*.12)
				set(F(pos.x,pos.y,pos.z)*A(0,0,b+.36*sin(tau*t+j+k*.7))*F(.36+.16*pop,0,0))
			end
			local core=m:FindFirstChild('Core')
			if core then move(core,F(0,0,0)*A(0,0,pi/4+t*tau*.4)) end
			for _,l in links do
				local p,j,a=l[1],l[2],l[3]
				move(p,A(0,0,a+spin)*F(0,1.25,-.3))
				p.Transparency=.25+.5*(1-crest(t-j*.18))
			end
			for _,d in spores do
				local p,j=d[1],d[2]
				local a=j*2.39996+t*tau*(.33+j*.02)
				local r=3.05+.45*sin(tau*t+j*.3)
				local y=.75*sin(tau*t*1.2+j*.55)
				local size=.2+.08*math.abs(sin(tau*t+j))
				move(p,A(0,0,a)*F(0,r,y)*A(0,0,pi/4+t*tau*.25))
				p.Size=V(size,size,size)*scale
			end
		end)
	elseif id==38 then -- Cyclone: a funnel of bright shards spirals around a calm eye.
		local debris={}
		for i=1,30 do
			local q=(i-1)/29
			local p=part('Swirl',F(),.36+.4*q,.34+.34*q,.3+.36*q,i%3==0 and 'B9FBFF' or (i%3==1 and '1B9BD8' or '0B5A9E'),i%5==0)
			debris[i]={p,i,q}
		end
		local eye=part('Eye',F(),1.3,1.3,1.3,'E8FFFF',true)
		eye.Shape=Enum.PartType.Ball
		part('Rim',F(0,-1.85,0),3.7,.2,3.7,'0E5C8A')
		local ringGlow=part('RimGlow',F(0,-1.68,0),3.2,.12,3.2,'5CE4FF',true)
		local dust={}
		for j=1,3 do dust[j]={part('Dust',F(),.28,.28,.28,'FFFFFF',true),j} end
		animate(function(t)
			for _,o in debris do
				local p,i,q=o[1],o[2],o[3]
				local turn=t*tau*(.55+.45*q)
				local a=i*2.39996+turn
				local r=.55+2.45*q+.12*sin(tau*t+i*.4)
				local y=1.95-3.9*q+.16*sin(tau*t*1.3+i)
				move(p,F(r*cos(a),y,r*sin(a))*A(.5*t,0,i*.7+turn)*A(.4*q,0,.3))
				p.Size=V(.36+.4*q,.34+.34*q,.3+.36*q)*scale
			end
			local beat=1+.26*sin(tau*t*1.5)
			move(eye,F(0,.12*sin(tau*t),0))
			eye.Size=V(1.15*beat,1.15*beat,1.15*beat)*scale
			ringGlow.Transparency=.25+.35*(1-crest(t))
			for _,d in dust do
				local j=d[2]
				local a=-j*tau/3+t*tau*1.5
				move(d[1],F(2.9*cos(a),.45*sin(tau*t+j),2.9*sin(a)))
			end
		end)
	elseif id==37 then -- Cursor: a stepped pink pyramid aims and clicks at a spinning reticle.
		local tiers={}
		for i=1,4 do
			local w=3.5-i*.82
			local y=-1.15+.69*(i-1)
			local body=part('Step',F(0,y,0)*A(0,pi/4,0),w,.68,w,i%2==0 and 'B3196A' or 'D53488')
			local edge=part('Edge',F(0,y,0)*A(0,pi/4,0)*F(0,.38,0),w*.86,.12,w*.86,'FF8BD0',true)
			tiers[i]={body,edge,i,y}
		end
		local stem=part('Stem',F(0,-2.1,0)*A(0,pi/4,0),1,1.45,1,'6D1352')
		local gem=part('Aim',F(0,1.65,0)*A(0,pi/4,pi/4),.62,.62,.62,'FFE5FA',true)
		local reticle={}
		for j=1,4 do reticle[j]={part('Reticle',F(0,1.65,0)*A(0,0,j*pi/2)*F(0,1.05,0),.5,.13,.16,'FFB0E8',true),j} end
		animate(function(t)
			local aim=.36*sin(tau*t)
			for _,o in tiers do
				local body,edge,i,y=o[1],o[2],o[3],o[4]
				local phase=crest(t-i*.1)
				local dx=aim*(.45+.15*i)+.1*phase
				local dy=.06*sin(tau*t+i)*phase
				move(body,F(dx,y+dy,0)*A(0,pi/4,0))
				move(edge,F(dx,y+dy,0)*A(0,pi/4,0)*F(0,.38,0))
				edge.Transparency=.15+.6*(1-phase)
			end
			move(stem,F(aim*.45,-2.1,0)*A(0,pi/4,0))
			local pulse=.5+.5*sin(tau*t*2)
			move(gem,F(aim*.7,1.65+.08*sin(tau*t),0)*A(0,pi/4,pi/4))
			gem.Size=V(.62+.16*pulse,.62+.16*pulse,.62+.16*pulse)*scale
			for _,o in reticle do
				local p,j=o[1],o[2]
				local ang=j*pi/2+t*tau*1.2
				local rad=.85+.28*sin(tau*t*2+j)
				move(p,F(aim*.7,1.65,0)*A(0,0,ang)*F(0,rad,0))
				p.Transparency=.15+.45*(1-pulse)
			end
		end)
	elseif id==36 then -- Crystal: a faceted bloom of magenta shards opens around a bright core.
		local outer={}
		for i=1,6 do
			local a=(i-1)*tau/6
			outer[i]={shard('Petal',F(0,-.55,0)*A(0,0,a)*F(1.85,0,0),2.25,1.05,i%2==0 and 'B51C8F' or 'D63BA8','FFD3F4'),i,a}
		end
		local inner={}
		for i=1,5 do
			local a=(i-1)*tau/5+.3
			inner[i]={shard('Facet',F(0,-.25,0)*A(0,0,a)*F(1.05,0,0),1.72,.8,'8B1BB8','FFD8FF'),i,a}
		end
		local core=shard('Heart',F(0,-1.95,0),4.05,1.45,'A21399','FFE6FB')
		local sparks={}
		for j=1,5 do sparks[j]={part('Sparkle',A(0,0,j*tau/5)*F(0,3.1,0)*A(0,0,pi/4),.36,.36,.36,'FFFFFF',true),j} end
		animate(function(t)
			local rot=t*tau*.09
			for _,o in outer do
				local set,i,a=o[1],o[2],o[3]
				local open=.28*sin(tau*t+i*.8)
				set(F(0,-.55+.08*sin(tau*t+i),0)*A(0,0,a+rot)*F(1.85,0,0)*A(0,0,-1.05+open))
			end
			for _,o in inner do
				local set,i,a=o[1],o[2],o[3]
				set(F(0,-.25,0)*A(0,0,a-rot*1.5)*F(1.05,0,0)*A(0,0,-1.22+.34*crest(t-i*.1)))
			end
			core(F(0,-1.95+.13*crest(t),0))
			for _,d in sparks do
				local j=d[2]
				local a=j*tau/5-t*tau*.5
				local r=3.1+.24*sin(tau*t+j)
				move(d[1],A(0,0,a)*F(r,0,0)*A(0,0,pi/4+tau*t*.2))
			end
		end)
	elseif id==35 then -- Diffrax: violet filaments fan through a central diffraction grating.
		part('Grate',F(0,0,.15),1.25,1.25,.4,'1B0B35')
		local core=part('Prism',F(0,0,.55)*A(0,0,pi/4),.86,.86,.46,'E6B8FF',true)
		local wave=part('Wave',F(0,0,.72)*A(0,0,.4),.3,3.4,.28,'6D2BD9',true)
		local rays,beads={},{}
		for i=1,12 do
			local a=(i-1)*tau/12+.13
			rays[i]={part('Thread',A(0,0,a)*F(0,2.15,0),.14,3.5,.17,i%3==0 and 'E0B6FF' or (i%3==1 and 'A95CFF' or 'FF8DEB'),i%4==0),i,a}
			beads[i]={part('Node',F(0,0,.3),.34,.34,.34,'FFFFFF',true),i,a}
		end
		animate(function(t)
			local turn=t*tau*.14
			for _,o in rays do
				local p,i,a=o[1],o[2],o[3]
				local bend=.62*sin(tau*(t*1.15+i/12))
				move(p,A(0,0,a+bend)*F(0,2.15,0)*A(0,0,.18*sin(tau*t+i)))
				p.Transparency=.05+.28*(1-crest(t-i/12))
			end
			for _,o in beads do
				local p,i,a=o[1],o[2],o[3]
				local q=(t*(.75+.25*(i%3))+i/12)%1
				move(p,A(0,0,a+.4*sin(tau*t+i))*F(0,.45+3.25*q,.45))
				p.Size=V(.26+.16*sin(q*pi),.26+.16*sin(q*pi),.26+.16*sin(q*pi))*scale
				p.Transparency=1-crest(q)
			end
			move(core,F(0,0,.55)*A(.3*sin(tau*t),.4*sin(tau*t),pi/4+.6*sin(tau*t)))
			move(wave,A(0,0,-turn)*F(0,0,.72))
			wave.Transparency=.35+.35*(1-crest(t*2))
		end)
	elseif id==19 then -- Rhythm: nine violet meters bounce in a travelling beat.
		part('Stage',F(0,-1.9,0),4.8,.42,1.9,'26133F')
		local bars={}
		for i=1,9 do
			local x=(i-5)*.52
			bars[i]={part('Bar',F(x,-1.2,0),.43,1.9,1.15,i%3==0 and 'FF57D8' or (i%3==1 and '8F3BFF' or '5B1FBC')),part('Beat',F(x,.35,0),.49,.24,1.22,'FFD0FF',true),part('Foot',F(x,-1.66,.59),.5,.22,.14,'FF8CEB',true),x,i}
		end
		animate(function(t)
			for _,o in bars do
				local body,cap,foot,x,i=o[1],o[2],o[3],o[4],o[5]
				local wave=.5+.5*sin(tau*(t*2)+(i-5)*.62)
				local h=.85+2.25*wave
				move(body,F(x,-1.68+h/2,0))
				body.Size=V(.43,h,1.15)*scale
				move(cap,F(x,-1.68+h+.17,0))
				cap.Transparency=.05+.35*(1-crest(t*2-i/12))
				move(foot,F(x,-1.66,.59)*A(0,0,.5*sin(tau*t+i)))
			end
		end)
	elseif id==10 then -- Current: a teal rift opens between charged slabs.
		local slabs={}
		for _,s in {-1,1} do
			for i=-1,1 do
				local f=F(s*(1.02+.08*math.abs(i)),i*1.35,0)*A(0,0,s*.1*i)
				local stone=part('Slab',f,1.35,1.16,1.36,i==0 and '0B4C5C' or (i<0 and '117C8E' or '0E6072'))
				local edge=part('Edge',f*F(s*.72,0,.45),.16,1,.34,'6BF2FF',true)
				slabs[#slabs+1]={stone,edge,f,s,i}
			end
		end
		part('Core',F(0,0,0),.46,4.18,.5,'C9FFFF',true)
		local arcs={}
		for j=-1,1 do arcs[j+1]={part('Arc',F(0,j*1.08,.72),1.5,.18,.3,'7DF6FF',true),j} end
		local spark=part('Spark',F(0,2.4,0)*A(0,0,pi/4),.5,.5,.5,'FFFFFF',true)
		animate(function(t)
			for _,o in slabs do
				local stone,edge,f,s,i=o[1],o[2],o[3],o[4],o[5]
				local kick=.48*crest(t-(i+1)*.11)
				local dx=s*(.12+.4*kick)
				local dy=.11*sin(tau*t+i+s*.4)
				move(stone,F(dx,dy,0)*f)
				move(edge,F(dx,dy,0)*f*F(s*.72,0,.45))
				edge.Transparency=.12+.5*(1-kick)
			end
			for _,o in arcs do
				local p,j=o[1],o[2]
				local grow=crest(tau*t+j*.8)
				move(p,F(0,j*1.08+.09*sin(tau*t*2+j),.72)*A(0,0,.22*sin(tau*t+j)))
				p.Size=V(1.2+2.1*grow,.18,.3)*scale
				p.Transparency=.08+.55*(1-grow)
			end
			move(spark,F(.42*sin(tau*t),2.38+.28*cos(tau*t*2),.92)*A(0,0,pi/4+tau*t*.5))
		end)
	elseif id==9 then -- Glint: a stepped glass pyramid catches a travelling glint.
		local plates,rims={},{}
		for i=0,3 do
			local w=4.15-.8*i
			local y=-1.82+i*.68
			plates[i+1]={part('Tier',F(0,y,0),w,.66,w,i%2==0 and '168FA6' or '35D6E0'),y}
			rims[i+1]={part('Edge',F(0,y,w*.5+.03),w+.08,.16,.14,'B9FBFF',true),y}
		end
		part('Apex',F(0,1.48,0)*A(.5,0,pi/4),.95,.95,.95,'E9FFFF',true)
		local glint=part('Flare',F(),.52,.52,.52,'FFFFFF',true)
		glint.Shape=Enum.PartType.Ball
		animate(function(t)
			for i,o in plates do
				local lift=.09*crest(t-i*.13)
				move(o[1],F(0,o[2]+lift,0))
				local r=rims[i]
				move(r[1],F(0,r[2]+.06*sin(t*tau*2+r[2]),0))
				r[1].Transparency=.3+.4*crest(t*2-i*.18)
			end
			local q=(t*.82+.18)%1
			local ang=q*tau*1.25
			local rad=2.72*(1-.52*q)
			move(glint,A(0,0,ang)*F(rad,-1.1+3.05*q,.75+.4*sin(ang)))
		end)
	else
		part('Core',A(.45,.32,.54),3,3,3)
	end
	-- The outline of each particle survives still mode and small viewport previews.
	for i=1,id==47 and 11 or 6 do
		local function path(q)
			if id==47 then return V(1.38+1.48*q+.42*sin(i),1.85+1.56*sin(q*pi)-4.21*q*q,.83*cos(i)) end
			local a=i*2.4+q*tau
			return V(2.68*cos(a),2.47*sin(a),.91*sin(i*2.7))
		end
		local function pose(q)
			local f=F(path(q))
			if skin==2 then return f*A(0,q*tau,pi/2) end
			if skin==3 then return f*A(0,.38*sin(tau*q),pi/4) end
			if skin==4 then return f*A(0,0,.44) end
			return f*A(.43,.6,i+tau*q)
		end
		local size=({.21,.38,.35,.19,.28})[skin]
		local p=part(motes[skin],pose(i*.618%1),skin==2 and .095 or size,skin==4 and .96 or size,size,'A1FFFF',skin~=2)
		if skin==2 then p.Shape=Enum.PartType.Cylinder p.Material=Enum.Material.Metal end
		animate(function(t)
			local q=(i*.618+t)%1
			move(p,pose(q))
			if id==47 then p.Transparency=1-unit(math.min(q,1-q)*9) end
		end)
	end
	if row.giant then m:ScaleTo(1.43) end
	return m,function(seconds)
		origin=m:GetPivot() scale=m:GetScale()
		local t=seconds/2.6%1
		for _,fn in steps do fn(t) end
		for _,s in spectrum do s[1].Color=rainbow(s[2]-t,s[3]) end
	end
end
