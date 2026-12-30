local display=require(script.Parent.DisplayNames)
local shared=game:GetService("ReplicatedStorage")
local tween=game:GetService("TweenService")
local sculpture=require(shared.Sculpture)
local fmt=require(shared.Protocol).compact
local V,F,C,U,P=Vector3.new,CFrame.new,Color3.fromHex,UDim2.fromOffset,UDim2.new
local W=require(script.Parent.ClubWidgets)
local Dock={}
function Dock.preview(parent,model,x,y,w,h,direction,zoom)
	local view=Instance.new("ViewportFrame")
	view.Size=U(w,h) view.Position=U(x,y) view.BackgroundTransparency=1
	view.Ambient=C("C4C2CD") view.LightColor=C("FFF7E4") view.LightDirection=V(-.7,-1,-.7)
	local cam=Instance.new("Camera") cam.FieldOfView=28 cam.Parent=view
	model.Parent=view
	local cf,size=model:GetBoundingBox()
	local tier=model:GetAttribute("Rarity")
	if tier then
		-- Use a shallower range than in the garden, so a Common is still
		-- readable in a 48 px slot. Other previews (PC, pets, zones) are unchanged.
		zoom*=1.22-.018*tier-(model:GetAttribute("Giant") and .04 or 0)
	end
	cam.CFrame=CFrame.lookAt(cf.Position+direction.Unit*math.max(size.Y,size.X*h/w,size.Z)*zoom,cf.Position)
	view.CurrentCamera=cam view.Parent=parent
end
function Dock.start(ui,choose,open)
	local strip=W.box(ui,"Hotbar",0,0,1,76)
	strip.AnchorPoint=Vector2.new(.5,1)
	strip.Position=P(.5,0,1,-9)
	local size=W.new("UIScale",strip,{})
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
			local b=W.box(strip,"Slot"..i,84*(i-1),0,76,76,W.white,16,true)
			W.edge(b,W.white,2.4)
			local rim=W.box(b,"Rim",1,1,74,74,nil,15)
			W.edge(rim,"C0D4EB",1.3)
			b.BackgroundColor3=Color3.fromHSV(row.hue/360,.13,1)
			Dock.preview(b,sculpture(row,F()),4,1,68,54,V(-.18,.12,1),2.28)
			W.label(b,"Number",1,1,17,17,tostring(i),W.soft,13)
			local rate=W.box(b,"Rate",0,-23,76,20,"DCF8EA",9)
			W.label(rate,"Text",2,0,72,20,"$"..fmt(row.rate).."/s",W.mint,14)
			W.label(b,"NameTag",4,52,68,21,display(row.title),W.ink,14)
			b.Activated:Connect(function() choose(row) end)
		end
		if info.stored>5 then
			local b=W.button(strip,"All",420,6,64,64,"+"..(info.stored-5),"blue",open,18)
			W.edge(b,W.white,2.4)
		end
	end
	function dock.select(uid)
		for i,row in rows do
			local r=strip["Slot"..i].Rim.Edge
			r.Color=C(row.uid==uid and W.ink or "C0D4EB")
			r.Thickness=row.uid==uid and 3 or 1.3
		end
	end
	function dock.pop()
		local slot=strip:FindFirstChild("Slot1")
		if not slot then return end
		local rim=slot.Rim.Edge
		local color=rim.Color
		rim.Color=C("FFBF42") rim.Thickness=5
		slot.Position=U(0,-35)
		tween:Create(slot,TweenInfo.new(.56,Enum.EasingStyle.Bounce),{Position=U(0,0)}):Play()
		tween:Create(rim,TweenInfo.new(1.7),{Thickness=1.3,Color=color}):Play()
	end
	strip.Visible=false
	return dock
end
return Dock
