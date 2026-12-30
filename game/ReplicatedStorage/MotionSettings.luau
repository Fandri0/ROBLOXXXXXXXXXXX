-- Local session preference. A device requesting reduced motion always wins.
local Gui=game:GetService("GuiService")
local reduced=false
local Motion={}
function Motion.limited()
	return reduced or Gui.ReducedMotionEnabled
end
function Motion.toggle()
	if not Gui.ReducedMotionEnabled then reduced=not reduced end
	return Motion.limited()
end
function Motion.caption()
	if Gui.ReducedMotionEnabled then return "Motion    System low" end
	return if reduced then "Motion    Low" else "Motion    Full"
end
return table.freeze(Motion)
