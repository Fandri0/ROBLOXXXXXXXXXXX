-- Shared across Grow Club, the equipment menus and the garden HUD.
local tween=game:GetService("TweenService")
local W={}
local H,U,S=Color3.fromHex,UDim2.fromOffset,UDim2.fromScale
W.ink="253558"
W.white="FFFFFF"
W.soft="546885"
W.mint="147662"
W.gold="98500B"
W.paper="F2F7FF"
local colors={
	green={"78EAB5","124C47"}, blue={"A1DEFF","194975"},
	gold={"FFDA65","613D1D"}, purple={"D7C6FF","463585"},
	dim={"EAF0F8",W.soft}, rose={"FFADB6","742940"},
}

function W.new(kind,parent,props)
	local node=Instance.new(kind)
	for k,v in props do node[k]=v end
	node.Parent=parent
	return node
end
function W.place(o,x,y,w,h)
	o.Position=U(x,y)
	o.Size=U(w,h)
	return o
end
function W.edge(o,color,width,alpha)
	return W.new("UIStroke",o,{Name="Edge",Color=H(color),Thickness=width or 1.25,Transparency=alpha or 0,
		ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
end
function W.box(parent,name,x,y,w,h,hex,radius,button)
	local node=W.new(button and "TextButton" or "Frame",parent,{Name=name,Position=U(x,y),Size=U(w,h),
		BackgroundColor3=H(hex or W.white),BorderSizePixel=0,BackgroundTransparency=hex and 0 or 1})
	if button then node.Text="" node.AutoButtonColor=true end
	if radius then W.new("UICorner",node,{CornerRadius=UDim.new(0,radius)}) end
	return node
end
function W.label(parent,name,x,y,w,h,value,color,size,align,sub)
	local t=W.new("TextLabel",parent,{Name=name,Position=U(x,y),Size=U(w,h),BackgroundTransparency=1,
		Font=sub and Enum.Font.GothamBold or Enum.Font.FredokaOne,TextColor3=H(color or W.ink),Text=value or "",
		TextScaled=true,TextXAlignment=align=="left" and Enum.TextXAlignment.Left or align=="right" and Enum.TextXAlignment.Right or Enum.TextXAlignment.Center})
	W.new("UITextSizeConstraint",t,{MaxTextSize=size or 17,MinTextSize=8})
	return t
end
function W.card(p,name,x,y,w,h,fill)
	local o=W.box(p,name,x,y,w,h,fill or W.white,16)
	W.edge(o,"BCCDE2",1,.53)
	return o
end
-- The shade extends through the notch. The window stays inside the HUD safe area.
function W.backdrop(gui,name)
	local layer=W.new("ScreenGui",gui.Parent,{Name=name,DisplayOrder=gui.DisplayOrder-1,
		ScreenInsets=Enum.ScreenInsets.None,ResetOnSpawn=false,Enabled=false,ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
	local shade=W.box(layer,"Shade",0,0,1,1,"18264A")
	shade.Size=S(1,1)
	shade.BackgroundTransparency=.55
	gui.Destroying:Connect(function() layer:Destroy() end)
	return layer
end
function W.window(parent,name,w,h)
	local main=W.box(parent,name,0,0,w,h,W.paper,26)
	main.Position=S(.5,.5)
	main.AnchorPoint=Vector2.new(.5,.5)
	W.edge(main,W.white,4)
	return main
end
-- MaxTextSize is in screen pixels. Let the smaller equipment windows use
-- larger type when enlarged on desktop, while preserving the mobile sizes.
function W.scaleText(window,zoom)
	local limits=setmetatable({},{__mode="k"})
	local function apply(limit,size)
		limit.MaxTextSize=math.round(size*math.clamp(zoom.Scale/1.2,1,1.35))
	end
	window.DescendantAdded:Connect(function(node)
		if node:IsA("UITextSizeConstraint") then
			limits[node]=node.MaxTextSize
			apply(node,limits[node])
		end
	end)
	zoom:GetPropertyChangedSignal("Scale"):Connect(function()
		for limit,size in limits do
			if limit.Parent then apply(limit,size) end
		end
	end)
end
function W.close(parent,x,y,fn)
	local exit=W.box(parent,"Close",x,y,40,40,"FFCCD2",20,true)
	for _,angle in {-45,45} do
		W.box(exit,"Cross",10,18,20,4,"AF3751",2).Rotation=angle
	end
	if fn then exit.Activated:Connect(fn) end
	return exit
end
function W.tint(o,skin)
	local v=colors[skin]
	o.BackgroundColor3=H(v[1])
	o.Caption.TextColor3=H(v[2])
	o.AutoButtonColor=skin~="dim"
end
function W.button(parent,name,x,y,w,h,value,skin,fn,size)
	local b=W.box(parent,name,x,y,w,h,W.white,math.min(14,h/2),true)
	W.label(b,"Caption",4,0,w-8,h,value,W.ink,size or 17)
	W.tint(b,skin)
	if fn then b.Activated:Connect(fn) end
	return b
end
function W.bar(parent,name,x,y,w,h,color)
	local track=W.box(parent,name,x,y,w,h,"DCE6F2",h/2)
	local fill=W.box(track,"Fill",0,0,w,h,color,h/2)
	return function(value,tone)
		value=math.clamp(value,0,1)
		fill.Visible=value>0
		fill.Size=S(value,1)
		if tone then fill.BackgroundColor3=H(tone) end
	end
end
function W.pill(parent,name,x,y,w,h,value,tint)
	local bg=W.box(parent,name,x,y,w,h,"F7FAFF",h/2)
	return W.label(bg,"Text",4,0,w-8,h,value,tint,14),bg
end
function W.scroll(parent,name,x,y,w,h,height)
	return W.new("ScrollingFrame",parent,{Name=name,Size=U(w,h),Position=U(x,y),CanvasSize=U(0,height),BackgroundTransparency=1,
		ScrollBarThickness=4,ScrollBarImageColor3=H("91B3D5"),VerticalScrollBarInset=Enum.ScrollBarInset.None,BorderSizePixel=0,
		ScrollingDirection=Enum.ScrollingDirection.Y,ClipsDescendants=true})
end
function W.viewport(parent,name,x,y,w,h,fov)
	local view=W.new("ViewportFrame",parent,{Name=name,Position=U(x,y),Size=U(w,h),BackgroundTransparency=1,
		Ambient=H("BAC6E5"),LightColor=H("FFEBC8"),LightDirection=Vector3.new(-.62,-.97,-.86)})
	local cam=W.new("Camera",view,{FieldOfView=fov or 29})
	view.CurrentCamera=cam
	return view,cam
end

W.icon=require(script.Parent.InterfaceArt)
function W.wallet(parent,name,x,y,w,h,size)
	local wallet=W.label(parent,name,x,y,w,h,"",W.ink,size,"right")
	W.new("UIPadding",wallet,{PaddingLeft=UDim.new(0,27)})
	local coin=W.icon(wallet,22,0,0,23,23)
	-- TextBounds includes UIScale. Keep the gap fixed in local coordinates.
	local function align()
		if wallet.AbsoluteSize.X<=0 then return end
		local width=wallet.TextBounds.X*wallet.Size.X.Offset/wallet.AbsoluteSize.X
		coin.Position=UDim2.new(1,-27-width,.5,-11.5)
	end
	wallet:GetPropertyChangedSignal("TextBounds"):Connect(align)
	wallet:GetPropertyChangedSignal("AbsoluteSize"):Connect(align)
	align()
	return wallet
end
function W.launcher(parent,name,x,y,id,caption,fill)
	local b=W.box(parent,name,x,y,80,80,fill,20,true)
	W.edge(b,W.white,3)
	W.icon(b,id,17,5,46,46)
	W.label(b,"Label",2,50,76,25,caption,W.ink,20)
	local scale=W.new("UIScale",b,{})
	b.MouseEnter:Connect(function() tween:Create(scale,TweenInfo.new(.13),{Scale=1.04}):Play() end)
	b.MouseLeave:Connect(function() tween:Create(scale,TweenInfo.new(.12),{Scale=1}):Play() end)
	return b
end
function W.emblem(parent,x,y,w,h,kind)
	return W.icon(parent,kind=="gem" and 12 or kind=="chest" and 13 or 20,x,y,w,h)
end
return table.freeze(W)
