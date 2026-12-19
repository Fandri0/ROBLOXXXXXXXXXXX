local display=require(script.Parent.DisplayNames)
local Run=game:GetService("RunService")
local art=require(script.Parent.Sculpture)
local compact=require(script.Parent.Protocol).compact
local V,F,A,C=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromHex
local sin,cos,pi=math.sin,math.cos,math.pi
local function unit(x) return math.clamp(x,0,1) end
local function ease(x) return 1-(1-unit(x))^3 end
return function(data,folder,target,scale,fresh,active,hud)
	local row=data.row
	local cam=workspace.CurrentCamera
	local initial=cam.CFrame
	local hue=Color3.fromHSV(row.hue/360,.76,1)
	local ice=hue:Lerp(C("FFFFFF"),.56)
	local odds=data.first and 1 or 1/math.max(1e-12,row.pExact)
	local level=odds>1000 and 3 or odds>=15 and 2 or 1
	local function chance(q)
		if data.first then return "FIRST THROW" end
		if odds<10 then return string.format("%.1f%%",100*row.pExact*q) end
		return "1 IN "..compact(math.floor(odds^q+.5))
	end
	local function glow(size,c)
		local p=Instance.new("Part")
		p.Anchored=true p.CanCollide=false p.CanQuery=false p.CanTouch=false p.CastShadow=false
		p.Size=size p.Material=Enum.Material.Neon p.Color=c p.CFrame=F(target)
		p.Parent=folder return p
	end
	local ground=target-V(0,1.27,0)
	local height=row.giant and 4.7 or 3.65
	local pivot=ground+V(0,height,0)
	local ring,stars={},{}
	for i=1,40 do ring[i]=glow(V(1,.09,.12),ice) end
	for i=1,28+level*4 do
		local tint=i%3==0 and hue or i%3==1 and C("FFF9B3") or ice
		stars[i]={glow(V(.1,.1,.1),tint),glow(V(.1,.1,.1),tint)}
	end
	local orb=glow(V(1,1,1),ice)
	orb.Shape=Enum.PartType.Ball
	local light=Instance.new("PointLight") light.Color=hue light.Range=19 light.Parent=orb
	local core,mask,previous,base
	local function switch(index,final)
		if index==previous then return end
		if core then core:Destroy() end
		previous=index
		local id=({1,11,21,30,39})[(index-1)%5+1]
		core=art(final and row or {id=id,skin=1,hue=row.hue,giant=false},F(pivot))
		core.Parent=folder base=core:GetScale()
		mask=Instance.new("Highlight")
		mask.FillColor=C("030510") mask.OutlineColor=C("060611")
		mask.FillTransparency=0 mask.OutlineTransparency=0 mask.Adornee=core mask.Parent=core
	end
	local length=(row.giant and 15.5 or 11.55)*math.max(1,.9/cam.ViewportSize.X*cam.ViewportSize.Y)
	local start=time()
	local colors={C("72F486"),C("4DD6FF"),C("FEA444"),C("FB6285"),C("AC66F9")}
	local shown,ready=false,false
	local charge=1.15
	local cycles=level==1 and 3 or level==2 and 4 or 5
	local roll=level==1 and 1.64 or level==2 and 2.65 or 3.4
	local dark=level==3 and 1.2 or .19
	local release=charge+roll+dark
	local exit,startExit
	while active() do
		local t=time()-start
		local elapsed=math.max(0,t-release)
		local u=unit((t-charge)/roll)
		local phase=math.min(cycles,math.floor(u*cycles)+1)
		local step=u*cycles-(phase-1)
		local fade=unit((t-charge-roll)/dark)
		local burst=ease(elapsed/.96)
		local spin=math.sin(elapsed*1.8)
		local veil=hud.veil
		local cameraPos,look
		if t<charge then
			local p=t/charge
			local z=ease(p*1.9)
			local size=.45+1.5*z+.38*sin(p*pi*6)
			orb.Size=V(size,size,size)
			orb.CFrame=F(ground+V(0,1.4+math.abs(sin(p*6.28))*(1-p)*2,0))
			light.Brightness=4+2*sin(t*11)
			veil.BackgroundColor3=ice veil.BackgroundTransparency=1-.52*(1-unit(p*3))
			hud.luck.Text=string.format("×%.2f",data.luck)
			hud.luck.TextColor3=ice
			hud.luck.Position=UDim2.new(.5,0,.36-.08*p,0)
			hud.ls.Scale=scale*(1+.29*math.abs(sin(3*pi*p)))
			cameraPos=ground+V(1.25*(1-z),4+1.5*p,8+7*p)
			look=ground+V(0,2.6,0)
			cam.CFrame=initial:Lerp(CFrame.lookAt(cameraPos,look),ease(t/.46))
		else
			orb.Transparency=1
			orb.CFrame=F(pivot)
			switch(phase,phase==cycles)
			local bounce=sin(unit(elapsed/.53)*pi)
			local pop=math.max(.02,ease(step*3.2))
			if phase<cycles then pop*=1-.94*unit((step-.68)/.32)^2 end
			local s=pop*(.55+.45*u)*(1-.2*fade+.2*burst+.42*bounce)
			if elapsed<.85 or t<release then core:ScaleTo(base*s) end
			local lift=math.min(1,pop)
			core:PivotTo(F(pivot+V(0,-height*(1-lift)+.12*sin(t*3),0))*A(0,.12*spin+.45*(1-burst),0))
			mask.FillTransparency=unit(elapsed/.09)
			mask.OutlineTransparency=unit(elapsed/.09)
			local sweep=1-ease((t-charge)/.56)
			cameraPos=pivot+V(.7*spin,1.32+1.4*sweep,length*(1+.31*sweep-.33*fade+.33*burst+.15*bounce))
			look=pivot+V(0,.46+1.02*burst,0)
			cam.CFrame=CFrame.lookAt(cameraPos,look)
			light.Brightness=elapsed>0 and 3.4*(1-burst) or 0
			if elapsed==0 then
				local tint=colors[phase]
				veil.BackgroundColor3=fade>0 and C("030414") or tint
				veil.BackgroundTransparency=1-(fade>0 and fade*(level==3 and 1 or .46) or .39*(1-unit(step*2.3)))
				hud.luck.Position=UDim2.new(.5,0,.4,0)
				hud.luck.Text=chance(u)
				hud.luck.TextColor3=tint:Lerp(C("FFFFFF"),.23)
				hud.ls.Scale=scale*(1+.19*(1-unit(step*3)))
				if level==3 and fade>.55 then hud.luck.Text="" end
			else
				if not shown then shown=true hud.show(data,fresh,ice) end
				veil.BackgroundColor3=C("FFFFFF")
				veil.BackgroundTransparency=unit(.16+elapsed*2.2)
				hud.luck.Text=chance(1)
				hud.luck.TextColor3=ice
				hud.name.Text=(row.giant and "Giant " or "")..string.upper(display(data.title))
				hud.desc.Text="$"..compact(row.rate10/10).."/s"
				hud.name.TextColor3=C("FFFFFF")
				hud.ns.Scale=scale*(.74+.26*burst+.28*bounce)
				hud.ls.Scale=scale*(1+.15*bounce)
				hud.skip.Visible=false
				if not ready and elapsed>.84 then ready=true hud.ready() end
				if hud.choice() and not exit then exit=hud.choice() startExit=t end
				if exit then
					veil.BackgroundTransparency=1-unit((t-startExit)/.2)
					if t-startExit>.21 then return exit end
				end
			end
		end
		if elapsed<1.1 then
			local q=t<charge and (t*2.5)%1 or elapsed>0 and unit(elapsed*1.36) or 1
			local radius=.45+ease(q)*(elapsed>0 and 9 or 5)
			for i,p in ring do
				p.Size=V(.16*radius,.085,.29*(1-q)+.02)
				p.CFrame=F(ground)*A(0,pi*i/20,0)*F(0,0,radius)
				p.Transparency=q
			end
		end
		for i,star in stars do
			local a=i*2.4+t*.31
			local q=(i*.41+elapsed*.37)%1
			local r,h,size
			if elapsed==0 then
				r=1+math.abs(sin(i*6.9+t*2))*4
				h=(i*.88+t*3)%6
				size=.20*(1-fade)*math.abs(sin(t*4+i))
			elseif elapsed<1.25 then
				r=burst*(3+(i%8)*.91)
				h=height+sin(i*11)*r+burst*2-5*elapsed*elapsed
				size=(.22+(.12*(i%4)))*(1-unit(elapsed/1.25))
			else
				r=3.6+(i%5)*.95
				h=height+10*q-5
				size=(.17+(i%4)*.10)*sin(q*pi)*unit(elapsed-1.25)
			end
			local cf=F(ground+V(cos(a)*r,h,sin(a)*r*.56))*A(0,0,i+.4*t)
			for j,p in star do
				p.Size=V(math.max(.016,size*.24),math.max(.018,size),.04)
				p.CFrame=cf*A(0,0,j*pi*.5)
				p.Transparency=size<.08 and 1 or 0
			end
		end
		Run.RenderStepped:Wait()
	end
end
