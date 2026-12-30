-- Compact collection companion. Timers refresh in place, preserving scroll and focus.
local C=require(script.Parent.BondCatalog)
local compact=require(script.Parent.Protocol).compact
local U,H=UDim2.fromOffset,Color3.fromHex
local W=require(script.Parent.ClubWidgets)
local function indexed(list)
	local result={}
	for _,item in list do result[item.key]=item end
	return result
end

return function(sheet,send,choose)
	local self={}
	local data,nextPair,solo
	local owned,used,placed={}, {}, {}
	local active,options={},{}
	local pane=W.box(sheet,"Bonds",11,54,404,268)
	pane.Visible=false pane.ZIndex=4
	local tab=W.button(sheet,"PairToggle",224,9,142,36,"","blue",nil,16)
	tab.Visible=false tab.ZIndex=4
	local badge=tab.Caption
	local hint=W.label(pane,"Help",4,0,272,35,"",W.soft,13,"left",true)
	local swap=W.button(pane,"View",285,0,119,35,"Solo powers ›","purple",nil,15)
	local view=swap.Caption
	local list=W.scroll(pane,"List",0,41,404,225,0)
	local function entry(k,value,d)
		local card=W.card(list,k,2,0,394,68)
		local icon=W.box(card,"Icon",8,11,46,46,"EFF4FA",12)
		local glyph=W.box(icon,"Link",6,21,34,4,W.ink,2)
		for j=1,2 do
			local gem=W.box(icon,"Gem"..j,5+(j-1)*19,15,16,16,j==1 and d[6] or W.white,4)
			W.edge(gem,W.ink,1.8)
			gem.Rotation=45
			W.box(gem,"Inset",5,5,6,6,W.ink,2)
		end
		local progress=W.bar(card,"Charge",62,56,209,4,"58CEAD")
		W.label(card,"Name",62,6,210,24,value,W.ink,17,"left")
		local desc=W.label(card,"Detail",62,30,210,21,d[5],W.soft,13,"left",true)
		local action=W.button(card,"Action",280,13,106,42,"","dim",nil,15)
		return {card=card,progress=progress,action=action,desc=desc,glyph=glyph}
	end
	local rows,powers={},{}
	local function show(item,y,caption,skin,enabled)
		item.card.Position=U(2,3+y*75)
		item.card.Visible=true
		item.card.BackgroundColor3=H(skin=="green" and not enabled and "E1F7EE" or W.white)
		item.action.Caption.Text=caption
		W.tint(item.action,skin)
		item.action.Interactable=enabled
	end
	for k,d in C.list do
		local row=entry("Pair"..k,d[3],d)
		rows[k]=row
		row.action.Activated:Connect(function()
			if not data or not pane.Visible or solo then return end
			if options[k] then
				nextPair=if nextPair==k then nil else k
				list.CanvasPosition=Vector2.zero
				self.refresh(data)
			elseif nextPair and active[k] then
				local candidate=options[nextPair]
				if not candidate or candidate.conflict and candidate.conflict~=k then return end
				nextPair=nil
				send("SwitchPair",{key=candidate.key,a=candidate.a,b=candidate.b,replace=k,revision=data.revision})
				self.refresh(data)
			elseif not active[k] and not nextPair then
				local a,b=owned[d[1]],owned[d[2]]
				if a and b then choose(placed[d[1]] and b or a,k) end
			end
		end)
		local names=string.split(d[3]," + ")
		for i=1,2 do
			local id=d[i]
			if not C.personal[id] then continue end
			local power=entry("Ability"..id,names[i],d)
			power.desc.Text=C.personal[id]
			local icon=power.card.Icon
			icon.Gem2.Visible=false power.glyph.Visible=false
			W.place(icon.Gem1,12,12,22,22)
			W.place(icon.Gem1.Inset,7,7,8,8)
			power.card.Charge.Visible=false
			power.action.Activated:Connect(function()
				if pane.Visible and solo and owned[id] and not placed[id] then choose(owned[id]) end
			end)
			table.insert(powers,{id=id,row=power})
		end
	end
	function self.refresh(p)
		data=p
		badge.Text=pane.Visible and "‹  Back to AIs" or "Pairs    "..#p.bonds.active.." / "..C.limit.."  ›"
		if not pane.Visible then return end
		active,options=indexed(p.bonds.active),indexed(p.bonds.options)
		if not options[nextPair] then nextPair=nil end
		table.clear(owned) table.clear(used) table.clear(placed)
		for _,v in p.bonds.active do used[v.a]=true used[v.b]=true end
		for _,row in p.rows do
			local id=row.id
			if p.positions[tostring(row.uid)] then placed[id]=row end
			if not owned[id] or used[owned[id].uid] then owned[id]=row end
		end
		local count=0
		for _,item in rows do item.card.Visible=false end
		for _,power in powers do power.row.card.Visible=false end
		if solo then
			hint.Text="Place to activate    strongest of each type wins"
			for _,power in powers do
				local id,item=power.id,power.row
				if placed[id] then
					local capped=(id==162 and placed[114]) or (id==108 and placed[120]) or (id==163 and active[6])
					show(item,count,capped and "Overridden" or "Active",capped and "dim" or "green",false)
				elseif owned[id] then show(item,count,"Place ›","blue",true)
				else show(item,count,"Locked","dim",false) end
				count+=1
			end
		else
			local candidate=options[nextPair]
			hint.Text=if candidate then "Replace a pair with "..C.list[nextPair][4].."?"
				else "Place within 12 studs    one pair per AI"
			for group=1,3 do
				for key,d in C.list do
					local link=active[key]
					if group~=(link and 1 or options[key] and 2 or 3) then continue end
					local item=rows[key]
					local status=link and link.left
					local fraction=status and math.clamp(1-status/d[7],0,1) or 0
					item.card.Charge.Visible=status~=nil
					item.progress(fraction)
					item.desc.Text=if link and link.pay then "+$"..compact(link.pay).." every minute" else d[5]
					if link then
						if candidate and (not candidate.conflict or key==candidate.conflict) then
							show(item,count,"Replace","gold",true)
						else
							local timer=if status==0 then "Ready!" elseif status then status.."s" else "Active"
							if key==4 and status and status<=12 then timer="XP +25%   "..status.."s" end
							show(item,count,timer,"green",false)
						end
					elseif options[key] then
						show(item,count,nextPair==key and "Cancel" or "Use pair",nextPair==key and "rose" or "gold",true)
					elseif owned[d[1]] and owned[d[2]] and not candidate then
						show(item,count,"Place ›","blue",true)
					else
						local progress=(owned[d[1]] and 1 or 0)+(owned[d[2]] and 1 or 0)
						show(item,count,progress.." / 2 found","dim",false)
					end
					count+=1
				end
			end
		end
		list.CanvasSize=U(0,count*75)
	end
	local function reset()
		list.CanvasPosition=Vector2.zero
		solo,nextPair=false,nil view.Text="Solo powers ›"
	end
	function self.set(open)
		reset() pane.Visible=open
		if data then self.refresh(data) end
	end
	swap.Activated:Connect(function()
		list.CanvasPosition=Vector2.zero
		solo=not solo nextPair=nil view.Text=solo and "‹ Pairs" or "Solo powers ›"
		self.refresh(data)
	end)
	self.tab=tab self.pane=pane
	return self
end
