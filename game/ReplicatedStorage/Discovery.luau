-- The only sculpture in the scene is the result already selected by the server.
-- Sample every layer from one clock so slow frames cannot delay the choices.
local Run=game:GetService("RunService")
local motion=require(script.Parent.MotionSettings)
local feedback=require(script.Parent.GardenFeedback)
local foley=require(script.Parent.GardenSFX)
local display=require(script.Parent.DisplayNames)
local art=require(script.Parent.Sculpture)
local compact=require(script.Parent.Protocol).compact
local supernova=require(script.Parent.Supernova)
local landingCue=require(script.Parent.LandingCue)
local rotor=require(script.Parent.ThrowMotion).rotor
local Palette=require(script.Parent.RevealPalette)
local stage=require(script.Parent.RevealStage)
local sigil=require(script.Parent.RevealSigil)
local V,F,A,C=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromHex
local sin,cos,pi=math.sin,math.cos,math.pi
local white=C("FFFFFF")
local function unit(x) return math.clamp(x,0,1) end
local function out(x) return 1-(1-unit(x))^3 end
local function smooth(x) x=unit(x) return x*x*(3-2*x) end

return function(data,folder,target,scale,fresh,active,hud,gpu,grade,still)
	if not active() then return end
	local p=Palette.make(data,fresh)
	local row=data.row
	local cam=workspace.CurrentCamera
	local initial=cam.CFrame
	local ground=target-V(0,1.34,0)
	local lift=ground+V(0,row.giant and 5 or 3.88,0)
	-- The path and its signs no longer shine through the middle of hollow AIs.
	local pivot=lift+V(0,512,0)
	local release=Palette.release
	local tint,ice=p.tint,p.ice
	local level=p.level
	local ready,captioned=false,false
	local show,cue,highlight,spin,space
	local gpuGone=false
	local core,animate=art(row,F(pivot))
	animate(0)
	local bounds,extent=core:GetBoundingBox()
	local halfHeight=math.max((core:GetAttribute("Height") or 0)*.5,math.abs(bounds.Position.Y-pivot.Y)+extent.Y*.5)
	-- Reserve more of the available frame for higher tiers. Size the set
	-- around the complete pose, then leave headroom on phones and bonus rolls.
	local presence=.73+.023*p.index+(row.giant and .045 or 0)
	local modelScale=core:GetScale()
	p.compact=math.min(cam.ViewportSize.X,cam.ViewportSize.Y)<490
	p.canvas=math.clamp(math.max(halfHeight/2.63,extent.X/6.2),.9*modelScale,1.49*modelScale)
	p.landing=ground
	core.Parent=folder
	hud.veil.BackgroundTransparency=1
	local function openSet(low)
		if space then space:Destroy() end
		space=stage(folder,pivot,p,low)
		if low then sigil(space,pivot,p,p.canvas,p.compact)(2.16) end
	end
	local function caption()
		if captioned then return end
		captioned=true
		local chance=if data.preview then "STUDIO PREVIEW" elseif data.first then "STARTER GIFT"
			else Palette.percent(row.pExact)
		hud.show(data,fresh,tint:Lerp(white,.28),p,chance)
		hud.name.Text=string.upper(display(data.title))
		if data.preview then hud.desc.Text="STUDIO PREVIEW" return end
		local earnings=if data.sale then "SOLD  +$"..compact(data.sale) else "$"..compact(row.rate).."/s"
		hud.desc.Text=if data.autoPlaced then "In garden    "..earnings
			elseif data.first then "Place to earn "..earnings
			elseif data.aimHint then earnings.."    "..data.aimHint else earnings
	end
	local function card(low)
		caption()
		if low then feedback.result(data,level) end
		ready=true
		hud.ready(low)
	end
	-- A disabled ScreenGui can retain its pre-rotation AbsoluteSize. Two rays
	-- measured on the live camera give the HUD-space centre and focal length,
	-- even with a notch and a bottom inset. No hidden UI is a sizing source.
	local previousView,previousFov,previousHUD,lens,focal,canvas
	local function projection(view,size)
		if previousView==view and previousFov==cam.FieldOfView and previousHUD==size then return end
		local frame=cam.CFrame
		lens=cam:WorldToScreenPoint(frame*V(0,0,-32)).Y
		local upper=cam:WorldToScreenPoint(frame*V(0,8,-32)).Y
		focal=math.max(1,4*(lens-upper))
		canvas=math.max(1,2*focal*math.tan(math.rad(cam.FieldOfView*.5)))
		previousView,previousFov,previousHUD=view,cam.FieldOfView,size
	end
	-- Fit the real bounding box in the remaining space under the grant tiles.
	local function frame(angle,zoom,height,tilt)
		local v=cam.ViewportSize
		local aspect=math.max(.2,v.X/math.max(1,v.Y))
		projection(v,hud.name.Parent.AbsoluteSize)
		local heightUI=hud.name.Parent.AbsoluteSize.Y
		local safe=math.clamp(heightUI/canvas,.56,1)
		local grants=data.wins and #data.wins>0
		local compact=heightUI<385
		local short=unit((326-heightUI)/54)
		local center=if grants then (compact and .455-.032*short or .469) elseif compact then .392-.05*short else .418
		local span=(grants and (compact and .25 or .284) or (compact and .333 or .376))*safe
		local distance=math.max(2*halfHeight/span+extent.Z*.19,12.86*p.canvas,extent.X*1.6/aspect)
		-- A little more headroom for crowns and for narrow, tall screens.
		local extra=if p.form=="Crown" then 1.09 elseif p.form=="Eclipse" then 1.057 else 1
		if compact then
			local tall=p.form=="Bloom" or p.form=="Clock" or p.form=="Seraph" or p.form=="Phoenix"
			extra*=if tall then 1.126 else 1.044
			if p.form=="Bloom" or p.form=="Clock" then extra*=1+.105*short end
		end
		if aspect<.68 then extra*=1.068 end
		local d=distance*zoom*extra/presence
		local aim=(hud.name.Parent.AbsolutePosition.Y+center*heightUI-lens)*d/focal
		local eye=pivot+V(sin(angle)*d,height*p.canvas,cos(angle)*d)
		local focus=pivot+V(0,aim,0)
		cam.CFrame=CFrame.lookAt(eye,focus)*A(0,0,tilt or 0)
		cam.Focus=F(focus)
	end
	local function stop()
		if cue then cue(release) cue=nil end
		if show then show.stop() show=nil end
		if highlight then highlight:Destroy() highlight=nil end
		hud.aperture.stop()
	end
	local function discardGPU()
		if not gpuGone then
			gpuGone=true
			if highlight then highlight.Adornee=core end
			gpu:Destroy()
		end
	end
	local function presentStill()
		stop()
		discardGPU()
		openSet(true)
		core:ScaleTo(modelScale) core:PivotTo(F(pivot)) animate(0)
		cam.FieldOfView=55
		grade.TintColor=white grade.Brightness=0 grade.Contrast=0 grade.Saturation=0
		hud.veil.BackgroundTransparency=1
		hud.starfall(3,tint,level)
		card(true)
		hud.arrive(3,true)
		hud.shine(0)
		repeat
			frame(0,1,.53)
			if hud.choice() then return hud.choice() end
			Run.RenderStepped:Wait()
		until not active()
		core:Destroy()
		space:Destroy()
	end
	if still or motion.limited() then return presentStill() end

	-- Build the set during charge, not on the visual hit.
	openSet(false)
	show=supernova(folder,pivot,p.beam,level,row.giant,p)
	cue=landingCue(folder,ground,row.id,p.beam)
	if not data.preview then
		foley.play(if row.giant or data.perfect then "Heavy" else "Land")
	end
	highlight=Instance.new("Highlight")
	highlight.Adornee=gpu highlight.OutlineColor=ice highlight.FillColor=p.beam
	highlight.DepthMode=Enum.HighlightDepthMode.Occluded highlight.Parent=folder
	for _,v in gpu.PCB:GetChildren() do
		if v:IsA("Trail") or v:IsA("PointLight") then v.Enabled=false end
	end
	spin=rotor(gpu)
	local dusk=C("9FACDC"):Lerp(p.beam,.11)
	local launch=time()
	while active() do
		if motion.limited() then return presentStill() end
		local t=time()-launch
		local elapsed=t-release
		if cue then cue(t) if elapsed>=0 then cue=nil end end
		if elapsed<0 then
			local u=unit(t)
			local warp=unit((t-1)/(release-1))
			local crush=smooth(warp)
			local power=smooth(u)
			local bob=.93*math.abs(sin(t*6.8))*(1-power)
			local at=target:Lerp(lift,power)+V(0,bob,0)
			local size=(.58+.32*power+.09*sin(pi*u)+.056*sin(17*t)*power)*(1-.91*crush)
			gpu:ScaleTo(size)
			gpu:PivotTo(F(at)*A(-.23+.14*sin(t*5),.47*sin(t*5)*(1-power)+power*2*pi,.16*sin(8*t)))
			spin(22*t+t*t*8)
			show.charge(t,u,warp,at)
			highlight.FillTransparency=.97-.67*power
			highlight.OutlineTransparency=.48-.4*power
			grade.TintColor=white:Lerp(dusk,power)
			grade.Brightness=-.16*power grade.Contrast=.15*power
			local a=cue and .075 or .53*sin(pi*u)-.12*power
			local pull=1-out(t/.94)
			local v=cam.ViewportSize
			local distance=(cue and 11.6 or 10.77+4*pull-1.42*power)*math.max(1,.93*v.Y/math.max(v.X,1))
			local position=at+V(sin(a)*distance,1.07+6*pull-.92*power,cos(a)*distance)
			local look=at+V(0,.27+pull,0)
			cam.CFrame=initial:Lerp(CFrame.lookAt(position,look),out(t/.62)) cam.Focus=F(at)
			cam.FieldOfView=58-9*power+crush*7
			hud.aperture.step(elapsed,p,at)
			hud.rarity.Text=if level>=2 then "???" else string.upper(p.rarity)
			hud.rarity.TextColor3=tint
			if not data.first then hud.paintLuck(data.category,data.luck) end
			hud.ls.Scale=scale*(1+.07*sin(2*pi*u))
			-- A replay may begin in the same render step as a choice. Delay the
			-- headings a beat so that old text cannot flash on the new card.
			hud.rarity.Visible=t>.085 and warp<=.18
			hud.luck.Visible=not data.first and hud.rarity.Visible
		else
			if not gpuGone then
				hud.rarity.Visible=false hud.luck.Visible=false
				hud.rarity.Text="" hud.luck.Text=""
				discardGPU()
				feedback.result(data,level)
				highlight.FillColor=C("0B061F")
			end
			local q=elapsed
			local rise=out(q/.46)
			local jump=sin(unit(q/.57)*pi)
			local land=smooth(q/.78)
			local hit=sin(pi*unit((q-.065)/.43))
			local drift=1-smooth(q/.67)
			local kick=level*.011*math.exp(-q*6)*sin(q*36)
			cam.FieldOfView=55+5.4*drift-(1.26+.85*level)*hit
			grade.TintColor=dusk:Lerp(white,out(q/.54))
			grade.Brightness=-.106*(1-rise)
			grade.Contrast=.05*drift grade.Saturation=.088*hit
			local angle=.051*sin(q*1.34)-(.164+.038*level)*drift
			frame(angle,1.03-.087*hit-.03*land,.5+.18*sin(q)-.84*jump,kick)
			hud.aperture.step(q,p,pivot)
			if highlight then
				local fill=smooth((q-.034*level)/.22)
				highlight.FillTransparency=1-(.35+.15*level)*(1-fill)
				highlight.OutlineColor=white:Lerp(tint,land)
				highlight.OutlineTransparency=.037+.963*smooth((q-.49)/.93)
				if q>=1.42 then highlight:Destroy() highlight=nil end
			end
			local at=pivot+V(0,(.37*jump+.124*sin(q*2.83)-.77*(1-rise))*p.canvas,0)
			if not ready then core:ScaleTo(modelScale*(.12+.88*rise+.115*jump)) end
			local yaw=.29*sin(q*1.45)-(if p.form=="Eclipse" then 1.85 else .81)*(1-rise)
			core:PivotTo(F(at)*A(.073*cos(q*2.17),yaw,.14*(1-land)))
			animate(q)
			show.burst(q,core,data.wins)
			hud.starfall(q,p.beam,level)
			if q>=.31 then
				caption()
				hud.arrive(q,false)
				hud.shine(q)
			end
			if not ready and t>=Palette.choices then card(false) end
			if ready then
				local choice=hud.choice()
				if choice then stop() return choice end
			end
		end
		Run.RenderStepped:Wait()
	end
	stop()
	-- A skip reopens the existing result without another roll.
	core:Destroy()
	if space then space:Destroy() end
	discardGPU()
end
