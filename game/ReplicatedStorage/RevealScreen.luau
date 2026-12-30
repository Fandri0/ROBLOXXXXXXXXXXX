-- One reusable, non-interactive overlay. It sits below the HUD, so the comet,
-- the skip button and touch controls keep their normal input priorities.
local Palette=require(script.Parent.RevealPalette)
local V,U,D,C=Vector2.new,UDim2.fromOffset,UDim2.fromScale,Color3.fromHex
local pi,sin,cos=math.pi,math.sin,math.cos
local white,night=C("FFFFFF"),C("07061B")
local nk=NumberSequenceKeypoint.new
local function unit(x) return math.clamp(x,0,1) end
local function ease(x) return 1-(1-unit(x))^3 end
local function smooth(x) x=unit(x) return x*x*(3-2*x) end
local function panel(root,name,color,gradient,angle)
	local o=Instance.new("Frame")
	o.Name=name o.BorderSizePixel=0 o.BackgroundColor3=color
	o.AnchorPoint=V(.5,.5) o.Position=D(.5,.5) o.Size=D(1,1)
	o.Active=false o.Selectable=false
	if gradient then
		local g=Instance.new("UIGradient")
		g.Transparency=gradient g.Rotation=angle or 0
		g.Parent=o
	end
	o.Parent=root
	return o
end
local function outline(root)
	local o=panel(root,"Wave",white)
	o.BackgroundTransparency=1 o.Visible=false
	local r=Instance.new("UICorner") r.CornerRadius=UDim.new(1,0) r.Parent=o
	local stroke=Instance.new("UIStroke")
	stroke.Name="Line" stroke.Parent=o
	return o
end
return function(gui)
	local screen=Instance.new("ScreenGui")
	screen.Name="RevealLight"
	screen.DisplayOrder=gui.DisplayOrder-2
	screen.Enabled=false screen.ResetOnSpawn=false
	screen.ScreenInsets=Enum.ScreenInsets.None screen.ClipToDeviceSafeArea=false
	screen.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
	screen.Parent=gui.Parent
	gui.Destroying:Connect(function() screen:Destroy() end)

	local fall=NumberSequence.new({nk(0,.01),nk(.23,.76),nk(.44,1),nk(.59,1),nk(.8,.71),nk(1,.03)})
	local grad=NumberSequence.new({nk(0,1),nk(.44,.55),nk(.5,.03),nk(.56,.55),nk(1,1)})
	local spark=NumberSequence.new({nk(0,1),nk(.29,.83),nk(.78,.01),nk(1,1)})
	local shade=panel(screen,"Sides",night,fall,0)
	local top=panel(screen,"Top",night,fall,90)
	local iris=panel(screen,"Iris",night)
	local focus=panel(screen,"Focus",white)
	focus.Size=U(1,1) focus.BackgroundTransparency=1
	local beams,arcs,flares={}, {}, {}
	local profile
	for i=1,36 do
		local ray=panel(focus,"Wake",white,spark)
		beams[i]=ray
	end
	for i=1,3 do arcs[i]=outline(focus) end
	-- A secret's two streaks fall into the last point of light and peel
	-- away on opposite sides. Allocate the strips only on the first Secret.
	local split
	local function eclipse(t,p,d)
		if p.form~="Eclipse" or t<=-.55 or t>=.57 then
			if split then split.root.Visible=false end
			return
		end
		local count=16
		if not split then
			local root=panel(focus,"Corona",white)
			root.BackgroundTransparency=1
			split={root=root}
			for j=0,1 do
				local tint=j==0 and p.tint or p.accent
				local stripe={}
				for i=1,count do
					local u=(i-1)/count
					stripe[i]=panel(root,"Arc",tint:Lerp(white,.88*(1-u)^5))
				end
				split[j+1]=stripe
			end
		end
		split.root.Visible=true
		local opening=t>=0
		local q=unit(math.abs(t)/(opening and .57 or .55))
		local outward=opening and ease(q) or q^1.36
		local a0=if opening then 3.74*outward else -4.27*(1-(1-q)^2)
		local opacity=1-smooth((q-.48)/.52)
		for side=1,2 do
			local a=a0+(side-1)*pi
			local radius=d*(.012+outward*(opening and .76 or .61))
			local x,y=radius*cos(a),radius*sin(a)
			for i,node in split[side] do
				local u=i/count
				local r=radius*(1+u*(opening and -.26 or .33))+.072*d*u*(1-outward)
				local angle=a-2.27*u
				local ex,ey=r*cos(angle),r*sin(angle)
				node.Position=U((x+ex)*.5,(y+ey)*.5)
				node.Rotation=math.deg(math.atan2(ey-y,ex-x))
				node.Size=U(1+((ex-x)^2+(ey-y)^2)^.5,math.max(1,(1-u*.97)*d*.018))
				node.BackgroundTransparency=1-opacity*(1-u^2)
				x,y=ex,ey
			end
		end
	end
	for i,angle in {0,90,35,-35,0,0} do
		local stripe=panel(focus,"Lens",white,grad)
		stripe.Rotation=angle
		flares[i]=stripe
	end
	local function paint(p)
		profile=p
		iris.BackgroundColor3=night:Lerp(p.ink,.17)
		shade.BackgroundColor3=night:Lerp(p.ink,.2)
		for i,s in beams do s.BackgroundColor3=Palette.spectrum(p,i,#beams) end
		for i,s in arcs do s.Line.Color=({p.ice,p.beam,p.accent})[i] end
		for i,s in flares do s.BackgroundColor3=if i<=2 then white elseif i==6 then p.tint else p.ice end
	end
	local fx={}
	function fx.stop()
		if screen.Parent then screen.Enabled=false end
		profile=nil
	end
	function fx.step(t,p,at)
		if t>1.17 then
			if screen.Enabled then fx.stop() end
			return
		end
		if profile~=p then paint(p) end
		screen.Enabled=true
		local cam=workspace.CurrentCamera
		local dim=screen.AbsoluteSize
		local xy=cam:WorldToScreenPoint(at)
		local shortest=math.max(1,math.min(dim.X,dim.Y))
		local maxSide=math.max(dim.X,dim.Y)
		focus.Position=U(xy.X-screen.AbsolutePosition.X,xy.Y-screen.AbsolutePosition.Y)
		eclipse(t,p,shortest)
		local charge=t<0
		local u=if charge then unit(1+t/Palette.release) else 1
		local seal=smooth((u-.828)/.172)
		local fade=1-smooth(t/1.17)
		local intensity=.125+p.tier*.058
		local edge=if charge then smooth(u*1.6)*(.62+intensity) else fade*.45
		shade.BackgroundTransparency=1-edge
		top.BackgroundTransparency=1-edge*.77
		-- One short dark cut and a local flare instead of a screen-wide white flash.
		iris.BackgroundTransparency=if charge then 1-seal else ease(t/.18)
		local n=if shortest<460 then 18+3*p.level else 23+4*p.level
		local twist=(1-u)^2*1.25
		for i,s in beams do
			local b=(i*.618034)%1
			local q=if charge then (u*(1.88+b)+i*.413)%1 else unit((t-.1*b)/(.36+.51*b))
			local alpha=if charge then .77*smooth(u*2)*sin(q*pi)*(1-seal*.9)
				else (.88-.22*b)*sin(q*pi)^.75
			s.Visible=i<=n and alpha>.006
			if s.Visible then
				local a=i*2*pi/n+.071*cos(i*4.04)+twist
				local r=if charge then (.79-.61*q)*(1-.77*seal) else .055+ease(q)*(.43+.56*b)
				local len=(if charge then (.075+.19*q) else (.14+.24*b)*(1-q*.73))*shortest
				local thick=if i%4==0 then 3.5+5*b else 1.15+b*1.84
				s.Position=U(r*cos(a)*shortest,r*sin(a)*shortest)
				s.Size=U(len,math.max(1,thick*shortest/720))
				s.Rotation=math.deg(a)+(charge and 180-12*(1-seal) or 0)
				s.BackgroundTransparency=1-alpha
			end
		end
		for i,o in arcs do
			local q=if charge then unit((u-.11*i)/(.97-.11*i)) else unit((t-(i-1)*.139)/(.57+i*.06))
			local hit=sin(pi*q)
			o.Visible=hit>.023 and (i<=2 or p.tier>=3)
			if o.Visible then
				local r=if charge then (.36+.29*i)*(1-.94*q*q) else .021+(.68+.187*(i%2))*ease(q)
				local width=shortest*r*2
				o.Size=U(width,width)
				o.Line.Thickness=math.max(.6,(if charge then 2 else 1.7+5.73*(1-q))*shortest/700)
				o.Line.Transparency=1-(charge and .59 or .8)*hit
			end
		end
		local hit=if charge then seal^.78 else 1-ease(t/.58)
		for i,s in flares do
			s.Visible=hit>.001
			if s.Visible then
				local wide=i==1 or i>=5
				local len=if wide then maxSide*1.8 else shortest*(i==2 and 1.02 or .65)
				local thick=if i==6 then .116 elseif i==5 then .041 else .008
				s.Size=U(math.max(1,len*hit^.58),math.max(1,shortest*thick*hit))
				s.BackgroundTransparency=1-hit*(i==6 and .25 or i==5 and .45 or .97)
			end
		end
	end
	return fx
end
