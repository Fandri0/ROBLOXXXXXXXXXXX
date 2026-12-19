-- Run on the Play test server. Read-only checks on the five island gardens.
local scene=workspace.NeuroGarden
local P=require(game.ReplicatedStorage.Protocol)
local xs={}
for i=1,5 do
	local g=scene[P.plotName(i)]
	local pos=g:GetPivot().Position
	assert((pos-P.origin(i).Position).Magnitude<.01 and pos.Z==88)
	assert(not xs[pos.X])
	xs[pos.X]=true
	assert(g.PC.Seat and g.PC.Terminal and g.Models and g.Yard.Upgrade)
	assert(not g:FindFirstChild("Socket_1") and not g:FindFirstChild("Dashboard"))
end
local wall=scene.IslandBounds.Limit
assert(wall.CanCollide and wall.Size.Y>50 and wall.Position.Z==-8)
return "Five gardens and launch barrier verified"
