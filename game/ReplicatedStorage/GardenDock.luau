local display=require(script.Parent.DisplayNames)
local shared=game:GetService("ReplicatedStorage")
local tween=game:GetService("TweenService")
local sculpture=require(shared.Sculpture)
local fmt=require(shared.Protocol).compact
local V,F,C,U,P=Vector3.new,CFrame.new,Color3.fromHex,UDim2.fromOffset,UDim2.new
local Dock={}
function Dock.preview(parent,model,x,y,w,h,direction,zoom)
	local view=Instance.new("ViewportFrame")
	view.Size=U(w,h) view.Position=U(x,y) view.BackgroundTransparency=1
	view.Ambient=C("C4C2CD") view.LightColor=C("FFF7E4") view.LightDirection=V(-.7,-1,-.7)
	local cam=Instance.new("Camera") cam.FieldOfView=28 cam.Parent=view
	model.Parent=view
	local cf,size=model:GetBoundingBox()
	cam.CFrame=CFrame.lookAt(cf.Position+direction.Unit*math.max(size.Y,size.X*h/w,size.Z)*zoom,cf.Position)
	view.CurrentCamera=cam view.Parent=parent
end
function Dock.start(ui,buttons,box,txt,outline,stroke,new,choose,open)
	
	for i,b in buttons do
		local under=box(b,"Inset",2,2,76,73,nil,4)
		stroke(under,"FFFFFF",1.6) under.UIStroke.Transparency=.35
		box(b,"Lip",2,75,76,4,"0D1030",3).BackgroundTransparency=.6
		
		outline(txt(b,"Label",-2,53,84,24,"",20,"FFFFFF"),2.1)
		local scale=new("UIScale",b,{Scale=1})
		b.MouseEnter:Connect(function() tween:Create(scale,TweenInfo.new(.13),{Scale=1.04}):Play() end)
		b.MouseLeave:Connect(function() tween:Create(scale,TweenInfo.new(.12),{Scale=1}):Play() end)
	end
	local strip=box(ui,"Hotbar",0,0,1,76)
	strip.AnchorPoint=Vector2.new(.5,1)
	strip.Position=P(.5,0,1,-9)
	local size=new("UIScale",strip,{})
	local rows={}
	local signature=""
	local dock={rows=rows,strip=strip}
	function dock.layout(v)
		size.Scale=math.min(1.44,(v.X-18)/math.max(1,strip.Size.X.Offset),math.max(.64,v.Y/755))
		if v.X<510 then size.Scale=math.min(.82,(v.X-16)/strip.Size.X.Offset) end
		return strip.Visible and 76*size.Scale+10 or 0
	end
	function dock.refresh(info)
		local nextRows={}
		local key=tostring(info.stored).."/"..#info.rows
		for i=#info.rows,1,-1 do
			local row=info.rows[i]
			if not info.positions[tostring(row.uid)] then
				table.insert(nextRows,row)
				key..="."..row.uid
				if #nextRows>=5 then break end
			end
		end
		if signature==key then return end
		signature=key
		table.clear(rows)
		for _,b in strip:GetChildren() do if b:IsA("GuiObject") then b:Destroy() end end
		strip.Visible=#nextRows>0
		strip.Size=U(math.max(1,#nextRows*84+(info.stored>5 and 72 or 0)-8),76)
		for i,row in nextRows do
			rows[i]=row
			local b=box(strip,"Slot"..i,84*(i-1),0,76,76,"FFFFFF",3,true)
			stroke(b,"0E0E12",3)
			local accent=Color3.fromHSV(row.hue/360,.64,1)
			new("UIGradient",b,{Color=ColorSequence.new(accent:Lerp(C("151018"),.81),C("2F2836")),Rotation=85})
			local rim=box(b,"Rim",3,3,70,70,nil,1)
			stroke(rim,"848490",1.3)
			Dock.preview(b,sculpture(row,F()),3,0,70,58,V(-.18,.12,1),2.28)
			outline(txt(b,"Number",2,1,17,17,tostring(i),14,"FFFFFF"),1.8)
			outline(txt(b,"Rate",-4,-23,84,21,"$"..fmt(row.rate10/10).."/s",15,"A3FF72"),2.5)
			local title=outline(txt(b,"NameTag",3,52,70,21,display(row.title),12,"FFFFFF"),1.8)
			title.TextScaled=true title.TextWrapped=true
			new("UITextSizeConstraint",title,{MaxTextSize=12})
			b.Activated:Connect(function() choose(row) end)
		end
		if info.stored>5 then
			local b=box(strip,"All",420,6,64,64,"233670",10,true)
			stroke(b,"081334",3)
			outline(txt(b,"More",0,0,64,64,"+"..(info.stored-5),18,"FFFFFF"))
			b.Activated:Connect(open)
		end
	end
	function dock.select(uid)
		for i,row in rows do local r=strip['Slot'..i].Rim.UIStroke r.Color=C(row.uid==uid and '9AFF30' or '848490') r.Thickness=row.uid==uid and 3 or 1.3 end
	end
	function dock.pop()
		local slot=strip:FindFirstChild("Slot1")
		if not slot then return end
		local rim=slot.Rim.UIStroke
		local color=rim.Color
		rim.Color=C("FFF370") rim.Thickness=5
		slot.Position=U(0,-35)
		tween:Create(slot,TweenInfo.new(.56,Enum.EasingStyle.Bounce),{Position=U(0,0)}):Play()
		tween:Create(rim,TweenInfo.new(1.7),{Thickness=2,Color=color}):Play()
	end
	strip.Visible=false
	return dock
end
return Dock
