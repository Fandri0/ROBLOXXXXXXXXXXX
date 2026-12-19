local display=require(script.Parent.DisplayNames)
local models={{["id"]=1,["name"]="Импульс",["rarity"]="Обычный",["rarityId"]=1,["source"]="Бросок",["seasonal"]=false,["shape"]="Дуги",["hue"]=197,["income"]=2,["zone"]=1,["weight"]=6500,["rank"]=1,["rates10"]={20,30,60,100,200}},
{["id"]=2,["name"]="Отлив",["rarity"]="Обычный",["rarityId"]=1,["source"]="Бросок",["seasonal"]=false,["shape"]="Кольцо",["hue"]=182,["income"]=4,["zone"]=2,["weight"]=6500,["rank"]=1,["rates10"]={40,60,120,200,400}},
{["id"]=11,["name"]="Каскад",["rarity"]="Необычный",["rarityId"]=2,["source"]="Бросок",["seasonal"]=false,["shape"]="Пластины",["hue"]=140,["income"]=4,["zone"]=1,["weight"]=2600,["rank"]=2,["rates10"]={40,60,120,200,400}},
{["id"]=12,["name"]="Прелом",["rarity"]="Необычный",["rarityId"]=2,["source"]="Бросок",["seasonal"]=false,["shape"]="Двойная призма",["hue"]=190,["income"]=8,["zone"]=2,["weight"]=2600,["rank"]=2,["rates10"]={80,120,240,400,800}},
{["id"]=13,["name"]="Сдвиг",["rarity"]="Необычный",["rarityId"]=2,["source"]="Бросок",["seasonal"]=false,["shape"]="Срезы",["hue"]=326,["income"]=12,["zone"]=3,["weight"]=650000,["rank"]=1,["rates10"]={120,180,360,600,1200}},
{["id"]=21,["name"]="Квенсар",["rarity"]="Редкий",["rarityId"]=3,["source"]="Бросок",["seasonal"]=false,["shape"]="Рамки",["hue"]=270,["income"]=10,["zone"]=1,["weight"]=790,["rank"]=3,["rates10"]={100,150,300,500,1000}},
{["id"]=22,["name"]="Мистраль",["rarity"]="Редкий",["rarityId"]=3,["source"]="Бросок",["seasonal"]=false,["shape"]="Спираль",["hue"]=23,["income"]=20,["zone"]=2,["weight"]=790,["rank"]=3,["rates10"]={200,300,600,1000,2000}},
{["id"]=23,["name"]="Сунар",["rarity"]="Редкий",["rarityId"]=3,["source"]="Бросок",["seasonal"]=false,["shape"]="Эквалайзер",["hue"]=345,["income"]=26,["zone"]=3,["weight"]=260000,["rank"]=2,["rates10"]={260,390,780,1300,2600}},
{["id"]=30,["name"]="Клодис",["rarity"]="Эпический",["rarityId"]=4,["source"]="Бросок",["seasonal"]=false,["shape"]="Солнце",["hue"]=24,["income"]=40,["zone"]=1,["weight"]=100,["rank"]=4,["rates10"]={400,600,1200,2000,4000}},
{["id"]=31,["name"]="Миджар",["rarity"]="Эпический",["rarityId"]=4,["source"]="Бросок",["seasonal"]=false,["shape"]="Веер",["hue"]=293,["income"]=64,["zone"]=3,["weight"]=79000,["rank"]=3,["rates10"]={640,960,1920,3200,6400}},
{["id"]=39,["name"]="Джиплекс",["rarity"]="Легендарный",["rarityId"]=5,["source"]="Бросок",["seasonal"]=false,["shape"]="Узел",["hue"]=154,["income"]=80,["zone"]=1,["weight"]=10,["rank"]=5,["rates10"]={800,1200,2400,4000,8000}},
{["id"]=40,["name"]="Сорайз",["rarity"]="Легендарный",["rarityId"]=5,["source"]="Бросок",["seasonal"]=false,["shape"]="Рамки",["hue"]=202,["income"]=72,["zone"]=2,["weight"]=100,["rank"]=4,["rates10"]={720,1080,2160,3600,7200}},
{["id"]=41,["name"]="Джеминар",["rarity"]="Легендарный",["rarityId"]=5,["source"]="Бросок",["seasonal"]=false,["shape"]="Двойная звезда",["hue"]=242,["income"]=128,["zone"]=3,["weight"]=10999,["rank"]=4,["rates10"]={1280,1920,3840,6400,12800}},
{["id"]=47,["name"]="Дипсинк",["rarity"]="Мифический",["rarityId"]=6,["source"]="Бросок",["seasonal"]=false,["shape"]="Волна",["hue"]=227,["income"]=120,["zone"]=2,["weight"]=10,["rank"]=5,["rates10"]={1200,1800,3600,6000,12000}},
{["id"]=100,["name"]="Грокот",["rarity"]="Секретный",["rarityId"]=12,["source"]="Бросок",["seasonal"]=false,["shape"]="Разлом",["hue"]=265,["income"]=48000,["zone"]=3,["weight"]=1,["rank"]=5,["rates10"]={480000,720000,1440000,2400000,4800000}}}
local art=require(script.Parent.Sculpture)
local dock=require(script.Parent.GardenDock)
local C=Color3.fromHex
return function(sheet,box,txt,outline,stroke,new,button,close,send)
	local blur=new("BlurEffect",workspace.CurrentCamera,{Name="MenuFocus",Size=0})
	local top=box(sheet,"Header",0,0,426,49,"FFFFFF",2)
	stroke(top,"120D18",2)
	local grad=new("UIGradient",top,{Rotation=90})
	local body=box(sheet,"Catalog",5,55,416,272)
	local scroll=new("ScrollingFrame",body,{Name="Pages",Size=UDim2.fromOffset(416,270),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=5,CanvasSize=UDim2.fromOffset(0,466)})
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
	local last
	buy.Activated:Connect(function() if last and last.price then send("Buy",last.revision) end end)
	local function pages(p)
		scroll:ClearAllChildren()
		local seen={}
		for _,row in p.rows do seen[row.id]=row end
		local count=0
		for i,m in models do
			local owned=seen[m.id]
			if owned then count+=1 end
			local block=box(scroll,"Entry"..i,3+102*((i-1)%4),5+115*math.floor((i-1)/4),95,108,owned and "236AB9" or "202733",4)
			stroke(block,"070813",2)
			local label=outline(txt(block,"Zone",0,1,95,18,"Zone "..m.zone,12,"92ECFF"))
			if owned then
				dock.preview(block,art(owned,CFrame.new()),4,18,87,65,Vector3.new(.2,.13,1),2.25)
			else
				outline(txt(block,"Lock",0,17,95,65,"?",41,"65728A"),3)
			end
			local t=outline(txt(block,"Title",3,79,89,25,owned and display(m.name) or "Locked",14,owned and "FFFFFF" or "A4A7B0"))
			t.TextScaled=true new("UITextSizeConstraint",t,{MaxTextSize=14})
		end
		title.Text="Index   "..count.." / "..#models
	end
	local function show(i,p)
		last=p
		body.Visible=i==5 shop.Visible=i==6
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
