-- Keep distant gardens static. Never move an interaction point on the server.
local scene=workspace:WaitForChild("NeuroGarden")
local P=require(game.ReplicatedStorage.Protocol)
local tracked={}
local function watch(g)
	local list=g:FindFirstChild("Models")
	if not list then return end
	local function add(m)
		if m:IsA("Model") then tracked[m]=m:GetPivot() end
	end
	list.ChildAdded:Connect(add)
	for _,m in list:GetChildren() do add(m) end
end
scene.ChildAdded:Connect(watch)
for _,g in scene:GetChildren() do watch(g) end
local dt=0
game:GetService("RunService").RenderStepped:Connect(function(delta)
	dt+=delta if dt<.05 then return end dt=0
	local c=workspace.CurrentCamera
	if not c then return end
	for m,base in tracked do
		if not m:IsDescendantOf(scene) then tracked[m]=nil continue end
		if (c.CFrame.Position-base.Position).Magnitude<85 then
			local t=time()+(m:GetAttribute("Uid") or 0)
			base=m:GetAttribute("Rest") or base
			local desired=base*CFrame.new(0,.23*math.sin(t*1.9),0)*CFrame.Angles(0,.19*math.cos(t*1.1),0)
			m:PivotTo(desired)
		end
	end
end)
