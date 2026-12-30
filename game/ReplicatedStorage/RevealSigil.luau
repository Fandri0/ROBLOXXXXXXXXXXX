-- One kinetic emblem for each family. Local coordinates are relative to the
-- product, never to the terrain. No waits, connections or detached objects.
local V,F,A,C=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromHex
local pi,sin,cos=math.pi,math.sin,math.cos
local white=C("FFFFFF")
local function sat(q) return math.clamp(q,0,1) end
local function ease(x) return 1-(1-sat(x))^3 end
local function point(a,r) return V(cos(a)*r,sin(a)*r,0) end

return function(root,center,p,k,compact)
	local body=Instance.new("Model")
	body.Name="Sigil" body.WorldPivot=F()
	body:SetAttribute("Design",p.form)
	local theme,first,second,ice=p.form,p.tint,p.accent,p.ice
	local moving,parts={},{}
	local function animate(action) table.insert(moving,action) end
	local function place(node,cf,size,pose)
		node.CFrame=cf*(pose+pose.Position*(size-1))
	end
	-- A group of facets moves as one piece. Capture their local poses once,
	-- before scaling the whole emblem, so the entrance is frame-rate independent.
	local function assemble(start,delay,duration,offset)
		local pieces={}
		for i=start+1,#parts do
			local node=parts[i]
			pieces[node]=node.CFrame
		end
		local resting=false
		animate(function(t,cf,size)
			if resting then return end
			local q=sat((t-delay)/duration)
			local transform=offset(q)
			for node,pose in pieces do place(node,cf,size,transform*pose) end
			resting=q==1 and t>=.8
		end)
	end
	local function add(name,cf,size,color,alpha,style)
		local node=Instance.new("Part")
		node.Name=name
		node.Anchored=true node.CastShadow=false
		node.CanCollide=false node.CanTouch=false node.CanQuery=false
		node.Material=Enum.Material.Neon node.Color=color
		node.Transparency=alpha or 0
		node.Size=size node.CFrame=cf
		if style then node.Shape=style end
		node.Parent=body
		table.insert(parts,node)
		return node
	end
	local function link(a,b,w,color,alpha)
		return add("Trace",CFrame.lookAt((a+b)*.5,b),V(w,w,(a-b).Magnitude+.016),color,alpha)
	end
	local function dot(pos,r,color,alpha)
		return add("Satellite",F(pos),V(r,r,r),color,alpha,Enum.PartType.Ball)
	end
	local function jewel(cf,d,col,style)
		local f=cf*A(0,0,pi/4)
		add("Facet",f,V(d,d,.12),col,.13)
		if style then
			add("Inset",f*F(0,0,.08),V(.63*d,.63*d,.06),p.ink,.02)
			add("Glint",f*F(0,0,.13),V(.32*d,.32*d,.07),white)
		end
	end
	local function flare(cf,d,color)
		add("Star",cf,V(.095*d,1.52*d,.08),color,.04)
		add("Star",cf,V(1.05*d,.095*d,.08),color,.08)
		jewel(cf,d*.31,white)
	end
	local function arc(radius,a,b,n,width,color,offset)
		local last=point(a,radius)+offset
		for i=1,n do
			local v=point(a+(b-a)*i/n,radius)+offset
			link(last,v,width,color,.13)
			last=v
		end
	end
	local function mote(fn,r,col)
		local m=dot(fn(0),r,col)
		animate(function(t,cf,size) m.Position=cf*(fn(t)*size) end)
	end
	local function trace(points,delay,duration,color)
		local node=dot(points[1],.3,color)
		animate(function(t,cf,size)
			local travel=math.max(0,t-delay)%(duration+1.13)
			local q=sat(travel/duration)
			local x=q*(#points-1)
			local j=math.min(math.floor(x)+1,#points-1)
			node.Position=cf*(points[j]:Lerp(points[j+1],x-j+1)*size)
			node.Transparency=1-sat(math.min(q,1-q)*7)
		end)
	end
	local function arcBolt(side,n,level,col)
		local last=V(2.48*side,level*.44,.2)
		local path={last}
		for j=1,n do
			local q=j/n
			local v=V(side*(2.5+q*5.45),level*(.37+1.35*q)+(-1)^j*(.15+.23*sin(j*4.8+side)),.39*cos(q*7))
			table.insert(path,v)
			link(last,v,.141-.091*q,col,.035+.22*q)
			if j==4 or j==6 then
				local other=v+V(.34*side,level*.64,-.03)
				link(v,other,.066,ice,.13)
				link(other,other+V(.92*side,.22*level,.1),.036,col,.2)
			end
			last=v
		end
		trace(path,level>0 and .17 or .32,.43,white)
	end
	if theme=="Pulse" then
		for _,s in {-1,1} do
			for i=1,7 do
				local h=({.49,1.44,.78,2.52,1.16,.47,.23})[i]
				local bar=add("Band",F(s*(3.52+i*.425),.12,-.15*i),V(.173,h,.14),i==4 and ice or first,.23)
				animate(function(t,_,size)
					local wave=math.max(0,cos(6.28*(t-.18)-i*.81))^4
					bar.Size=V(.173,.15+h*(.38+.35*wave)+wave*1.41,.14)*size
				end)
			end
			jewel(F(0,3.98*s,0),.43,ice,true)
		end
	elseif theme=="Bloom" then
		for i=0,11 do
			local a=pi*(i+.5)/6
			local at=A(0,0,a)*F(0,4.22,0)
			local leaf=add("Leaf",at,V(.48,1.19,.24),i%3==0 and second or first,.2)
			local bud=dot((at*F(0,.86,0)).Position,.13,ice)
			animate(function(t,cf,size)
				local bloom=ease((t-.155-.157*(i%2))/.45)
				local sway=sin(2.83*t+a*3)
				local pose=A(0,0,a)*F(0,2.52+1.68*bloom+.18*sway,0)
				place(leaf,cf,size,pose*A(.18,1-bloom,.47+.19*sway+(1-bloom)*1.5))
				place(bud,cf,size,pose*F(0,.84+.17*bloom,0))
			end)
		end
	elseif theme=="Storm" then
		for _,s in {-1,1} do
			arcBolt(s,8,1,second)
			arcBolt(s,7,-1,first)
			jewel(F(4.55*s,0,.36),.54,ice,true)
		end
	elseif theme=="Prism" then
		for _,s in {-1,1} do
			for i=0,4 do
				local start=#parts
				local cf=F(s*(4.03+i*.58),1.2-.41*i,-.37*i)*A(.14,-s*.18,-s*(.22+i*.104))
				local height=4.4-i*.64
				for _,side in {-1,1} do
					local start=(cf*F(0,-height*.5,0)).Position
					local mid=(cf*F(side*.45,.09,0)).Position
					local top=(cf*F(0,height*.5,0)).Position
					link(start,mid,.066,second,.22)
					link(mid,top,.079,side*s>0 and ice or first,.1)
				end
				add("Glass",cf,V(.58,height*.53,.22),i%2==0 and first or second,.61)
				assemble(start,.146+.055*i,.443,function(q)
					local lift=1-ease(q)
					return F(-s*.93*lift,-4.41*lift+.52*sin(pi*q),0)*A(0,0,-s*.36*lift)
				end)
			end
		end
	elseif theme=="Crown" then
		local start=#parts
		local last
		local vertices={V(-2.19,4.7,-.66),V(-.98,3.98,-.66),V(0,5.22,-.66),V(.98,3.98,-.66),V(2.19,4.7,-.66)}
		for j,v in vertices do
			if last then link(last,v,.14,first,.05) end
			if j%2==1 then jewel(F(v),j==3 and .59 or .32,ice,true) end
			last=v
		end
		for _,s in {-1,1} do
			link(V(2.19*s,4.7,-.66),V(1.64*s,3.58,0),.12,first)
		end
		link(V(-1.64,3.58,0),V(1.64,3.58,0),.12,second)
		assemble(start,.21,.56,function(q)
			return F(0,1.42*(1-ease(q))-.3*sin(q*pi),0)*A(0,(1-ease(q))*1.41,0)
		end)
		for _,s in {-1,1} do
			arc(4.41,if s==1 then -.55 else pi-.55,if s==1 then .56 else pi+.56,7,.13,first,V(0,0,-.7))
			for j=-2,2 do
				local f=A(0,0,(s==1 and 0 or pi)+j*.237)
				local len=(2.65-.67*math.abs(j))
				add("Lance",f*F(4.88+len/2,0,-.5),V(len,.111,.14),first,.24)
				jewel(f*F(5.18+len,0,-.5),.26,ice)
			end
		end
	elseif theme=="Phoenix" or theme=="Seraph" then
		local fire=theme=="Phoenix"
		for _,s in {-1,1} do
			for i=1,fire and 6 or 5 do
				local a=((s>0 and 0 or pi)+s*(1.09-.32*i))
				local mid=point(a,4.4)+V(0,0,-1)
				local tip=point(a+s*.37,7.53-.29*i)+V(0,.72,-.52)
				if compact then tip*=V(1.11,.745,1) end
				link(mid,tip,.097,i%2==1 and second or first,.14)
				if fire then
					local ember=add("Ember",F(tip),V(.16,.76,.14),second,.08)
					animate(function(t,cf,size)
						local q=(t*.72+i*.193)%1
						local pos=mid:Lerp(tip,ease(q))+V(.36*s*sin(pi*q),1.2*q^2,0)
						place(ember,cf,size,F(pos)*A(0,0,-s*(.22+.42*cos(pi*q))))
						ember.Transparency=1-.91*sin(pi*q)
					end)
				else flare(F(tip),.53,ice) end
			end
		end
		if fire then flare(F(0,4.24,0),1.1,second)
		else
			local start=#parts
			local last=V(3.2,4.23,0)
			for i=1,18 do
				local a=i*pi/9
				local nextPoint=V(cos(a)*3.2,4.23+sin(a)*.5,sin(a)*2)
				link(last,nextPoint,.09,first)
				last=nextPoint
			end
			flare(F(0,4.72,.1),1.2,second)
			assemble(start,.16,.51,function(q)
				local drop=1-ease(q)
				return F(0,1.44*drop,0)*A(.52*drop,0,.24*drop)
			end)
		end
	elseif theme=="Nebula" then
		for j=0,2 do
			local tilt=(.4-.41*j)
			local f=A(0,0,tilt)
			local function orbit(t)
				local u=t*.73+j*2.9
				return f*V(6.6*cos(u),1.63*sin(u),1.8*sin(u))
			end
			mote(orbit,.52-j*.11,j==1 and first or second)
			for i=0,7 do
				local v=orbit(i*pi/2.92)
				dot(v,.11+.13*(i%3==1 and 1 or 0),if i%3==0 then white else second,.27)
			end
		end
	elseif theme=="Aurora" then
		for _,s in {-1,1} do
			local last
			local path={}
			for j,v in {V(2.36,3.48,0),V(4.7,2.16,-.4),V(6.56,3.6,.6),V(7.7,.67,-.6),
				V(5.42,.09,.2),V(6.17,-2.61,-.3),V(3.1,-1.7,-.4),V(4.7,2.16,-.4)} do
				local nextPoint=V(v.X*s,v.Y,v.Z)
				table.insert(path,nextPoint)
				if last then link(last,nextPoint,.05,first,.32) end
				if j%2==1 then flare(F(nextPoint),j==3 and 1.4 or .71,white)
				else dot(nextPoint,.28,second) end
				last=nextPoint
			end
			trace(path,.18,1.22,white)
		end
	elseif theme=="Clock" then
		local n=compact and 36 or 60
		for j=1,n do
			local a=2*pi*j/n
			local large=j%(n/12)==0
			local cf=A(0,0,a)*F(0,4.25,0)
			add("Tick",cf,V(large and .18 or .076,large and .71 or .25,.1),
				large and second or first,large and .04 or .33)
			if large then jewel(cf*F(0,.66,0),.21,ice) end
		end
		for _,s in {-1,1} do flare(F(s*5.86,0,-.17),1.11,second) end
		for i=1,2 do
			local hand=add("Hand",F(),V(.09*i,2.4-.54*i,.1),i==1 and ice or second,.19)
			local pin=dot(V(0,3.7,0),.21,white)
			animate(function(t,cf,size)
				local time=t*1.6
				local tick=math.floor(time)+ease((time%1)*5)
				local spin=(1-ease(t/1.02))*pi*2
				local face=A(0,0,(spin-pi*tick/6)/(i==1 and 1 or 12)+(i==2 and 1.85 or -.83))
				place(hand,cf,size,face*F(0,3-i*.2,.2))
				place(pin,cf,size,face*F(0,4.2-i*.47,.2))
			end)
		end
	elseif theme=="Infinity" then
		local n=compact and 36 or 54
		local function loop(a)
			return V(7.26*sin(a),2.52*sin(2*a),1.54*cos(a))
		end
		for j=1,n do
			local a=2*pi*j/n
			link(loop(a-2*pi/n),loop(a),.141+.061*cos(a*2),j<=n/2 and first or second,.19)
		end
		for j=1,4 do mote(function(t) return loop(t*1.1+j*pi/2) end,.31,white) end
	else
		-- Split corona. The two halves of the eclipse have different temperatures.
		for _,s in {-1,1} do
			local start=#parts
			local col=s==1 and first or second
			local phase=s==1 and 0 or pi
			for j=-3,3 do
				local a=phase+j*.366
				arc(4.34,a-.129,a+.129,3,.16,col,V(0,0,.24))
				local ray=A(0,0,a)*F(4.86,0,.12)
				if j%2==0 then jewel(ray,.38,ice,true)
				else
					add("Spire",ray,V(.82,.113,.11),col,.12)
					dot((ray+point(a,.87)).Position,.17,white)
				end
			end
			flare(F(s*6.37,-s*1.93,-.62),.97,col)
			assemble(start,.105,.65,function(q)
				local open=1-ease(q)
				return F(s*(-2.54*open+.94*sin(pi*q)),0,0)*A(0,0,s*.97*open)
			end)
			arcBolt(s,8,s,col)
		end
		flare(F(0,4.69,.2),1.13,ice)
	end
	local at=F(center-V(0,0,3.54*k))
	local last=-1
	local spin=theme=="Clock" and .17 or theme=="Bloom" and -.29 or 0
	local function step(t)
		local intro=ease((t-.082)/.58)
		if intro<.01 then return end
		local rock=sin(pi*sat((t-.14)/.65))
		local size=k*(.24+.76*intro+.064*rock)
		if size~=last then body:ScaleTo(size) last=size end
		local turn=(1-intro)*(theme=="Clock" and -1.6 or -.23)
		local roll=spin~=0 and t*spin or .029*sin(t*.78)
		local cf=at*A(0,.083*sin(t*.66),turn+roll)
		body:PivotTo(cf)
		for _,action in moving do action(t,cf,size) end
	end
	-- Parent immediately so a skip before the first tick also releases the model.
	body:PivotTo(at)
	body:ScaleTo(k*.045)
	body.Parent=root
	return step
end
