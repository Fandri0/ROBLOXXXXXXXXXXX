-- Draw the energy travelling INTO the card before it pops. One local anchor
-- carries the whole vortex and is discarded at the change of camera.
local Palette=require(script.Parent.RevealPalette)
local V,F,A=Vector3.new,CFrame.new,CFrame.Angles
local sin,cos,pi=math.sin,math.cos,math.pi
local function unit(x) return math.clamp(x,0,1) end
local function smooth(x) x=unit(x) return x*x*(3-2*x) end
local key=NumberSequenceKeypoint.new
local tail=NumberSequence.new({key(0,1),key(.35,.76),key(.77,.15),key(1,.05)})
local voltage=NumberSequence.new(.01,.3)
local function point(root)
	local a=Instance.new("Attachment")
	a.Parent=root
	return a
end
local function ribbon(root,name,a,b,c1,c2,fade,steps)
	local line=Instance.new("Beam")
	line.Name=name
	line.Attachment0=a line.Attachment1=b
	line.LightInfluence=0 line.LightEmission=.84
	line.FaceCamera=true
	line.Color=ColorSequence.new(c1,c2)
	line.Transparency=fade line.Segments=steps
	line.Enabled=false line.Parent=root
	return line
end
return function(root,p)
	local tails,bolts={},{}
	local n=if p.tier==4 then 8 elseif p.tier==3 then 6 elseif p.tier==2 then 4 else 3
	for i=1,n do
		local edge=point(root)
		local tip=point(root)
		local tint=if p.tier==4 and p.skin~=5 then (i%2==0 and p.tint or p.accent) else Palette.spectrum(p,i,n)
		local strip=ribbon(root,"Inflow",edge,tip,tint,p.ice,tail,12)
		tails[i]={edge,tip,strip}
	end
	if p.tier>=2 then
		local count=if p.tier==2 or p.compact then 2 else 4
		for i=1,count do
			local chain={nodes={},lines={}}
			local tint=if i%2==0 then p.beam else p.accent
			for j=1,7 do
				local node=point(root)
				chain.nodes[j]=node
				if j>1 then
					chain.lines[j-1]=ribbon(root,"Arc",chain.nodes[j-1],node,p.ice,tint,voltage,1)
				end
			end
			bolts[i]=chain
		end
	end
	return function(t,u,warp,at)
		root.CFrame=F(at)
		local snap=1-smooth(warp)
		local q=smooth((u-.078)/.72)
		local spin=pi*(2*t+.55*u*u+warp*.13)
		for i,b in tails do
			local outer,inner,line=b[1],b[2],b[3]
			local life=unit((t-.05-(i%3)*.07)*3.1)*snap
			local a=spin+2*pi*i/n
			local r=(6.55+.67*sin(i+u*5)-2*q)*snap
			local bevel=.76+.13*cos(i+u*4)
			local d=(1.34+.42*sin(t*4+i))*snap
			outer.CFrame=F(r*cos(a),r*sin(a)*bevel,-1.7+.7*cos(2*a))*A(0,0,a+2.52)
			inner.CFrame=F(d*cos(a+2.19),d*sin(a+2.19)*.73,-.37+.6*sin(2*a))*A(0,0,a+4.74)
			line.Enabled=life>.008
			line.CurveSize0=r*.86 line.CurveSize1=r*.48
			line.Width0=life*.028
			line.Width1=life*(.075+.086*q+.031*(p.tier-1))
		end
		-- Two staggered arrivals, continuously deformed rather than strobing.
		for i,chain in bolts do
			local side=i%2==0 and -1 or 1
			local upper=i<=2 and 1 or -1
			local q=unit((t-.385-.14*(i>2 and 1 or 0))/.49)
			local energy=smooth(q*2.7)*snap*(.83+.17*cos(t*13+i))
			local b=upper*(.22+.58*q+.085*side)
			for j,pt in chain.nodes do
				local f=(j-1)/6
				local d=(.98+f*(2.85+1.66*q))*snap
				local crack=sin(f*pi)*.47*(sin(j*3.1+i+t*16)+.41*sin(j*4-t*11))
				pt.Position=V(side*(cos(b)*d+crack*.62),sin(b)*d+crack,-.13-.45*f)
				if j==1 then continue end
				local line=chain.lines[j-1]
				line.Enabled=energy>.01
				line.Width0=energy*(.139-f*.076)
				line.Width1=energy*(.129-f*.089)
			end
		end
	end
end
