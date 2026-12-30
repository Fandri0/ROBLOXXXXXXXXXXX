-- Heights are in studs. The horizontal budget fits two moving XL specimens
-- even at the manual placement limit (sqrt(52) studs, 10 on the auto grid).
local bounds=require(script.Parent.ArtifactBounds)
local multipliers=table.freeze({1,1.13,1.29,1.46,1.67,1.88,2.13,2.42,2.75,3.13,3.54,4})
local Scale={multipliers=multipliers,clearance=.88}
function Scale.tier(id)
	local profile=bounds[id]
	return if profile then profile[1] else 1
end
function Scale.height(id,giant)
	return 2.4*multipliers[Scale.tier(id)]*(if giant then 1.43 else 1)
end
function Scale.lift(id,giant)
	return Scale.clearance+.5*Scale.height(id,giant)
end
function Scale.layout(id,giant,measure)
	local tier=Scale.tier(id)
	local height=Scale.height(id,giant)
	-- The body, crown and suspension are in a six-unit authoring frame.
	-- The per-body envelope covers the full animation, including rotations.
	local radius=math.min(3.52,3.42*6/height)
	local b=bounds[id] or {tier,-3,3,3.6}
	local bottom,top,reach=b[2],b[3],b[4]
	local ratio=math.min((5.86-.055*tier)/(top-bottom),radius/reach)
	return {
		tier=tier,height=height,radius=radius,
		period=2.21+.094*tier+.13*((id*7)%6),
		ratio=if measure then 1 else ratio,
		offset=if measure then 0 else -.5*(top+bottom)*ratio,
		half=(top-bottom)*.5*ratio,
	}
end
return table.freeze(Scale)
