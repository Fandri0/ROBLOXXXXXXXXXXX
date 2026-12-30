-- Separate pages share one responsive frame and at most one animation loop.
local Run=game:GetService("RunService")
local player=game:GetService("Players").LocalPlayer
local W=require(script.Parent.ClubStyle)
local style=require(script.Parent.HUDStyle)
local P=require(script.Parent.Protocol)
local motion=require(script.Parent.MotionSettings)
local rewards=require(script.Parent.ClubRewards)
local pages={require(script.Parent.GardenWorkbench),require(script.Parent.CompanionBook),rewards.daily,require(script.Parent.CupBoard),rewards.titles}
local U,S=UDim2.fromOffset,UDim2.fromScale

return function(gui,ui,send,actions)
	local ctx={memory={},info=nil}
	local api={}
	local active,content,live,epoch=nil,nil,nil,0
	local lastTick,lastSend=0,0
	local dock=ui.Equipment
	-- Keep the launcher in the HUD's existing slot.
	local launch=W.box(dock,"Club",0,184,80,80,W.white,4,true)
	style.enamel(launch,"DAA4FF","7842D5",2.6)
	style.shine(launch)
	style.lip(launch)
	local inset=W.box(launch,"Inset",2,2,76,71)
	W.edge(inset,W.white,1,.25)
	W.emblem(launch,8,-5,64,64,"trophy")
	W.label(launch,"Label",0,53,80,23,"Club",W.ink,19)
	dock.Size=U(80,264)
	local function position()
		launch.Position=U(0,dock.Tab2.Position.Y.Offset+92)
	end
	position()
	dock.Tab2:GetPropertyChangedSignal("Position"):Connect(position)
	local dot=W.box(launch,"New",61,-5,24,24,"FF5778",15)
	W.edge(dot,W.border,2)
	local dotText=W.label(dot,"Count",0,0,24,24,"1",W.white,15)
	dot.Visible=false
	launch.Activated:Connect(function() actions.open(1) end)
	local visitor=W.card(ui,"Visiting",0,0,332,52)
	visitor.Visible=false
	visitor.AnchorPoint=Vector2.new(.5,1)
	local scale=W.new("UIScale",visitor,{})
	local host=W.label(visitor,"Host",11,3,124,23,"",W.ink,15,"left")
	W.label(visitor,"Hint",11,26,124,20,"Visiting garden",W.soft,13,"left")
	local like=W.button(visitor,"Heart",140,6,98,40,"♥ Like","rose",function()
		local v=ctx.info and ctx.info.club.visit
		if v and not v.liked then ctx.request("LikeGarden",{id=v.id}) end
	end,15)
	W.button(visitor,"Home",245,6,80,40,"Home","blue",function() send("Home") end,15)
	-- Only the shade extends beneath the phone notch.
	local layer=W.new("ScreenGui",gui.Parent,{Name="ClubBackdrop",DisplayOrder=gui.DisplayOrder-1,
		ScreenInsets=Enum.ScreenInsets.None,ResetOnSpawn=false,Enabled=false,ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
	local shade=W.box(layer,"Shade",0,0,1,1,"231538")
	shade.Size=S(1,1)
	shade.BackgroundTransparency=.68
	local overlay=W.box(gui,"Club",0,0,1,1)
	overlay.Visible=false
	overlay.Size=S(1,1)
	overlay.Active=true
	overlay.ZIndex=9
	local main=W.box(overlay,"Window",0,0,716,490,W.white,5)
	main.Position=S(.5,.5)
	main.AnchorPoint=Vector2.new(.5,.5)
	style.card(main,76,"D598FF","7333D8")
	local zoom=W.new("UIScale",main,{})
	local header=main.Header
	local trophy=W.emblem(header,-6,-5,86,86,"trophy")
	local heading=W.label(header,"Heading",90,0,158,76,"Club",W.ink,36,"left")
	local wallet=W.label(header,"Coins",0,0,185,76,"",W.ink,28,"right")
	local coin=W.icon(header,22,0,0,35,35)
	local function alignCoin()
		local side=coin.Size.X.Offset
		local x=wallet.Position.X.Offset+wallet.Size.X.Offset-wallet.TextBounds.X/zoom.Scale
		coin.Position=UDim2.new(0,x-side-7,.5,-side/2)
	end
	wallet:GetPropertyChangedSignal("TextBounds"):Connect(alignCoin)
	local exit=W.option(header,"Close",0,0,56,56,"rose",4)
	exit.UICorner.CornerRadius=UDim.new(0,4)
	W.label(exit,"Caption",0,0,56,56,"X",W.ink,36).Size=S(1,1)
	exit.Activated:Connect(actions.close)
	local tabs=W.box(main,"Tabs",0,0,680,54)
	local toast=W.card(main,"Status",0,0,1,43,"inset")
	toast.ZIndex=5
	toast.Visible=false
	local message=W.label(toast,"Message",9,0,1,43,"",W.white,19)
	message.Size=UDim2.new(1,-18,1,0)
	local buttons,signals={},{}
	local function indicator(b)
		local point=W.box(b,"Ready",0,0,13,13,"FF3565",7)
		point.AnchorPoint=Vector2.new(.5,.5)
		W.edge(point,W.border,2)
		point.Visible=false
		return point
	end
	function ctx.toast(text)
		if not overlay.Visible then actions.notice(text) return end
		epoch+=1
		local key=epoch
		message.Text=text
		toast.Visible=true
		task.delay(2.4,function() if epoch==key then toast.Visible=false end end)
	end
	function ctx.request(action,param)
		if not ctx.info or time()-lastSend<.16 then return end
		lastSend=time()
		param.revision=ctx.info.revision
		send(action,param)
	end
	function ctx.visit(id)
		if id==player.UserId then
			actions.close()
			send("Home")
		else
			ctx.request("VisitGarden",{id=id})
		end
	end
	function ctx.throw()
		actions.close()
		send("Launch")
	end
	ctx.shop=actions.shop
	local function attention(stamp)
		if not ctx.info then return end
		local data=ctx.info.club
		local count=0
		for _,q in data.daily do if q.ready and not q.done then count+=1 end end
		local trip=data.journal.trip
		local returned=trip~=nil and trip.ends<=stamp
		signals[3].Visible=count>0
		signals[2].Visible=returned
		local total=count+(returned and 1 or 0)
		dot.Visible=total>0
		dotText.Text=tostring(total)
	end
	local function refreshPage()
		local info=ctx.info
		if not info or not content or not active then return end
		wallet.Text="$"..P.compact(info.coins)
		content.update()
	end
	local function build(index)
		if not ctx.info then return end
		content=nil
		if ctx.body then ctx.body:Destroy() end
		active=index
		toast.Visible=false
		for i,b in buttons do
			W.tint(b,i==active and "blue" or "dim")
		end
		ctx.body=W.box(main,"Page",ctx.pad,ctx.top,ctx.w,ctx.h)
		content=pages[index](ctx)
		refreshPage()
	end
	for i,tab in {"Garden","Pets","Daily","Cup","Titles"} do
		local b=W.button(tabs,"Tab"..i,0,0,100,50,tab,"dim",function()
			if active~=i then build(i) end
		end,21)
		W.icon(b,({21,11,13,10,16})[i],0,0,36,36)
		buttons[i]=b
		signals[i]=indicator(b)
	end
	local function layout()
		local size=gui.AbsoluteSize
		local tall=size.X<size.Y*.9
		local compact=not tall and size.Y<445
		local changed=ctx.tall~=tall
		ctx.tall=tall
		ctx.w,ctx.h=if tall then 326 else 680,if tall then 548 else 318
		ctx.pad=tall and 12 or 16
		local headHeight=if compact then 62 elseif tall then 58 else 76
		local tabHeight=if compact then 46 elseif tall then 61 else 54
		local gap=tall and 6 or 10
		ctx.top=headHeight+ctx.pad
		local w=ctx.w+ctx.pad*2
		local h=ctx.top+ctx.h+ctx.pad+(compact and 0 or tabHeight+ctx.pad)
		main.Size=U(w,h)
		zoom.Scale=math.max(.02,math.min(1.16,(size.X-22)/w,(size.Y-18)/h))
		header.Size=U(w,headHeight)
		local side=headHeight-18
		local closeX=w-side-10
		W.place(exit,closeX,9,side,side)
		local badgeSize=headHeight+10
		W.place(trophy,-6,-5,badgeSize,badgeSize)
		heading.Visible=not compact
		W.place(heading,headHeight+12,0,tall and 88 or 158,headHeight)
		local walletWidth=if compact then 76 elseif tall then 94 else 215
		local walletHeight=compact and 26 or headHeight
		W.place(wallet,closeX-walletWidth-(compact and 12 or 18),(headHeight-walletHeight)/2,walletWidth,walletHeight)
		local coinSize=if compact then 23 elseif tall then 26 else 35
		coin.Size=U(coinSize,coinSize)
		alignCoin()
		-- Never mask the tabs or close control with a reward confirmation.
		if compact then
			W.place(toast,(w-416)/2,ctx.top,416,42)
		else
			W.place(toast,badgeSize,8,closeX-badgeSize-10,headHeight-16)
		end

		-- Short landscape screens put navigation directly in the header.
		local tabX=compact and 75 or ctx.pad
		local tabWidth=compact and (wallet.Position.X.Offset-coinSize-23-tabX) or ctx.w
		W.place(tabs,tabX,compact and 8 or h-ctx.pad-tabHeight,tabWidth,tabHeight)
		-- Give the longer word "Garden" room beside its icon on short screens.
		local baseWidth=(tabWidth-4*gap)/5
		local adjustments={16,-6,0,-12,2}
		local offset=0
		for i,b in buttons do
			local width=baseWidth+(compact and adjustments[i] or 0)
			W.place(b,offset,0,width,tabHeight)
			offset+=width+gap
			b.UIStroke.Thickness=tall and 2.2 or 3.2
			signals[i].Position=UDim2.new(1,-4,0,3)
			if tall then
				W.place(b.Symbol,(width-31)/2,3,31,31)
				W.place(b.Caption,3,35,width-6,18)
			else
				local iconSize=compact and 25 or 36
				local start=compact and 4 or 7
				local textHeight=compact and 17 or 26
				W.place(b.Symbol,start,(tabHeight-iconSize-3)/2,iconSize,iconSize)
				W.place(b.Caption,start+iconSize+2,(tabHeight-textHeight-3)/2,width-start-iconSize-8,textHeight)
			end
		end
		if active and changed then build(active)
		elseif ctx.body then ctx.body.Position=U(ctx.pad,ctx.top) end
		scale.Scale=math.max(.01,math.min(1.15,(size.X-26)/332,size.Y/408))
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	layout()

	function api.refresh(info)
		if not info or not info.club then return end
		ctx.info=info
		refreshPage()
		attention(workspace:GetServerTimeNow())
		local v=info.club.visit
		visitor.Visible=v~=nil
		if v then
			host.Text=v.name
			like.Caption.Text=v.liked and "♥ Liked" or "♥ Like"
			W.tint(like,v.liked and "dim" or "rose")
		end
	end
	function api.showVisit(available)
		local visiting=available and ctx.info and ctx.info.club.visit~=nil
		visitor.Visible=visiting==true
		if visiting then visitor.Position=ui.NextStep.Position end
		return visiting
	end
	function api.hide()
		overlay.Visible=false
		if layer.Parent then layer.Enabled=false end
		if live then live:Disconnect() live=nil end
		active=nil content=nil
		if ctx.body then ctx.body:Destroy() ctx.body=nil end
		ctx.memory={}
		toast.Visible=false
	end
	function api.open(info,page,pet)
		if not info or not info.club then return end
		api.hide()
		ctx.info=info
		ctx.memory.pet=pet
		overlay.Visible=true
		layer.Enabled=true
		layout()
		build(page or 1)
		local elapsed=0
		live=Run.Heartbeat:Connect(function(dt)
			elapsed+=dt
			if elapsed>=1/30 and content and content.animate then
				elapsed=0
				if not motion.limited() then content.animate(time()) end
			end
		end)
	end
	function api.announce(text)
		if text and text~="" then ctx.toast(text) end
	end
	-- Timers tick locally from the server clock. There is no polling remote.
	local timer=Run.Heartbeat:Connect(function()
		if time()<lastTick then return end
		lastTick=time()+.4
		local now=workspace:GetServerTimeNow()
		attention(now)
		if content and content.clock then content.clock(now) end
	end)
	overlay.Destroying:Connect(function() api.hide() timer:Disconnect() layer:Destroy() end)
	return api
end
