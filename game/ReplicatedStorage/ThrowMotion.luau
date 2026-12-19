-- Local wind-up, release and follow-through. Works with classic motors and avatar constraints.
local Run=game:GetService("RunService")
local V,A,F=Vector3.new,CFrame.Angles,CFrame.new
return function(ch,gpu,active)
	local root=ch and ch:FindFirstChild("HumanoidRootPart")
	local hand=ch and (ch:FindFirstChild("RightHand") or ch:FindFirstChild("Right Arm"))
	if not root or not hand or not active() then return end
	local joints={}
	for _,m in ch:GetDescendants() do
		if m:IsA("Motor6D") or m:IsA("AnimationConstraint") then joints[m.Name:gsub(" ","")]=m end
	end
	local camera=workspace.CurrentCamera
	local origin=root.Position
	local current=0
	local start=time()
	local function pose(key,rx,ry,rz,blend)
		local j=joints[key]
		if j and j.Parent then j.Transform=j.Transform:Lerp(A(rx,ry,rz),blend) end
	end
	local link=Run.PreSimulation:Connect(function()
		if not active() then return end
		local wind=math.min(1,current/.69)
		local toss=math.clamp((current-.69)/.31,0,1)^2
		local w=math.sin(wind*1.57)
		pose("Waist",.14*w-.48*toss,-.74*w+1.37*toss,.18*w-.3*toss,w)
		pose("RightShoulder",-.93*w+3.61*toss,.2,.97*w-.85*toss,w)
		pose("RightElbow",1.53*(1-toss),0,0,w)
		pose("LeftShoulder",1.21-1.74*toss,0,-.43,w)
		pose("Neck",-.11,.4-.76*toss,0,w)
	end)
	local function move()
		gpu:ScaleTo(.41)
		while active() and root.Parent and hand.Parent do
			current=math.min(1,(time()-start)/1.04)
			local a=current*current
			local angle=.34+.86*a
			local distance=8.8-a*3.2
			local focus=origin+V(.52,1.03,0)
			camera.CFrame=CFrame.lookAt(focus+V(math.sin(angle)*distance,.54-a,math.cos(angle)*distance),focus)*A(0,0,-.11*a)
			gpu:PivotTo(CFrame.lookAt(hand.Position+V(.14,-.46,0),camera.CFrame.Position)*A(-.22,.25,.16+current*.51)*A(0,math.pi,0))
			if current>=1 then return gpu:GetPivot().Position end
			Run.RenderStepped:Wait()
		end
	end
	local good,pos=pcall(move)
	link:Disconnect()
	for _,key in {"Waist","RightShoulder","RightElbow","LeftShoulder","Neck"} do
		local j=joints[key]
		if j and j.Parent then j.Transform=CFrame.identity end
	end
	if good then return pos end
end
