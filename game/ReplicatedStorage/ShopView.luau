-- The catalogue lives next to Inspect so that its scale never depends on the
-- size of the equipment window. Only visible rows mount the vector artwork.
local W=require(script.Parent.ClubWidgets)
local Art=require(script.Parent.ShopArt)
local compact=require(script.Parent.Protocol).compact
local display=require(script.Parent.DisplayNames)
local U,P,C=UDim2.fromOffset,UDim2.new,Color3.fromHex
local V=Vector2.new
local sections={"Packs","Passes","Boosts","Cash","Support"}
local themes={
	Packs={"D088FF","7504CE","Lucky throws"}, Passes={"FFEDAC","FF9C00","Permanent perks"},
	Boosts={"A5F1FF","197AE3","Limited time"}, Cash={"C9FF78","4DCA00","Fast cash"},
	Support={"FFA8BF","FF3364","Optional tips"},
}
local green={"B5FA79","60D720"}
local purple={"E2B7FF","9261EE"}
local pink={"FFABB8","DA397E"}
local colors={
	luck={"D1FF00","7BE600"},double={"FFE967","FF9F21"},vip={"F75BE4","9824BE"},
	xp={"FFA495","EE4444"},garden={"6FF0FF","278BFF"},rainbow={"rainbow"},auto={"73EEFB","3774EB"},
	potion=green,mega={"AE71FF","6515DC"},server={"FFCB58","FC8000"},throw1=purple,throw5=purple,throw20=purple,
	money={"FFEB66","FCA520"},training=pink,tip10=pink,tip50=pink,tip100=pink,
}
local fills={
	purchase={"F465EC","6E19BE"},toggle={"70FDD5","1176BD"},retry={"72D5FF","147AD1"},
	inactive={"7D7796","353149"},close={"FF75A5","E10929"},confirm={"BF6AFF","7807DA"},
	back={"FA5B94","B31643"},
}

local function percent(n)
	if n==0 then return "0%" end
	return string.format("%.6g%%",n*100)
end
local function scroll(parent,name,x,y,w,h)
	return W.new("ScrollingFrame",parent,{Name=name,Position=U(x,y),Size=U(w,h),BorderSizePixel=0,
		CanvasSize=U(0,0),BackgroundTransparency=1,ScrollBarThickness=8,ScrollBarImageColor3=C("E7AF98"),
		ScrollBarImageTransparency=.24,ScrollingDirection=Enum.ScrollingDirection.Y,ClipsDescendants=true})
end
local function paint(target,top,bottom,angle)
	return W.new("UIGradient",target,{Rotation=angle or 90,Color=ColorSequence.new(C(top),C(bottom))})
end
local function gloss(target)
	local k=NumberSequenceKeypoint.new
	local glass=W.box(target,"Shine",0,0,1,1,"FFFFFF",4)
	glass.Size=UDim2.fromScale(1,1)
	W.new("UIGradient",glass,{Rotation=61,Transparency=NumberSequence.new({
		k(0,.91),k(.344,.97),k(.345,.79),k(.35,.91),k(.385,.94),k(.387,1),k(.422,.87),k(.425,1),k(1,1)})})
end

return function(sheet,items,preview,actions)
	local gui=sheet.Parent
	local root=W.box(gui,"RobuxShop",0,0,1320,864,"080A0F",5)
	root.Visible=false root.Active=true root.BackgroundTransparency=.45
	root.AnchorPoint=V(.5,.5) root.Position=P(.5,0,.5,0)
	local zoom=W.new("UIScale",root,{Scale=1})
	local scale=1
	local function edge(o,color,size,alpha)
		return W.edge(o,color,math.max(.65,size*scale),alpha)
	end
	local function text(parent,name,x,y,w,h,value,size,shade,bold,align)
		local t=W.new("TextLabel",parent,{Name=name,BackgroundTransparency=1,Size=U(w,h),Position=U(x,y),
			Font=bold and Enum.Font.GothamBold or Enum.Font.GothamBlack,TextColor3=C(shade or "FFFFFF"),
			Text=value,TextScaled=true,TextXAlignment=align or Enum.TextXAlignment.Center})
		W.new("UITextSizeConstraint",t,{MaxTextSize=math.max(9,math.round(size*scale)),MinTextSize=6})
		local weight=math.max(1.7,size*(bold and .108 or .123))
		W.new("UIStroke",t,{Thickness=weight*scale,Color=C("0B0916")})
		return t
	end
	local function button(parent,name,x,y,w,h,label,kind,fn,size)
		local b=W.box(parent,name,x,y,w,h,"FFFFFF",7,true)
		local colorset=fills[kind]
		edge(b,"391148",5)
		local shade=paint(b,colorset[1],colorset[2],kind=="purchase" and 32 or 90)
		gloss(b)
		local rim=W.box(b,"Rim",2,2,w-4,h-4,nil,5)
		edge(rim,"FFFFFF",2,.33)
		W.box(b,"Lip",2,h-5,w-4,4,"270838",2).BackgroundTransparency=.56
		local cap=text(b,"Caption",6,1,w-12,h-5,label,size or 29)
		b.Activated:Connect(fn)
		return b,cap,shade
	end
	local paper,body,list,nav,header,modal,toast
	local width,height,viewport,narrow,canvas
	local mounted,anchors,tabs,labels={},{},{},{}
	local active="Passes"
	local selected,expanded,expandedOffset
	local detail,info,scrollTo
	local ui={}
	local function updateCard(item)
		local v=item.view
		if not v then return end
		local cost=item.kind=="purchase" and tostring(item.price)
		local key=item.offer.key
		local cap=v.caption
		local label=cost or item.text or "Loading…"
		if v.last~=label or v.kind~=item.kind then
			v.last=label v.kind=item.kind
			cap.Text=label
			v.buy.Interactable=item.clickable==true
			local palette=fills[item.kind] or fills.inactive
			v.gradient.Color=ColorSequence.new(C(palette[1]),C(palette[2]))
			local w=v.buy.Size.X.Offset
			if cost then
				local numWidth=math.min(w-66,#cost*26+6)
				local x=(w-numWidth-49)/2
				v.coin.Position=U(x,8)
				W.place(cap,x+51,1,numWidth,62)
			else W.place(cap,6,2,w-12,59) end
			v.coin.Visible=cost~=nil
		end
		v.buy.Interactable=item.clickable==true
		if v.value then v.value.Text=item.amount or "—" end
		if v.best then v.best.Visible=item.bestValue==true end
		if item.offer.key=="auto" and item.kind=="toggle" then
			v.desc.Text="Owned   •   "..(item.text=="Turn off" and "On" or "Off")
		else v.desc.Text=item.offer.detail end
		local badge=item.status
		v.badge.Visible=badge~=nil
		if badge then v.badge.Caption.Text=badge end
	end
	local function card(item)
		local o=item.offer
		local w=item.w
		local row=W.box(list,o.key,item.x,item.y,w,386,"181720",15)
		edge(row,"09080E",5.5)
		edge(W.box(row,"Rim",4,4,w-8,378,nil,12),"575569",2,.56)
		local image=W.box(row,"Art",12,12,w-24,158,"FFFFFF",10)
		local tint=colors[o.key] or {"8FE57A","2E9C45"}
		Art.burst(image,tint[1],tint[2])
		edge(W.box(image,"Shine",2,2,w-28,154,nil,9),"FFFFFF",3,.27)
		local size=if o.section=="Cash" then 155 elseif o.key=="vip" then 139 else 131
		Art.icon(image,o.key,(w-24-size)/2,(158-size)/2,size)
		text(row,"Title",10,176,w-20,43,o.name,narrow and 30 or 27)
		local v={row=row}
		item.view=v
		if o.section=="Cash" then
			v.value=text(row,"Amount",9,215,w-18,43,"",29,"9CFF00")
			v.desc=text(row,"Detail",9,259,w-18,30,o.detail,18,"E6E0F2",true)
		else
			v.desc=text(row,"Detail",11,221,w-22,56,o.detail,narrow and 23 or 19,"E2DDEC",true)
			v.desc.TextWrapped=true
		end
		v.badge=W.box(image,"Status",5,6,150,33,"201137",9)
		edge(v.badge,"FFF3BB",2)
		text(v.badge,"Caption",3,1,144,31,"",20,"FFED8F")
		if o.key=="huge" then
			local best=W.box(row,"BestValue",w-144,-6,148,42,"FFFFFF",7)
			best.Rotation=9 edge(best,"5D2903",4)
			paint(best,"FFF382","FF970D")
			text(best,"Text",4,1,140,40,"BEST VALUE",18)
			v.best=best
		end
		local pad=item.isPass and 18 or 23
		local buyWidth=w-2*pad-(item.isPass and 92 or 0)
		v.buy,v.caption,v.gradient=button(row,"Action",pad,296,buyWidth,69,"","purchase",function()
			actions.choose(item,false)
		end,39)
		v.coin=Art.icon(v.buy,"robux",0,8,50)
		if item.isPass then
			button(row,"Details",w-pad-81,296,81,69,"Details","confirm",function() actions.choose(item,true) end,19)
		end
		updateCard(item)
	end
	local function clearCards()
		for item in mounted do
			item.view.row:Destroy()
			item.view=nil
		end
		table.clear(mounted)
	end
	local function onScroll()
		if not root.Visible or not body.Visible or not list or viewport==0 then return end
		local unit=list.AbsoluteSize.Y/viewport
		if unit<=0 then return end
		local offset=list.CanvasPosition.Y/unit
		local section="Packs"
		for _,name in sections do
			if anchors[name]<=offset+viewport*.27 then section=name end
		end
		if offset+viewport>=canvas-3 then section="Support" end
		active=section
		for name,t in tabs do
			local on=section==name or (section=="Support" and name=="Cash")
			t.dim.Visible=not on
			t.stroke.Color=C(on and "FFFFFF" or "0C071A")
		end
		for _,item in items do
			local inside=not item.hidden and item.y+386>offset-14 and item.y<offset+viewport+14
			if inside and not mounted[item] then
				mounted[item]=true
				card(item)
				actions.visible(item)
			elseif not inside and mounted[item] then
				item.view.row:Destroy()
				item.view=nil mounted[item]=nil
			end
		end
		for name,label in labels do
			local inside=anchors[name]+90>offset and anchors[name]<offset+viewport
			if inside and not label.image then label.image=Art.icon(label.node,name,2,6,76)
			elseif not inside and label.image then label.image:Destroy() label.image=nil end
		end
	end
	scrollTo=function(name)
		if not body or not body.Visible or not anchors[name] then return end
		local unit=list.AbsoluteSize.Y/viewport
		if unit<=0 then return end
		local offset=anchors[name]
		-- Start on the pass cards themselves, like the other shop shortcuts.
		if name=="Passes" and not labels[name].restricted then offset+=90 end
		list.CanvasPosition=V(0,math.clamp(offset,0,math.max(0,canvas-viewport))*unit)
		onScroll()
	end
	local function buildCatalog()
		body=W.box(paper,"Catalog",0,137,width,height-137)
		viewport=height-148
		local navWidth=narrow and 150 or 192
		local contentWidth=width-navWidth-76
		list=scroll(body,"Offers",22,0,contentWidth+44,viewport)
		list.ScrollBarThickness=math.max(5,math.round(13*scale))
		list:GetPropertyChangedSignal("CanvasPosition"):Connect(onScroll)
		nav=W.box(body,"Tabs",width-navWidth-11,4,navWidth,viewport-4,"0C131F",12)
		nav.BackgroundTransparency=.31
		edge(nav,"080A13",5)
		edge(W.box(nav,"Rim",4,4,navWidth-8,viewport-12,nil,8),"95C2CF",2,.61)
		local gap=math.min(24,viewport*.03)
		local th=math.floor(math.min(146,(viewport-42-gap*3)/4))
		local start=(viewport-4-4*th-3*gap)/2
		for i=1,4 do
			local name=sections[i]
			local theme=themes[name]
			local tab=W.box(nav,name,14,start+(i-1)*(th+gap),navWidth-28,th,"FFFFFF",7,true)
			local outline=edge(tab,"0C071A",5)
			paint(tab,theme[1],theme[2])
			gloss(tab)
			edge(W.box(tab,"Rim",3,3,navWidth-34,th-10,nil,4),"FFFFFF",2,.32)
			W.box(tab,"Lip",1,th-8,navWidth-30,7,"170F26",4).BackgroundTransparency=.45
			local size=math.min(navWidth-38,th-41)
			Art.icon(tab,name,(navWidth-28-size)/2,2,size)
			text(tab,"Caption",3,th-46,navWidth-34,36,name,25)
			local dim=W.box(tab,"Shade",0,0,navWidth-28,th,"080521",7)
			dim.BackgroundTransparency=.59
			tabs[name]={dim=dim,stroke=outline}
			tab.Activated:Connect(function() scrollTo(name) end)
		end
		local y=3
		for _,name in sections do
			local heading=W.box(list,name,10,y,contentWidth,90)
			labels[name]={node=heading}
			anchors[name]=y
			text(heading,"Heading",90,7,contentWidth-335,74,name,44,nil,false,Enum.TextXAlignment.Left)
			local tag=W.box(heading,"Tag",contentWidth-220,19,214,53,"131722",25)
			edge(tag,"090913",4)
			text(tag,"Caption",8,0,198,52,themes[name][3],21,"FFE27E")
			y+=94
			if name=="Support" then
				text(list,"Terms",17,y,contentWidth-14,57,"Tips are optional. You receive nothing in return.",26,"FFFFFF",true)
				y+=64
			end
			for _,item in items do
				if item.hidden and item.offer.section==name then
					labels[name].restricted=true
					text(list,"Availability",15,y,contentWidth-10,52,"Luck items are unavailable for this account.",24,"FFF2BF",true)
					y+=64
					break
				end
			end
			local n=0
			local columns=if narrow then 2 elseif name=="Cash" then 4 else 3
			local w=math.floor((contentWidth-(columns-1)*11)/columns)
			for _,item in items do
				if item.offer.section~=name or item.hidden then continue end
				item.x=10+n%columns*(w+11)
				item.y=y+math.floor(n/columns)*399
				item.w=w n+=1
			end
			y+=math.ceil(n/columns)*399+4
		end
		canvas=y+5
		list.CanvasSize=U(0,canvas)
	end
	local function buildHeader()
		header=W.box(paper,"Header",0,0,width,130,"FFFFFF",4)
		edge(header,"120D1B",4)
		paint(header,"FF72B2","DF1638",90)
		gloss(header)
		edge(W.box(header,"Inner",3,3,width-6,124,nil,2),"FFDFE6",2,.2)
		Art.icon(header,"gift",-24,-29,162)
		text(header,"Title",142,13,203,104,"Shop",61,nil,false,Enum.TextXAlignment.Left)
		local x=width-115
		button(header,"Close",x,17,90,90,"X","close",actions.close,50)
		button(header,"Back",x-216,29,186,68,"‹ Coin Shop","back",actions.back,narrow and 26 or 24)
		if preview then
			local badge=W.box(header,"StudioTest",x-386,38,151,50,"22162E",15)
			text(badge,"Title",4,0,143,50,"Studio Test",22,"FFE049")
		end
		toast=W.box(header,"Notice",12,13,width-143,105,"151523",15)
		edge(toast,"FFC6DC",2)
		text(toast,"Message",9,6,width-161,93,"",30)
		toast.Visible=false
	end
	local function buildTable(data)
		local rows=detail.rows
		rows:ClearAllChildren()
		local w=width-84
		local y=0
		local function line(name,before,after,tint,fn)
			local row=W.box(rows,"Row",0,y,w,54,if tint then "312845" else "202132",8,fn~=nil)
			text(row,"Name",12,4,w*.48-16,46,name,narrow and 25 or 24,tint,true,Enum.TextXAlignment.Left)
			text(row,"Before",w*.48,4,w*.25,46,before,25,tint or "C5D4FB",true)
			text(row,"After",w*.73,4,w*.27-8,46,after,25,tint or "ABFF87",true)
			if fn then row.Activated:Connect(fn) end
			y+=58
		end
		for i,r in data.rows do
			local start=y
			line((expanded==i and "–  " or "+  ")..display(r.name),percent(r.before),percent(r.after),nil,function()
				expanded=if expanded==i then nil else i
				expandedOffset=start
				buildTable(data)
			end)
			if expanded==i then
				line("After purchase","Normal","Giant","FFD364")
				for _,skin in data.skins do
					local chance=r.after*skin.chance
					line(display(skin.name),percent(chance*(1-data.giant)),percent(chance*data.giant),"F4DEFF")
				end
			end
		end
		rows.CanvasSize=U(0,y)
		rows.CanvasPosition=V(0,math.min(expandedOffset or 0,math.max(0,y-rows.Size.Y.Offset))*scale)
	end
	local function updateDetails()
		if not detail or not selected then return end
		local item=selected
		local valid=item.clickable and (item.kind=="purchase" or item.kind=="toggle" or item.kind=="retry")
		if item.offer.random and not info and item.kind=="purchase" then valid=false end
		if item.readOnly then valid=false end
		detail.buy.Interactable=valid==true
		detail.buy.BackgroundTransparency=valid and 0 or .64
		detail.caption.Text=if item.readOnly then "Preview only" elseif item.kind~="purchase" then item.text
			elseif item.offer.random and not info then "See odds"
			elseif preview then "Confirm test" else "Buy for "..item.price.." R$"
		detail.price.Text=if item.kind=="purchase" then item.price.." R$" else item.text
	end
	local function buildDetails()
		if modal then modal:Destroy() end
		body.Visible=false
		local item=selected
		local o=item.offer
		local h=height-147
		modal=W.box(paper,"Checkout",10,138,width-20,h,"151522",14)
		edge(modal,"0A0811",4)
		text(modal,"Title",25,7,width-286,48,o.name,37,nil,false,Enum.TextXAlignment.Left)
		text(modal,"Detail",25,54,width-60,41,o.detail,25,"EDE4FF",true,Enum.TextXAlignment.Left)
		local price=text(modal,"Price",width-265,6,214,50,"",34,"B9FF8A",false,Enum.TextXAlignment.Right)
		local bottom=h-88
		local buy,caption=button(modal,"Confirm",width-365,bottom,317,69,"","purchase",actions.confirm,29)
		button(modal,"Cancel",24,bottom,193,69,"Cancel","inactive",actions.cancel,28)
		detail={buy=buy,caption=caption,price=price}
		local note=if item.readOnly then "Preview only. Checkout is disabled on this server."
			elseif item.delayed then "A new purchase is a separate payment."
			elseif preview then "Studio Test only. No Robux will be charged."
			elseif o.section=="Support" then "Optional tip. You receive nothing in return."
			elseif item.isPass then "Permanent game pass." else "This is a one-time purchase."
		text(modal,"Terms",220,bottom,width-589,68,note,22,"FBE7A4",true).TextWrapped=true
		if o.random then
			local function zone(step)
				if info then actions.zone(math.clamp(info.zone+step,1,info.maxZone)) end
			end
			local prev=button(modal,"Previous",22,102,71,55,"‹","back",function() zone(-1) end,38)
			local nextZone=button(modal,"Next",width-116,102,71,55,"›","back",function() zone(1) end,38)
			prev.Interactable=info~=nil and info.zone>1
			nextZone.Interactable=info~=nil and info.zone<info.maxZone
			if info then
				text(modal,"Zone",103,100,width-222,58,"Zone "..info.zone.."   "..display(info.zoneName)
					.."    •    Luck ×"..compact(info.before).."  →  ×"..compact(info.after),29)
				local first=if info.firstFixed then "First throw gives "..display(info.rows[1].name).." (Basic, 100%) and saves Lucky Throw. Odds below apply after it. " else ""
				text(modal,"Info",17,161,width-55,48,first.."Tap an AI for skin and size chances.",23,"FFD365",true).TextWrapped=true
				text(modal,"Model",30,209,(width-85)*.48-16,35,"AI",22,"DFCFEF",true,Enum.TextXAlignment.Left)
				text(modal,"Now",30+(width-85)*.48,209,(width-85)*.25,35,"Now",22,"C5D4FB")
				text(modal,"After",30+(width-85)*.73,209,(width-85)*.27,35,"With item",22,"ABFF87")
				detail.rows=scroll(modal,"Odds",28,249,width-71,bottom-263)
				buildTable(info)
			elseif item.oddsFailed then
				button(modal,"Retry",width/2-172,(h-70)/2,324,70,"Retry odds","retry",function() actions.zone(item.zone) end)
			else
				text(modal,"Waiting",12,(h-70)/2,width-44,70,"Loading odds…",33)
			end
		else
			local size=math.min(bottom-141,261)
			local image=W.box(modal,"Art",width*.5-size-10,108,size*2,size,"FFFFFF",14)
			local tint=colors[o.key] or {"8FE57A","2E9C45"}
			Art.burst(image,tint[1],tint[2])
			Art.icon(image,o.key,size*.05+size*.5,size*.05,size*.90)
			local summary=if o.section=="Cash" then item.amount or "Start earning in your garden"
				elseif o.section=="Support" then "Optional tip. You receive nothing in return."
				elseif item.isPass then "Permanent game pass" else "One-time purchase"
			text(modal,"Type",16,117+size,width-52,math.max(27,bottom-size-122),summary,31,"B9FF8A")
		end
		updateDetails()
	end
	local function layout(force)
		if not root.Visible then return end
		local size=gui.AbsoluteSize
		if size.X<1 or size.Y<1 then return end
		local portrait=size.X<size.Y*.95
		local w=portrait and 858 or 1320
		local s=math.min((size.X-12)/(w+54),(size.Y-14)/(portrait and 935 or 681),1.25)
		s=math.max(.15,s)
		local h=math.floor(math.clamp((size.Y-12)/s-65,615,portrait and 1500 or 864))
		if not force and w==width and h==height and s==scale then return end
		scale=s width=w height=h narrow=portrait
		clearCards()
		if paper then paper:Destroy() end
		root.Size=U(width,height) zoom.Scale=scale
		paper=W.box(root,"Panel",0,0,width,height)
		edge(paper,"07050D",4)
		modal=nil detail=nil
		table.clear(anchors) table.clear(labels) table.clear(tabs)
		local target=active
		buildCatalog()
		buildHeader()
		if selected then buildDetails() end
		task.defer(function()
			if root.Visible then scrollTo(target) end
		end)
	end
	local hidden={}
	function ui.open()
		if root.Visible then return end
		for _,c in sheet:GetChildren() do
			if c:IsA("UIStroke") then hidden[c]=c.Enabled c.Enabled=false
			elseif c:IsA("GuiObject") and c.Visible then hidden[c]=true c.Visible=false end
		end
		hidden[sheet]=sheet.BackgroundTransparency
		sheet.BackgroundTransparency=1
		active="Passes" root.Visible=true
		layout(true)
	end
	function ui.hide()
		if not root.Visible then return end
		root.Visible=false
		clearCards()
		if paper then paper:Destroy() paper=nil end
		selected=nil info=nil detail=nil modal=nil
		for c,value in hidden do
			if c==sheet then c.BackgroundTransparency=value
			elseif c:IsA("UIStroke") then c.Enabled=value
			else c.Visible=value end
		end
		table.clear(hidden)
	end
	function ui.details(item,odds)
		selected=item info=odds expanded=nil expandedOffset=nil
		if not root.Visible then return end
		if selected then buildDetails()
		else
			if modal then modal:Destroy() end
			modal=nil detail=nil body.Visible=true onScroll()
		end
	end
	function ui.refresh(reflow)
		if not root.Visible then return end
		if reflow then layout(true) end
		for item in mounted do updateCard(item) end
		updateDetails()
	end
	function ui.message(value)
		if not root.Visible or not toast then return end
		local box=toast
		box.Visible=true box.Message.Text=value
		task.delay(2.4,function() if box.Parent and box.Message.Text==value then box.Visible=false end end)
	end
	local resize=gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() layout(false) end)
	sheet.Destroying:Connect(function() resize:Disconnect() root:Destroy() end)
	return ui
end
