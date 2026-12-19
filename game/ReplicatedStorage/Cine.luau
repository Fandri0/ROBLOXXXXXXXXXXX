local display=require(script.Parent.DisplayNames)
local P,U,C=UDim2.new,UDim2.fromOffset,Color3.fromHex
return function(gui,fx,box,outlined,anchor,txt,button,new)
	local f={}
	local veil=box(fx,"Flash",0,-130,1,1,"FFFFFF")
	veil.Size=P(1,0,1,260) veil.BackgroundTransparency=1 f.veil=veil
	local bars=box(fx,"Cinema",0,0,1,1) bars.Size=P(1,0,1,0)
	local top=box(bars,"Top",0,-150,1,1,"000000")
	local bottom=box(bars,"Bottom",0,0,1,1,"000000")
	local panel=box(bars,"Luck",0,0,219,97,"C9F7E1",20)
	panel.BackgroundTransparency=.42
	local ps=anchor(panel,.5,0)
	outlined(txt(panel,"Label",0,63,219,30,"LUCK",17,"FFFFFF"),2.8)
	local band=box(bars,"Band",0,0,480,39,"08121C")
	local zs=anchor(band,.5,0)
	new("UIGradient",band,{Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.28,.36),NumberSequenceKeypoint.new(.72,.36),NumberSequenceKeypoint.new(1,1)})})
	f.zone=outlined(txt(band,"Biome",0,0,480,39,"",20,"AEFF71"),2.7)
	f.luck=outlined(txt(fx,"Chance",0,0,540,63,"",41,"FFE268"),4)
	f.ls=anchor(f.luck,.5,0)
	f.skip=button(fx,"Skip",-14,-10,144,39,"SKIP","495161","232532")
	local ks=anchor(f.skip,1,1)
	f.name=outlined(txt(fx,"Title",0,0,650,48,"",40,"FFFFFF"),3)
	f.ns=anchor(f.name,.5,0)
	f.name.TextScaled=true new("UITextSizeConstraint",f.name,{MaxTextSize=38})
	f.desc=outlined(txt(fx,"Rate",0,0,530,34,"",23,"99FF53"),3)
	local ds=anchor(f.desc,.5,0)
	f.rarity=outlined(txt(fx,"Rarity",0,0,540,33,"",19,"AFEBFF"),2.7)
	local rs=anchor(f.rarity,.5,0)
	f.badge=outlined(txt(fx,"New",0,0,320,25,"",17,"FF4752"),2)
	f.badge.UIStroke.Color=C("FFFFFF")
	local bs=anchor(f.badge,.5,0)
	local buttons=box(fx,"Choices",0,-24,502,63)
	local bs2=anchor(buttons,.5,1)
	local repeatBtn=button(buttons,"Again",0,0,242,60,"THROW AGAIN","DCFF6A","58C708")
	local homeBtn=button(buttons,"Home",260,0,242,60,"GO BACK","7CDCFF","1987EC")
	repeatBtn.Caption.TextSize=24 homeBtn.Caption.TextSize=24
	local choice
	repeatBtn.Activated:Connect(function() choice="Again" end)
	homeBtn.Activated:Connect(function() choice="Home" end)
	function f.choice() return choice end
	function f.ready() buttons.Visible=true end
	function f.flight() panel.Visible=true band.Visible=true f.luck.Visible=true end
	local scale
	function f.start()
		local v=gui.AbsoluteSize
		choice=nil buttons.Visible=false panel.Visible=false band.Visible=false f.luck.Visible=false
		scale=math.min(1.45,v.X/705,v.Y/794)
		bs2.Scale=math.min(1.5,v.X/544,math.max(.64,v.Y/715))
		buttons.Position=P(.5,0,1,-math.max(9,24*scale))
		local y=math.max(8,v.Y*.102-28)
		top.Size=P(1,0,0,150+y) bottom.Size=P(1,0,0,y+165) bottom.Position=P(0,0,1,-y-27)
		bars.Visible=true panel.Position=P(.5,0,0,y)
		band.Position=P(.5,0,0,y+97*scale)
		f.luck.Position=P(.5,0,0,y+3*scale)
		ps.Scale=scale zs.Scale=scale
		ks.Scale=math.max(.66,scale*.83)
		f.name.Text="" f.desc.Text="" f.rarity.Text="" f.badge.Text="" f.luck.Text=""
		f.luck.TextSize=41 f.luck.UIStroke.Thickness=4
		f.veil.BackgroundTransparency=1
		return scale
	end
	function f.impact()
		bars.Visible=false
		f.luck.Position=P(.5,0,.39,0)
		f.luck.TextSize=33 f.luck.UIStroke.Thickness=5
		f.name.Position=P(.5,0,0,36*scale)
		f.desc.Position=P(.5,0,0,109*scale)
		f.badge.Position=P(.5,0,0,84*scale)
		f.rarity.Position=P(.5,0,0,4*scale)
		ds.Scale=scale rs.Scale=scale bs.Scale=scale
	end
	function f.show(data,fresh,ice)
		f.luck.Position=P(.5,0,0,(fresh and 134 or 110)*scale)
		f.luck.UIStroke.Thickness=3
		f.luck.TextSize=30
		f.rarity.Text=string.upper(display(data.row.skin>1 and data.skin or data.rarity))
		f.rarity.TextColor3=ice
		f.badge.Text=fresh and "NEW!" or ""
		f.desc.Position=P(.5,0,0,(fresh and 108 or 84)*scale)
	end
	return f
end
