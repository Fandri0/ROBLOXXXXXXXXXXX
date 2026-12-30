local style=require(script.Parent.HUDStyle)
local W=require(script.Parent.ClubWidgets)
local motionSettings=require(game:GetService("ReplicatedStorage"):WaitForChild("MotionSettings"))
-- The player can leave a flight at any time. Only the server awards stars.
local Shared=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local Lighting=game:GetService("Lighting")
local Input=game:GetService("UserInputService")
local P=require(Shared.Protocol)
local display=require(Shared.DisplayNames)
local art=require(Shared.Sculpture)
local dock=require(Shared.GardenDock)
local U,D,C=UDim2.fromOffset,UDim2.new,Color3.fromHex

return function(gui,ui,fx,send,open,box,txt,outline,anchor,stroke,new)
	local self={}
	local sky=new("ScreenGui",gui.Parent,{Name="StarfallSky",DisplayOrder=gui.DisplayOrder-3,
		ScreenInsets=Enum.ScreenInsets.None,ResetOnSpawn=false,Enabled=false,ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
	local tint=box(sky,"Dusk",0,0,1,1,"FFFFFF")
	tint.Size=D(1,0,.62,0)
	local k=NumberSequenceKeypoint.new
	new("UIGradient",tint,{Rotation=90,Color=ColorSequence.new(C("18093E"),C("9A55FF")),
		Transparency=NumberSequence.new({k(0,.1),k(.38,.51),k(.85,.98),k(1,1)})})
	local dusk=new("ColorCorrectionEffect",Lighting,{Name="MeteorLight",Enabled=false,
		TintColor=C("F3E2FF"),Contrast=.035,Brightness=.05})
	local oldTime
	local function setSky(on)
		if sky.Enabled==on then return end
		sky.Enabled=on dusk.Enabled=on
		if on then
			oldTime=Lighting.ClockTime
			Lighting.ClockTime=17.85
		elseif oldTime and math.abs(Lighting.ClockTime-17.85)<.01 then
			Lighting.ClockTime=oldTime
		end
	end
	local function star(parent,x,y,d,color)
		local core=box(parent,"Star",0,0,d,d,color,1)
		core.AnchorPoint=Vector2.new(.5,.5) core.Position=D(x,0,y,0) core.Rotation=45
		for i=1,2 do
			local tip=box(core,"Beam",0,0,math.max(1,d*.2),d*2.7,color,2)
			tip.AnchorPoint=Vector2.new(.5,.5) tip.Position=D(.5,0,.5,0)
			tip.Rotation=45+90*i
		end
		return core
	end
	local random=Random.new(94)
	for i=1,46 do
		star(tint,random:NextNumber(),random:NextNumber(0,.48),random:NextInteger(1,4),i%4==0 and "FFE486" or "DCD5FF")
	end
	local tails={}
	for i=1,3 do
		local tail=box(tint,"Meteor",0,0,116+24*i,3,"FFFFFF",4)
		tail.Rotation=-29
		new("UIGradient",tail,{Color=ColorSequence.new(C("FFF5BD"),C("A969FF")),Transparency=NumberSequence.new(0,1)})
		star(tail,0,.5,5,"FFF5CA")
		tails[i]=tail
	end
	local badge=W.box(ui,"Starfall",0,6,304,52,"F1EBFF",16,true)
	local badgeScale=anchor(badge,.5,0)
	W.edge(badge,W.white,2.5)
	local emblem=W.box(badge,"Orbit",7,7,38,38,"D7C6FF",12)
	W.icon(emblem,18,4,4,30,30)
	local title=W.label(badge,"Label",53,1,145,23,"Starfall",W.ink,17,"left")
	local timer=W.label(badge,"Timer",201,1,92,23,"",W.ink,14,"right")
	local count=W.label(badge,"Points",53,22,241,20,"",W.soft,13,"left",true)
	local progress=W.bar(badge,"Track",53,43,238,4,"9B7DE9")
	badge.Activated:Connect(open)
	local preview=false
	function self.update(p)
		preview=p.studio and p.studio.preview or false
		local r=p.research
		local target
		for _,entry in p.rewards or {} do
			if entry.group=="Starfall" and not p.index[tostring(entry.id)] then target=entry break end
		end
		local goal=target and target.required or 190
		local label=target and display(target.name) or "All 19 collected"
		if target and r.farthest<target.zone then label..="    Z"..target.zone end
		count.Text=math.min(r.stars,goal).." / "..goal.."    "..label.."   ›"
		progress(r.stars/goal)
	end

	local catch=box(fx,"Comet",0,0,350,112,"080F18",4,true)
	local catchScale=anchor(catch,.5,.5)
	catch.ZIndex=23 catch.Visible=false
	style.card(catch,39,"E3ACFF","804BED")
	local lead=txt(catch,"Prompt",10,6,275,26,"Catch the comet",17,"FFFFFF",true)
	local pass=box(catch,"Pass",279,5,64,29,"FFFFFF",4,true)
	style.enamel(pass,"FF5E8B","D30037")
	style.lip(pass)
	outline(lead,2)
	outline(txt(pass,"Text",0,0,64,28,"PASS",13,"FFFFFF"),1.6)
	local track=box(catch,"Rail",28,59,294,6,"9E87DD",3)
	local ring=box(catch,"Window",0,0,54,33,"2F9A8B",17)
	ring.AnchorPoint=Vector2.new(.5,.5) ring.Position=U(175,62)
	stroke(ring,"6BFFDC",3)
	local comet=star(catch,0,.5,13,"FFDF71")
	local cue=outline(txt(catch,"Cue",6,80,338,27,"",15,"FFE6A5"),1.7)
	local rewards=new("ScrollingFrame",fx,{Name="Grants",AnchorPoint=Vector2.new(.5,0),
		Position=D(.5,0,.116,0),Size=U(336,56),BackgroundTransparency=1,Visible=false,
		BorderSizePixel=0,CanvasSize=U(0,0),ScrollBarThickness=4,ZIndex=9})
	local rewardScale=new("UIScale",rewards,{})
	local function layout()
		local v=gui.AbsoluteSize
		local compact=Input.PreferredInput==Enum.PreferredInput.Touch and v.X<660
		badgeScale.Scale=math.min(1.09,(v.X-18)/304,math.max(.73,v.Y/680))
		badge.Position=D(.5,0,0,compact and 69 or 6)

		-- Keep grants between the rarity heading and the product. On phones
		-- the award row must also clear both corner stamps.
		local y=math.max(.109*v.Y,if v.X<735 then math.min(59*math.max(.6,(v.X*.25-10)/104),59*math.max(.66,v.Y/570),76.7)+12 else 0)
		rewards.Position=D(.5,0,0,y)
		rewardScale.Scale=math.min(1.16,(v.X-22)/336,v.Y/556)
	end
	layout()
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	Input:GetPropertyChangedSignal("PreferredInput"):Connect(layout)
	local current,trial,asked,tapped,done,feedback,noticeUntil
	local function grants()
		for _,o in rewards:GetChildren() do if o~=rewardScale then o:Destroy() end end
		if not current then return end
		local wins=current.wins or {}
		local n=#wins
		if n==0 then return end
		local w=if n==1 then 262 else 162
		local width=if n==1 then 268 else 336
		rewards.Size=U(width,if n>2 then 69 else 56)
		rewards.CanvasSize=U(0,math.ceil(n/2)*55)
		rewards.CanvasPosition=Vector2.zero
		for i,m in wins do
			local card=box(rewards,"Prize"..m.id,3+((i-1)%2)*166,3+math.floor((i-1)/2)*55,w,49,"080F18",4)
			style.card(card,19)
			dock.preview(card,art(m,CFrame.new()),3,2,47,45,Vector3.new(.23,.18,1),2.3)
			outline(txt(card,"Type",52,1,w-57,17,"UNLOCKED",12,"FFFFFF",true),1.5)
			local caption=txt(card,"Name",52,19,w-57,24,display(m.title),17,"FFFFFF",true)
			caption.TextScaled=true new("UITextSizeConstraint",caption,{MaxTextSize=17})
		end
	end
	local function finish(label)
		done=true
		feedback=label
		noticeUntil=time()+.92
	end
	function self.reset()
		current,trial,asked,tapped,feedback=nil,nil,nil,nil,nil
		catch.Visible=false rewards.Visible=false
		for _,o in rewards:GetChildren() do if o~=rewardScale then o:Destroy() end end
	end
	function self.begin(data)
		self.reset()
		current=data done=not data.comet
		grants()
	end
	-- Start after the wind-up, or on the static result when the player skips the camera.
	function self.offer()
		local request=current
		if done or asked or not request then return end
		asked=time()
		task.delay(.14,function()
			if current==request and not done then send("OpenComet",request.comet) end
		end)
	end
	function self.pending() return current and not done end
	function self.receive(event,data)
		if not current or current.comet~=data.id then return end
		if event=="CometOpen" then
			if not done then trial=data end
		else
			current.points=data.points
			for _,reward in data.wins do table.insert(current.wins,reward) end
			if #data.wins>0 then grants() end
			finish(data.hit and "Caught!   +1 bonus star" or "Missed    Base reward kept")
		end
	end
	function self.tap()
		if not trial or done or tapped or not catch.Visible then return end
		tapped=time()
		send("CatchComet",trial.id)
	end
	catch.Activated:Connect(self.tap)
	pass.Activated:Connect(function()
		if trial and not done and not tapped then
			send("PassComet",trial.id)
			finish("Passed    Base reward kept")
		end
	end)
	-- A GUI using global Z order still needs the text above the input surface.
	if gui.ZIndexBehavior==Enum.ZIndexBehavior.Global then
		for _,o in catch:GetDescendants() do
			if o:IsA("GuiObject") then o.ZIndex=if o==comet then 26 elseif o==track or o==catch.Header or o:IsDescendantOf(catch.Header) then 24 else 25 end
		end
		rewards.ZIndex=1
	end
	local prevSecond
	local function tick(now)
		local on,seconds=P.starfall(now)
		local live=on or preview
		setSky(live)
		if math.floor(now)~=prevSecond then
			prevSecond=math.floor(now)
			title.Text=live and "Starfall    LIVE" or "Starfall"
			title.TextColor3=C(live and "6446AE" or W.ink)
			emblem.BackgroundColor3=C(live and "FFE49B" or "D7C6FF")
			local left=math.ceil(seconds)
			timer.Text=preview and "PREVIEW" or string.format("%s %d:%02d",on and "Ends" or "In",math.floor(left/60),left%60)
		end
		local still=motionSettings.limited()
		if live then
			-- Keep the passing comets, without tinting every rarity purple.
			tint.BackgroundTransparency=if fx.Visible and fx:GetAttribute("Showcase") then .79 else 0
			for i,trail in tails do
				local q=(now/(4.8+i*.96)+i*.38)%1
				trail.Visible=not still and q<.55
				if trail.Visible then trail.Position=D(1.09-q*2.35,0,.05+(i-1)*.063+q*.5,0) end
			end
		end
		if not current then return end
		rewards.Visible=fx.Choices.Visible and #current.wins>0
		if not trial then
			if asked and time()-asked>3 then done=true end
			return
		end
		if not done and (now>trial.center+trial.width+.23 and not tapped or tapped and time()-tapped>2) then
			finish("Base reward kept")
		end
		catch.Visible=not done or feedback and time()<noticeUntil or false
		local size=gui.AbsoluteSize
		local side=fx.Choices.Visible and size.X>=620 and size.X>=size.Y*.98
		local cover=fx.Title.Text=="" or (not side and catch.Visible)
		fx.Title.Visible=not cover fx.Rate.Visible=not cover fx.New.Visible=not cover
		if not catch.Visible then return end
		if side then
			catchScale.Scale=math.min(1.15,.315*size.X/350,.33*size.Y/112)
			catch.Position=D(.177,0,.49,0)
		else
			catchScale.Scale=math.min(1.2,(size.X-18)/350,size.Y/585)
			catch.Position=D(.5,0,fx.Choices.Visible and .735 or .7,0)
		end
		local offset=now-trial.center
		local ready=math.abs(offset)<=trial.width
		local label=Input.PreferredInput==Enum.PreferredInput.Touch and "TAP" or "TAP OR PRESS F"
		pass.Visible=not done and not tapped
		track.Visible=not still and not done
		ring.Visible=track.Visible comet.Visible=track.Visible
		lead.Text=if done then "STARFALL" elseif tapped then "Checking…" else "Catch the comet   +1"
		ring.Size=U(2*trial.width*108,34)
		ring.BackgroundColor3=C(ready and "58FFB3" or "217365")
		comet.Position=U(175+math.clamp(offset*108,-147,147),62)
		cue.Position=U(6,(still or done) and 42 or 80)
		cue.Size=U(338,(still or done) and 48 or 27)
		cue.TextSize=(still or done) and 19 or 15
		cue.TextColor3=C(ready and "79FFCC" or "FFEAAC")
		cue.Text=feedback or (tapped and "…" or ready and (label.."  NOW!") or
			still and "Wait for NOW" or "Tap when the star enters the ring")
	end
	local connection=Run.RenderStepped:Connect(function() tick(workspace:GetServerTimeNow()) end)
	gui.Destroying:Connect(function()
		connection:Disconnect()
		setSky(false) dusk:Destroy() sky:Destroy()
	end)
	return self
end
