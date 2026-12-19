-- A distinct 3D construction for each drop. Geometry is shared between the lawn and the reveal.
local V,F,A,C=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromHex
local sin,cos,tau=math.sin,math.cos,2*math.pi
return function(row,cf)
	local m=Instance.new("Model") m.Name="Core" m.WorldPivot=cf
	local id=row.id
	local hue=row.hue/360
	local index=0
	local function p(pose,x,y,z,color,glow,wedge)
		index+=1
		local part=Instance.new(wedge and "WedgePart" or "Part")
		part.Size=V(x,y,z) part.CFrame=cf*pose
		part.Anchored=true part.CanCollide=false part.CanTouch=false part.CanQuery=false part.CastShadow=not glow
		local c=color and C(color) or Color3.fromHSV(hue,.83,1)
		if row.skin>1 then
			local k=({0,.118,.524,.416,(index*.035)%1})[row.skin]
			local _,_,b=c:ToHSV()
			c=Color3.fromHSV(k,glow and .43 or .9,.55+.45*b)
		end
		part.Color=c
		part.Material=glow and Enum.Material.Neon or Enum.Material.Plastic
		if not glow and not wedge then part.TopSurface=Enum.SurfaceType.Studs part.BackSurface=Enum.SurfaceType.Studs end
		part.Parent=m return part
	end
	local function line(a,b,w,d,c,l)
		return p(CFrame.lookAt(a:Lerp(b,.5),b),w,d,(a-b).Magnitude+.049,c,l)
	end
	local function shard(pose,len,width,c,hot)
		for _,s in {-1,1} do
			p(pose*A(0,s*math.pi/2,0)*F(0,len*.5,-width/4),.44,len,width/2,s==1 and c or hot,false,true)
		end
		p(pose*F(0,len*.41,.24),.062,len*.79,.07,hot,true)
	end
	local function ring(pose,r,n,c)
		for i=1,n do p(pose*A(0,0,tau*i/n)*F(r,0,0),.19,2*r*math.tan(math.pi/n)+.035,.21,c,i%4==0) end
	end
	local function spark(pose,c)
		p(pose,.14,.88,.14,c,true)
		p(pose,.75,.14,.14,c,true)
		p(pose*A(0,0,.785),.35,.35,.35,"FFFFEC",true)
	end
	if id==39 then
		-- Closed trefoil with a luminous seam following the inside edge.
		local function knot(t)
			return V((sin(t)+2*sin(2*t))*.92,-(cos(t)-2*cos(2*t))*.92-.32,-sin(3*t)*.94)
		end
		for i=1,54 do
			local a,b=knot((i-1)*tau/54),knot(i*tau/54)
			local mid=a:Lerp(b,.5)
			local f=CFrame.lookAt(mid,b,mid.Unit)
			p(f,.93,.81,(b-a).Magnitude+.17,i%3==0 and "11DA89" or "09B781")
			p(f*F(0,-.392,0),1.0,.07,(b-a).Magnitude+.11,"B4FF23",true)
		end
	elseif id==30 or id==31 then
		for i=1,12 do
			local t=id==30 and i*tau/12 or (i-6.5)*.245
			local len=i%2==0 and 2.71 or 1.88
			local c=if id==31 then ({"953FFF","FF69AA","37C4FF","FFB914"})[i%4+1] else i%3==0 and "FF3688" or "FF7B09"
			shard(F(0,id==31 and -1.52 or 0,0)*A(.18*sin(i),0,t)*F(0,.53,0),len,.82,c,i%3==0 and "FF9270" or "FFD724")
		end
		spark(F(0,id==31 and -1.5 or 0,.41),"FFF381")
	elseif id==47 then
		for j=0,4 do
			local r=1.16+.368*j
			local function wave(t)
				local a=-2.26+t*(4.48-.092*j)
				return V(-.12-r*cos(a)+.72*t+.69*(1-t)^7,r*sin(a),.24*sin(t*4)-j*.106)
			end
			for i=1,14 do
				local a,b=wave((i-1)/14),wave(i/14)
				line(a,b,.409,.432,({"2756FF","3234BE","6E45FF","0B85FF","14D7FC"})[j+1],false)
				if i==14 then p(F(b),.43,.4,.44,"8CFFFF",true) end
			end
			for i=1,3 do
				p(F(1.4+1.74*sin(i+j*9),1.52+.26*j+.4*cos(i),.74*cos(i*j))*A(i,j,.36),.21,.21,.21,"64F6FF",true)
			end
		end
	elseif id==1 then
		for _,s in {-1,1} do
			for i=0,15 do
				local t=(i-7.5)*.177
				local f=A(0,s*.39,s*t)*F(s*1.93,0,0)
				p(f,.68,.405,.88,i<6 and "3852ED" or i<12 and "039FF7" or "32F8FF")
				p(f*F(-s*.27,0,.449),.09,.391,.05,"70F8FF",true)
			end
		end
		for i=1,2 do shard(A(0,0,.54+i*math.pi),1.4,.92,"0AAFFF","59FBFF") end
		spark(F(0,0,.32),"FFFFFF")
	elseif id==2 then
		for i=1,3 do ring(F(0,(i-2)*.86,0)*A(1.2,.15*i,.34),i*.63+.55,20,i==2 and "29DFFF" or "1EB5EA") end
		shard(F(0,-.6,0),3,1.1,"057FC8","59FFFF")
	elseif id==11 or id==13 then
		for i=-2,2 do
			local f=F(id==13 and math.sin(i*2)*.66 or 0,i*.84,0)*A(-.15,i*(id==11 and .46 or .06),0)
			p(f,3.09,.54,3.09,id==11 and "10BC8D" or "DE218A")
			p(f*F(0,.29,0),3.12,.08,3.12,id==11 and "96FF99" or "FF76BA",true)
		end
	elseif id==21 or id==40 then
		local count=id==21 and 3 or 4
		for j=1,4 do
			local r=2.05-.32*j
			for i=1,count do
				local pose=F(0,0,.68*j-1.6)*A(0,0,i*tau/count+j*.31)*F(r,0,0)
				p(pose,.28,2*r*math.tan(math.pi/count)+.16,.41,id==21 and "9F4BF9" or "287DFF",j==3)
			end
		end
	elseif id==22 or id==23 then
		for i=1,32 do
			local t=i*tau/16
			local f=A(0,t,0)*F(id==22 and i*.056+.65 or i<=16 and 1.21 or 2.2,id==22 and i*.13-2 or 0,0)
			local h=id==22 and .54 or 2+1.17*sin(t*3)+.54*cos(t*2)
			p(f,.35,h,id==22 and 1 or .37,nil)
			p(f*F(0,h/2,0),.37,.13,.39,"FFFF9B",true)
		end
	elseif id==100 then
		for i=1,2 do shard(A(0,0,i*math.pi+.34)*F(.91,-2,0),5.3,1.34,"0F0B27","421269") end
		for i=1,7 do line(V(.26*(-1)^i,i*.73-3,0),V(-.26*(-1)^i,(i+1)*.73-3,0),.14,.17,"EEF4FF",true) end
	else
		for _,s in {-1,1} do
			for j=1,id==41 and 4 or 3 do
				shard(F(s*1.18,s*.54,0)*A(0,.42*s,j*tau/(id==41 and 4 or 3)+s*.31),1.75,.71,id==41 and "6453FF" or "0ABDE9","F2BAFF")
			end
		end
	end
	for i=1,6 do
		local pose=F(2.71*sin(i*7.13),2.57*cos(i*5.1),.91*sin(i*2.7))*A(.43,.6,i)
		p(pose,.18,.18,.18,"E1FFFF",true)
	end
	if row.giant then m:ScaleTo(1.43) end
	return m
end
