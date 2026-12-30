-- Client-only Studio view of the real collection. No inventory or server requests.
local Run=game:GetService("RunService")
local art=require(script.Parent.Sculpture)
local dimensions=require(script.Parent.ArtifactScale)
local palette=require(script.Parent.RevealPalette)
local display=require(script.Parent.DisplayNames)
local motion=require(script.Parent.MotionSettings)
local C,F,V=Color3.fromHex,CFrame.new,Vector3.new
local D,U=UDim2.fromScale,UDim2.fromOffset
local skins={"Basic","Gold","Diamond","Emerald","Rainbow"}
local samples={1,11,21,30,39,47,55,62,68,73,88,223}
local function make(class,parent,name,props)
	local o=Instance.new(class)
	o.Name=name
	for k,v in props do o[k]=v end
	o.Parent=parent
	return o
end
local function rect(parent,name,x,y,w,h,tint,alpha)
	return make("Frame",parent,name,{Position=D(x,y),Size=D(w,h),BackgroundColor3=tint,BackgroundTransparency=alpha or 0,BorderSizePixel=0})
end
local function label(root,value,x,y,w,h,size,color,left)
	local line=make("TextLabel",root,"Label",{Text=value,Font=Enum.Font.GothamBold,TextScaled=true,
		TextColor3=color,Position=D(x,y),Size=D(w,h),BackgroundTransparency=1,
		TextXAlignment=left and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center})
	make("UITextSizeConstraint",line,"Limit",{MaxTextSize=size})
	return line
end
local function action(root,name,title,x,y,w,h,tint,callback)
	local b=make("TextButton",root,name,{Text="",BackgroundColor3=tint,BorderSizePixel=0,Position=D(x,y),Size=D(w,h)})
	make("UICorner",b,"Curve",{CornerRadius=UDim.new(.21,0)})
	local text=label(b,title,.04,.12,.92,.76,18,C("F5FAFF"))
	b.Activated:Connect(callback)
	return text
end

return function(parent,info)
	if not Run:IsStudio() or not info then return end
	local playerGui=parent:FindFirstAncestorOfClass("PlayerGui")
	if playerGui:FindFirstChild("ArtifactGallery") then return end
	local pages={{name="Rarity scale",ids=samples}}
	local lookup={}
	for i,zone in info.course do pages[i+1]={name=display(zone.name),ids={}} end
	for _,m in info.catalog do
		lookup[m.id]=m
		table.insert(pages[m.zone+1].ids,m.id)
	end
	local firstExtra=#pages
	for _,group in {"Cipher","Crown","Reactor","Starfall"} do
		local page
		for _,m in info.rewards do
			if m.group~=group then continue end
			if not page or #page.ids==10 then
				page={name=group,ids={}}
				table.insert(pages,page)
			end
			lookup[m.id]=m
			table.insert(page.ids,m.id)
		end
	end
	local screen=make("ScreenGui",playerGui,"ArtifactGallery",{DisplayOrder=120,ScreenInsets=Enum.ScreenInsets.None,ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
	local bg=rect(screen,"Night",0,0,1,1,C("FFFFFF"))
	bg.Active=true
	make("UIGradient",bg,"Sky",{Rotation=75,Color=ColorSequence.new({
		ColorSequenceKeypoint.new(0,C("142842")),ColorSequenceKeypoint.new(.52,C("0B1028")),ColorSequenceKeypoint.new(1,C("211A44"))})})
	for i=1,130 do
		local star=rect(bg,"Star",(.618*i)%1,.13+.75*((i*i*.0314+i*.48)%1),0,0,C("95BEF8"),.55+.36*(i%4)/4)
		star.Size=U(i%5==1 and 2 or 1,i%5==1 and 2 or 1)
	end
	local panel=rect(bg,"Panel",.045,.04,.91,.92,C("FFFFFF"),1)
	local grid=rect(panel,"Models",0,.125,1,.76,C("FFFFFF"),1)
	local cyan=C("66FFE5")
	local white=C("F4F7FF")
	local pale=C("9CB2D6")
	local buttonColor=C("283758")
	for i=1,3 do
		local bar=rect(panel,"Bar",.005+.011*i,.07-.014*i,.008,.014*i,cyan)
		make("UICorner",bar,"Tip",{CornerRadius=UDim.new(.2,0)})
	end
	local brand=label(panel,"GROW AI",.058,.026,.172,.051,26,white,true)
	brand.Font=Enum.Font.GothamBlack
	local heading=label(panel,"",.25,.011,.50,.056,30,white)
	local sub=label(panel,"",.23,.075,.54,.028,15,pale)
	rect(panel,"Rule",0,.117,1,.0015,pale,.66)
	rect(panel,"Rule",0,.899,1,.0015,pale,.66)
	local page,index,skin,giant=1,nil,1,false
	local lastFrame,elapsed=0,0
	local update,items,backLabel,finishLabel,xlLabel
	local function advance(delta)
		if index then index=(index-1+delta)%#pages[page].ids+1
		else page=(page-1+delta)%#pages+1 end
		update()
	end
	action(panel,"Close","×",.915,.016,.083,.073,C("782F56"),function() screen:Destroy() end).Font=Enum.Font.GothamBlack
	backLabel=action(panel,"Overview","Scale",.003,.923,.185,.07,buttonColor,function()
		if index then index=nil else page=1 end
		update()
	end)
	finishLabel=action(panel,"Finish",skins[1],.203,.923,.239,.07,C("264482"),function()
		skin=skin%5+1 update()
	end)
	xlLabel=action(panel,"Giant","XL",.457,.923,.114,.07,buttonColor,function() giant=not giant update() end)
	action(panel,"Previous","‹",.67,.923,.107,.07,buttonColor,function() advance(-1) end)
	action(panel,"Next","Next  ›",.792,.923,.205,.07,C("126061"),function() advance(1) end)
	local function tile(m,i,n,cols,rows,baseline)
		local tier=dimensions.tier(m.id)
		local name=palette.name(tier)
		local tint=palette.make({row={},rarity=name}).tint
		local row=math.floor((i-1)/cols)
		local count=math.min(cols,n-row*cols)
		local x=((i-1)%cols+(cols-count)*.5)/cols
		local lift=if baseline and rows==2 then (row==0 and .09 or .018) else 0
		local cell=make("TextButton",grid,"Model"..i,{Position=D(x,row/rows-lift),Size=D(1/cols,1/rows),BackgroundTransparency=1,Text=""})
		local viewport=make("ViewportFrame",cell,"Display",{Position=D(.012,0),Size=D(.976,.756),BackgroundTransparency=1,
			Ambient=C("CBD5FD"),LightColor=C("FFEDC3"),LightDirection=V(-.5,-.83,-1)})
		local cam=make("Camera",viewport,"Lens",{FieldOfView=25})
		viewport.CurrentCamera=cam
		local model,step=art({id=m.id,hue=m.hue,skin=skin,giant=giant},CFrame.identity)
		local layout=dimensions.layout(m.id,giant)
		model.Parent=viewport
		local ratio=grid.AbsoluteSize.X/cols*.976/math.max(1,grid.AbsoluteSize.Y/rows*.756)
		local h=layout.height
		local w=layout.radius*h/3
		local scene=if baseline then math.max(9.92*(giant and 1.43 or 1),7.16/ratio) else math.max(h,w/ratio)
		local distance=if baseline then scene*2.32+math.min(scene,6.9)*.28 else scene*2.39+math.min(scene,6.9)*.35
		local y=if baseline then (scene-h)*.49 else 0
		cam.CFrame=CFrame.lookAt(V(0,y+.045*distance,distance),V(0,y,0))
		table.insert(items,{model=model,step=step,position=i})
		rect(cell,"Line",.31,.751,.38,.008,tint,.24)
		local caption=label(cell,display(m.name),.02,.782,.96,.095,index and 30 or 20,white)
		caption.Font=Enum.Font.GothamBlack
		local multiplier=h/2.4
		local desc=string.upper(name)..string.format("   ×%.2f",multiplier)
		label(cell,desc,.015,.887,.97,.061,index and 18 or 13,tint)
		cell.Activated:Connect(function()
			index=if index then nil else i
			update()
		end)
	end
	update=function()
		if not screen.Parent then return end
		local p=pages[page]
		local ids=if index then {p.ids[index]} else p.ids
		heading.Text=p.name
		sub.Text=if index then string.format("%02d   /   %02d",index,#p.ids)
			elseif page==1 then "12 TIERS    /    SAME SCALE"
			elseif page<=firstExtra then string.format("ZONE %02d    /    10 DISCOVERIES",page-1)
			else "SPECIAL COLLECTION"
		finishLabel.Text=skins[skin].."  ›"
		backLabel.Text=if index then "‹  All" else "Scale"
		xlLabel.TextColor3=if giant then cyan else pale
		xlLabel.Parent.BackgroundColor3=if giant then C("125863") else buttonColor
		local narrow=grid.AbsoluteSize.X<grid.AbsoluteSize.Y*.97
		local cols=if index then 1 elseif narrow then 3 elseif #ids==10 or #ids==9 then 5 elseif #ids==6 then 3 else 6
		local rows=math.ceil(#ids/cols)
		grid:ClearAllChildren()
		items={}
		for i,id in ids do tile(lookup[id],i,#ids,cols,rows,page==1 and not index) end
	end
	local connection=Run.Heartbeat:Connect(function(dt)
		lastFrame+=dt
		if lastFrame<.033 or motion.limited() or not items then return end
		elapsed+=lastFrame lastFrame=0
		for _,item in items do
			local angle=(if index then .57 else .19)*math.sin(elapsed*1.35+.3*item.position)
			item.model:PivotTo(CFrame.Angles(0,angle,0))
			item.step(elapsed)
		end
	end)
	grid:GetPropertyChangedSignal("AbsoluteSize"):Connect(update)
	local hidden=parent:GetPropertyChangedSignal("Visible"):Connect(function()
		if not parent.Visible then screen:Destroy() end
	end)
	screen.Destroying:Connect(function() connection:Disconnect() hidden:Disconnect() end)
	update()
end
