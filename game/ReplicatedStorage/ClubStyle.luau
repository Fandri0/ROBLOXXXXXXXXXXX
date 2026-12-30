-- Club uses the same lettering, enamel and shadows as Shop and Index.
-- Keep this palette local so the other ClubWidgets consumers keep their colors.
local base=require(script.Parent.ClubWidgets)
local style=require(script.Parent.HUDStyle)
local H=Color3.fromHex
local heavy=Font.fromEnum(Enum.Font.GothamBlack)
local W={
	new=base.new, place=base.place, box=base.box, edge=base.edge,
	icon=base.icon, emblem=base.emblem, viewport=base.viewport, scroll=base.scroll,
	white="FFFFFF", ink="FFFFFF", soft="B7D5F5", mint="64FFB3", gold="FFDD55",
	border="080913", cyan="42DEFF",
}

local colors={
	panel={"263653","141D30"}, inset={"172641","0C1528"},
	selected={"205FA8","10336F",W.cyan}, dim={"746988","493F62"},
	blue={"55C4FF","2076E5"}, green={"9BFA52","25BA47"},
	gold={"FFDB58","FF8519"}, purple={"C494FF","7842D5"},
	rose={"FF648F","D30037"}, meadow={"62E6FA","148E95"},
}
local gradients={}
for key,pair in colors do
	gradients[key]=ColorSequence.new(H(pair[1]),H(pair[2]))
end

function W.label(parent,name,x,y,w,h,value,color,size,align)
	local label=base.label(parent,name,x,y,w,h,value,color or W.ink,size,align)
	label.FontFace=heavy
	style.outline(label,math.clamp((size or 17)*.123,1.5,4))
	return label
end

-- A selection changes an existing gradient. Live timers don't create UI objects.
function W.paint(o,skin)
	skin=skin or "panel"
	if o:GetAttribute("Skin")==skin then return end
	o:SetAttribute("Skin",skin)
	o.UIGradient.Color=gradients[skin]
	o.UIStroke.Color=H(colors[skin][3] or W.border)
end
local function tile(parent,name,x,y,w,h,skin,button,weight)
	local o=base.box(parent,name,x,y,w,h,W.white,7,button)
	local pair=colors[skin or "panel"]
	style.enamel(o,pair[1],pair[2],weight)
	o.UIStroke.Color=H(pair[3] or W.border)
	o:SetAttribute("Skin",skin or "panel")
	return o
end
function W.card(parent,name,x,y,w,h,skin)
	return tile(parent,name,x,y,w,h,skin,false,2.6)
end
function W.option(parent,name,x,y,w,h,skin,weight)
	return tile(parent,name,x,y,w,h,skin,true,weight or 2.4)
end
function W.tint(button,skin)
	W.paint(button,skin)
	button.Caption.TextColor3=H(skin=="dim" and W.soft or W.ink)
	button.AutoButtonColor=skin~="dim"
end
function W.button(parent,name,x,y,w,h,value,skin,fn,size)
	local b=tile(parent,name,x,y,w,h,skin,true,3.2)
	style.lip(b)
	local caption=W.label(b,"Caption",4,0,w-8,h-3,value,W.ink,size)
	caption.Size=UDim2.new(1,-8,1,-3)
	W.tint(b,skin)
	if fn then b.Activated:Connect(fn) end
	return b
end
function W.bar(parent,name,x,y,w,h,color)
	local update=base.bar(parent,name,x,y,w,h,color)
	local track=parent[name]
	track.BackgroundColor3=H("0A1528")
	base.edge(track,W.border,1.4)
	return update
end
function W.pill(parent,name,x,y,w,h,value,tint)
	local bg=base.box(parent,name,x,y,w,h,"152340",6)
	base.edge(bg,W.border,1.7)
	return W.label(bg,"Text",4,0,w-8,h,value,tint,14),bg
end
return table.freeze(W)
