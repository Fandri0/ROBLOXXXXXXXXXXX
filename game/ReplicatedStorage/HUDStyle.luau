-- Shared finish for HUD windows and controls, including responsive buttons.
local Style={}
local C=Color3.fromHex
function Style.shine(parent)
	local glass=Instance.new("Frame")
	glass.ZIndex=parent.ZIndex glass.Name="Gloss" glass.Size=UDim2.fromScale(1,1) glass.BackgroundColor3=C("FFFFFF") glass.BorderSizePixel=0 glass.Parent=parent
	local g=Instance.new("UIGradient")
	local K=NumberSequenceKeypoint.new
	g.Transparency=NumberSequence.new({
		K(0,.8),K(.14,.99),K(.397,1),K(.401,.87),K(.443,.82),K(.446,1),
		K(.55,1),K(.553,.82),K(.568,.82),K(.572,1),K(.608,1),K(.611,.9),K(.635,.9),K(.639,1),K(1,1)
	})
	g.Rotation=61 g.Parent=glass
end
function Style.outline(label,width)
	local s=label:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke",label)
	s.Color=C("0B0B13")
	s.Thickness=width or 2.1
end
function Style.lip(button,name)
	local edge=Instance.new("Frame")
	edge.Name=name or "Lip"
	edge.BorderSizePixel=0
	edge.Position=UDim2.new(0,2,1,-5)
	edge.Size=UDim2.new(1,-4,0,3)
	edge.BackgroundColor3=C("111223")
	edge.BackgroundTransparency=.57
	edge.ZIndex=button.ZIndex
	edge.Parent=button
	Instance.new("UICorner",edge).CornerRadius=UDim.new(0,1)
end
local function edge(o,width)
	local border=Instance.new("UIStroke")
	border.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
	border.Color=C("080913")
	border.Thickness=width
	border.Parent=o
end
function Style.enamel(o,top,bottom,width)
	o.BackgroundColor3=C("FFFFFF")
	edge(o,width or 2.5)
	local paint=Instance.new("UIGradient")
	paint.Rotation=90
	paint.Color=ColorSequence.new(C(top),C(bottom))
	paint.Parent=o
	return paint
end
-- Offset height keeps the title strip aligned with text at every UIScale.
function Style.card(panel,height,top,bottom)
	panel.BackgroundColor3=C("080F18")
	panel.BackgroundTransparency=.17
	edge(panel,2.2)
	if not height then return end
	local header=Instance.new("Frame")
	header.Name="Header"
	header.Size=UDim2.new(1,0,0,height)
	header.BorderSizePixel=0
	header.Parent=panel
	Instance.new("UICorner",header).CornerRadius=UDim.new(0,3)
	local paint=Style.enamel(header,top or "FFE994",bottom or "FA8F22",1.7)
	Style.shine(header)
	return paint
end
return Style
