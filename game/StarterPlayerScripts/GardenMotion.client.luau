-- Server handles (including Move prompts) never move with cosmetic animation.
local tags=game:GetService('CollectionService')
local gui=game:GetService('GuiService')
local art=require(game.ReplicatedStorage:WaitForChild('Sculpture'))
local tracked={}
local function watch(handle)
	tracked[handle]={}
end
local function clear(state)
	if state.core then state.core:Destroy() end
	if state.bubble then state.bubble:Destroy() end
	table.clear(state)
end
tags:GetInstanceAddedSignal('GardenCore'):Connect(watch)
tags:GetInstanceRemovedSignal('GardenCore'):Connect(function(handle)
	if tracked[handle] then clear(tracked[handle]) tracked[handle]=nil end
end)
for _,handle in tags:GetTagged('GardenCore') do watch(handle) end

local function dialogue(handle,state,t,still)
	local role=handle.Parent:GetAttribute('Dialogue')
	if not role then
		if state.bubble then state.bubble:Destroy() state.bubble=nil end
		return
	end
	if not state.bubble then
		local bubble=Instance.new('BillboardGui')
		bubble.Name='Dialogue' bubble.Size=UDim2.fromOffset(144,26) bubble.MaxDistance=46
		bubble.StudsOffsetWorldSpace=Vector3.new(0,handle.Parent:GetAttribute('Giant') and 7 or 5.35,0)
		local line=Instance.new('TextLabel') line.Name='Line' line.Size=UDim2.fromScale(1,1)
		line.Font=Enum.Font.GothamBold line.TextSize=14 line.TextColor3=Color3.fromHex('A2FFEA')
		line.BackgroundColor3=Color3.fromHex('102940') line.BackgroundTransparency=.12
		Instance.new('UICorner',line) line.Parent=bubble bubble.Parent=handle state.bubble=bubble
	end
	local line=state.bubble.Line
	local prompt=role=='Prompt'
	line.Text=prompt and '> Hello, G-Plex!' or 'Hi, Pulse!'
	line.MaxVisibleGraphemes=still and -1 or math.max(0,math.floor(((t%6)-(prompt and 0 or 2))*10))
	state.bubble.Enabled=line.MaxVisibleGraphemes~=0
end
local elapsed=0
game:GetService('RunService').Heartbeat:Connect(function(dt)
	elapsed+=dt
	local cam=workspace.CurrentCamera
	if elapsed<.05 or not cam then return end
	elapsed=0
	local still=gui.ReducedMotionEnabled
	local t=time()
	local budget=3
	for handle,state in tracked do
		local model=handle.Parent
		if not model or not handle:IsDescendantOf(workspace) then continue end
		local distance=(cam.CFrame.Position-handle.Position).Magnitude
		if distance>210 then
			if state.core then clear(state) end
			continue
		end
		if state.core and state.still~=still then clear(state) end
		if not state.core then
			if budget<=0 or distance>190 or not model:GetAttribute('CoreId') then continue end
			budget-=1
			local row={id=model:GetAttribute('CoreId'),skin=model:GetAttribute('Skin'),
				hue=model:GetAttribute('Hue'),giant=model:GetAttribute('Giant')}
			state.home=handle.CFrame state.still=still
			state.core,state.animate=art(row,state.home)
			state.core.Parent=handle
		elseif state.home~=handle.CFrame then
			state.home=handle.CFrame state.core:PivotTo(state.home)
		end
		if distance>85 then continue end
		local pixel=cam:WorldToViewportPoint(handle.Position)
		local size=cam.ViewportSize
		if pixel.Z<=0 or pixel.X< -150 or pixel.X>size.X+150 or pixel.Y< -150 or pixel.Y>size.Y+150 then continue end
		dialogue(handle,state,t,still)
		if not still then state.animate(t+model:GetAttribute('Uid')*.37) end
	end
end)
