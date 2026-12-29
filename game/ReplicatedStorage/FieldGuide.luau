local display=require(script.Parent.DisplayNames)
local foley=require(script.Parent.GardenSFX)
local art=require(script.Parent.Sculpture)
local dock=require(script.Parent.GardenDock)
local C=Color3.fromHex
return function(sheet,box,txt,outline,stroke,new,button,close,send)
	local blur=new("BlurEffect",workspace.CurrentCamera,{Name="MenuFocus",Size=0})
	local top=box(sheet,"Header",0,0,426,49,"FFFFFF",2)
	stroke(top,"120D18",2)
	local grad=new("UIGradient",top,{Rotation=90})
	local body=box(sheet,"Catalog",5,55,416,272)
	local scroll=new("ScrollingFrame",body,{Name="Pages",Position=UDim2.fromOffset(0,25),Size=UDim2.fromOffset(416,245),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=5,CanvasSize=UDim2.fromOffset(0,0)})
	local shop=box(sheet,"Store",7,56,412,270)
	local emblem=box(sheet,"Emblem",-6,-3,55,55,"FFFFFF",3)
	stroke(emblem,"110E20",2)
	local icon=require(script.Parent.InterfaceArt)
	local title=outline(txt(sheet,"WindowName",60,2,312,44,"",23,"FFFFFF",true),3)
	local capacity=outline(txt(shop,"Capacity",0,5,412,37,"Garden Slots",23,"FFFFFF"),2)
	local extra=outline(txt(shop,"Price",0,39,412,30,"",19,"D0FF8C"))
	local buy=button(shop,"Expand",42,80,328,49,"","E1FF4E","31C700")
	local gear=button(shop,"PC",8,190,190,51,"My PC","8DE7FF","2576ED")
	local card=button(shop,"Card",214,190,190,51,"GPU","FFDB58","FF8519")
	outline(txt(shop,"Equipment",0,141,412,40,"Equipment",19,"FFFFFF"))
	local function setting(name,x,width,caption,topColor,bottomColor)
		local control=button(sheet,name,x,7,width,34,caption,topColor,bottomColor)
		control.Visible=false
		control.ZIndex=4
		control.Caption.TextSize=15
		control.Caption.ZIndex=5
		return control
	end
	local musicButton=setting("Music",166,105,"Music On","49DDCF","12869D")
	local sfxButton=setting("SFX",279,92,foley.enabled() and "SFX On" or "SFX Off","65CCFF","3078D5")
	sfxButton.Activated:Connect(function()
		sfxButton.Caption.Text=if foley.toggle() then "SFX On" else "SFX Off"
	end)
	local function layoutAudio()
		musicButton.Visible=shop.Visible and musicButton:GetAttribute("Available")==true
	end
	musicButton:GetAttributeChangedSignal("Available"):Connect(layoutAudio)
	local last
	buy.Activated:Connect(function() if last and last.price then send("Buy",last.revision) end end)
	local colors={"B3C8ED","FFCB35","5DE8FF","44FC9D","FF72D7","FF965A"}
	local labels={"Basic","Gold","Diamond","Emerald","Rainbow","Giant"}
	local widths={56,50,79,77,82,59}
	local offset=3
	for i,label in labels do
		outline(txt(body,"Key"..i,offset,0,widths[i],22,label,13,colors[i]),1.5)
		offset+=widths[i]
	end
	local function pages(p)
		scroll:ClearAllChildren()
		local models=p.catalog
		scroll.CanvasSize=UDim2.fromOffset(0,math.ceil(#models/4)*133+6)
		local count,styles=0,0
		for i,m in models do
			local mask=p.index[tostring(m.id)] or 0
			local owned=mask~=0
			if owned then count+=1 end
			local block=box(scroll,"Entry"..i,3+102*((i-1)%4),5+133*math.floor((i-1)/4),95,126,owned and "236AB9" or "202733",5,true)
			stroke(block,"070813",2)
			local label=outline(txt(block,"Zone",0,1,95,18,"Zone "..m.zone,12,"92ECFF"))
			local found={}
			for k=1,6 do
				local known=bit32.btest(mask,2^(k-1))
				local mark=box(block,"Mark"..k,5+(k-1)*14,106,k==6 and 16 or 11,14,known and colors[k] or "0C1C35",3)
				if k==6 then
					txt(mark,"Giant",0,0,16,14,"XL",10,known and "2B192B" or "668197")
				elseif known then
					styles+=1 table.insert(found,k)
				end
			end
			if owned then
				local selected=#found
				local function preview()
					local skin=found[selected]
					local old=block:FindFirstChildOfClass("ViewportFrame")
					if old then old:Destroy() end
					local row={id=m.id,hue=m.hue,skin=skin}
					dock.preview(block,art(row,CFrame.new()),4,18,87,62,Vector3.new(.2,.13,1),2.25)
					label.Text="Z"..m.zone.."  ·  "..labels[skin] label.TextColor3=C(colors[skin])
				end
				preview()
				block.Activated:Connect(function() selected=selected%#found+1 preview() end)
			else
				outline(txt(block,"Lock",0,17,95,65,"?",41,"65728A"),3)
			end
			local t=outline(txt(block,"Title",3,79,89,25,owned and display(m.name) or "Locked",14,owned and "FFFFFF" or "A4A7B0"))
			t.TextScaled=true new("UITextSizeConstraint",t,{MaxTextSize=14})
		end
		title.Text="Index  "..count.."/"..#models.."    Skins  "..styles.."/"..(#models*5)
		title.TextScaled=true
		if not title:FindFirstChildOfClass('UITextSizeConstraint') then new('UITextSizeConstraint',title,{MaxTextSize=21}) end
	end
	local function show(i,p)
		last=p
		body.Visible=i==5 shop.Visible=i==6
		title.Size=UDim2.fromOffset(i==6 and 98 or 312,44)
		sfxButton.Visible=shop.Visible
		layoutAudio()
		blur.Size=10
		local id=({4,4,3,3,1,2})[i]
		local palette=({{"ACDEFF","1971E5"},{"FF5B9F","DA0036"},{"FFE994","FA8F22"},{"74ECFF","266BAA"}})[id]
		grad.Color=ColorSequence.new(C(palette[1]),C(palette[2]))
		emblem.BackgroundColor3=C(palette[2])
		for _,v in emblem:GetChildren() do if v:IsA("GuiObject") then v:Destroy() end end
		icon(emblem,({8,5,3,4,1,2})[i],0,0,55,55)
		title.Visible=i>=5
		if i==5 then pages(p)
		elseif i==6 then
			title.Text="Shop"
			capacity.Text="Garden Slots   "..p.used.." / "..p.slots
			extra.Text=p.price and p.slots.." → "..(p.slots+1).." slots" or "All slots unlocked"
			buy.Caption.Text=p.price and "+1 Slot    $"..require(script.Parent.Protocol).compact(p.price) or "Max"
		end
	end
	return show,gear,card,blur
end
