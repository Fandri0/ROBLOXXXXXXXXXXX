local W=require(script.Parent.ClubStyle)
local style=require(script.Parent.HUDStyle)
local C=require(script.Parent.ClubCatalog)
local P=require(script.Parent.Protocol)
local Players=game:GetService("Players")
local U=UDim2.fromOffset

local methods={
	{name="Distance",key="meters",suffix=" m",color="78E6FF"},
	{name="Wins",key="wins",suffix="",color=W.gold},
	{name="Gardens",key="hearts",suffix=" ♥",color="FF9EC4"},
}
local medals={"FFEA6A","E1F2FF","FFBD77"}
local bases={"FF9A1B","7396CB","DA5D28"}

-- Scores, title IDs and garden ownership are published by the server.
local function collect(round,key)
	local group={}
	local participants=0
	for _,player in Players:GetPlayers() do
		if not player:GetAttribute("GardenPlot") then continue end
		local live=player:GetAttribute("CupRound")==round
		local value=live and (player:GetAttribute("CupMeters") or 0) or 0
		if value>0 then participants+=1 end
		table.insert(group,{id=player.UserId,name=player.DisplayName,
			title=player:GetAttribute("ClubTitle") or 1,theme=player:GetAttribute("GardenTheme") or 1,
			meters=value,hearts=player:GetAttribute("GardenHearts") or 0,wins=player:GetAttribute("CupWins") or 0})
	end
	table.sort(group,function(a,b)
		if a[key]==b[key] then return a.id<b.id end
		return a[key]>b[key]
	end)
	return group,participants
end

local function mascot(parent,x,y,size)
	local stage=W.box(parent,"Stage",x,y,size,size)
	W.box(stage,"Shadow",size*.21,size*.9,size*.58,size*.08,"A9470E",10).BackgroundTransparency=.57
	local trophy=W.emblem(stage,0,0,size,size,"trophy")
	for _,mark in {
		{-.06,.24,30,"16D792"},{.08,.67,-30,"FF4174"},{.92,.1,-30,"955FFF"},{1.03,.59,25,"FF4174"},
	} do
		W.box(stage,"Confetti",size*mark[1],size*mark[2],4,10,mark[4],2).Rotation=mark[3]
	end
	for _,p in {{-.05,.01},{.84,.77}} do
		local star=W.box(stage,"Spark",size*p[1],size*p[2],14,14)
		W.box(star,"Beam",5,0,4,14,W.white,2)
		W.box(star,"Beam",0,5,14,4,W.white,2)
		star.Rotation=13
	end
	return function(t)
		trophy.Position=U(0,-2-3*math.sin(t*2.7))
	end
end

-- Podium order from left to right is silver, gold, bronze.
local function prizes(parent,width)
	local podium=W.box(parent,"Prizes",0,0,width,143)
	local amounts={}
	W.label(podium,"Caption",0,2,width,23,"Prizes for 2+ throwers",W.gold,18)
	local step=(width-28)/3
	for col,rank in {2,1,3} do
		local height=({70,60,51})[rank]
		local block=W.box(podium,"Rank"..rank,6+(col-1)*(step+8),113-height,step,height,W.white,7)
		style.enamel(block,medals[rank],bases[rank],2.5)
		style.lip(block)
		local number=W.box(block,"Place",step/2-14,-9,28,28,medals[rank],14)
		W.edge(number,W.border,2.5)
		W.label(number,"Label",0,0,28,28,tostring(rank),W.ink,19)
		amounts[rank]=W.label(block,"Reward",4,20,step-8,height-25,"",W.ink,rank==1 and 23 or 19)
	end
	W.label(podium,"Tip",0,119,width,21,"Bigger garden income means bigger prizes.",W.soft,13)
	return podium,amounts
end

local function milestones(parent,width)
	local panels={}
	for _,item in C.titles do
		local key=item.key
		if key~="wins" and key~="hearts" then continue end
		local panel=W.box(parent,key,3,0,width,122)
		W.icon(panel,key=="wins" and 16 or 17,(width-56)/2,1,56,56)
		W.label(panel,"Title",0,59,width,29,item.title,item.color,21)
		local note=W.label(panel,"Goal",0,90,width,23,"",W.soft,15)
		panels[key]={panel=panel,note=note,item=item}
	end
	return panels
end

return function(ctx)
	local root,w,h,tall=ctx.body,ctx.w,ctx.h,ctx.tall
	local lw,lh=tall and w or 248,tall and 190 or h
	local ax,ay=tall and 0 or lw+14,tall and lh+12 or 0
	local left=W.card(root,"Cup",0,0,lw,lh,"gold")
	local animate=mascot(left,tall and 18 or 60,tall and 17 or 46,tall and 99 or 128)
	local tx,tw=tall and 128 or 9,tall and lw-138 or lw-18
	W.label(left,"Header",tx,7,tw,35,"Distance Cup",W.ink,25)
	local clock=W.label(left,"Timer",tx,tall and 39 or 175,tw,44,"",W.ink,39)
	local personal=W.label(left,"Score",tx,tall and 82 or 217,tw,22,"","FFF7AA",17)
	local summary=W.label(left,"Outcome",tx,tall and 104 or 239,tw,19,"",W.ink,13)
	local launch=W.button(left,"Launch",14,lh-55,lw-28,44,"","green",ctx.throw,21)
	local rw,rh=w-ax,h-ay
	local right=W.card(root,"Board",ax,ay,rw,rh)
	local sorts,rows={},{}
	local mode=ctx.memory.order or 1
	local list=W.scroll(right,"List",8,52,rw-16,rh-100,0)
	local width=rw-28
	local foot=W.label(right,"Hint",10,rh-45,rw-20,40,"",W.soft,14)
	local podium,amounts=prizes(list,width)
	local goals=milestones(list,width)
	local last
	local function redraw()
		local r=ctx.info.club
		local key=methods[mode].key
		local group,n=collect(r.round,key)
		local who=Players.LocalPlayer
		local myBest=who:GetAttribute("CupRound")==r.round and who:GetAttribute("CupMeters") or 0
		local practice=not ctx.info.hasThrown
		launch.Caption.Text=if practice then "Practice throw" elseif myBest>0 then "Throw again" else "Throw to join"
		personal.Text=if myBest>0 then "Your best  "..myBest.." m" else "Time left"
		local prev=r.result
		if prev and prev.count>=2 then
			summary.Text="Last cup  #"..prev.place.."    +$"..P.compact(prev.coins)
		elseif prev then summary.Text="Solo best  "..prev.meters.." m"
		elseif r.values.record>myBest then summary.Text="Record  "..r.values.record.." m"
		elseif myBest>0 then summary.Text="Personal record!"
		else summary.Text="New cup every "..(C.roundSeconds/60).." min" end

		local solo=#group<2
		local rowsHeight=#group*64
		local listHeight=rh-100
		if mode==1 then
			for i,reward in amounts do reward.Text="$"..P.compact(C.cupAward(ctx.info.rate,i)) end
		end
		for stat,goal in goals do
			goal.panel.Visible=solo and key==stat
			if goal.panel.Visible then
				goal.panel.Position=U(3,(listHeight-122+rowsHeight)/2)
				goal.note.Text=if r.values[stat]>=goal.item.goal then "Title unlocked!" else goal.item.caption.." to unlock this title."
			end
		end
		foot.Text=if mode==3 then "Visit a garden to give it a heart once a day."
			elseif mode==2 then "Wins count with 2+ throwers.\nTied players share first place."
			elseif solo then "Farthest throw wins. Stay until time’s up!"
			else (if n<2 then "2+ throwers for prizes" else n.." throwers").."   •   Stay until time’s up!\nBest throw wins. Ties share a place."

		-- Rebuild the rows only when the displayed standings change.
		local mark={mode,r.round}
		for _,row in group do table.insert(mark,table.concat({row.id,row.title,row.theme,row[key]},",")) end
		local stamp=table.concat(mark,"/")
		if stamp==last then return end
		last=stamp
		local pos=list.CanvasPosition
		for _,card in rows do card:Destroy() end
		table.clear(rows)
		for i,btn in sorts do W.tint(btn,mode==i and "blue" or "dim") end
		-- A pair of players and all three payouts fit without scrolling.
		-- Larger groups scroll through the standings to reach the podium.
		podium.Visible=mode==1
		local pair=#group==2
		local compact=pair and not tall
		podium.Caption.Visible=not compact
		podium.Tip.Visible=not pair
		local bottom=if compact then listHeight-4 elseif pair then listHeight-5
			else math.max(rowsHeight+119,(listHeight+rowsHeight+83)/2)
		podium.Position=U(3,bottom-113)
		local rank,prior=0,-1
		for i,row in group do
			local value=row[key]
			if value~=prior then rank=i prior=value end
			local mine=row.id==who.UserId
			local card=W.card(list,"Player"..row.id,3,(i-1)*64+3,width,56,mine and "selected" or nil)
			table.insert(rows,card)
			local medal=if value==0 then "344968" else medals[rank] or "546482"
			local chip=W.box(card,"Medal",8,12,32,32,medal,16)
			W.edge(chip,W.border,2)
			W.label(chip,"Rank",1,0,30,32,value>0 and tostring(rank) or "–",W.ink,17)
			local extra=tall and 63 or 76
			local stat=tall and 59 or 84
			local sx=width-extra-stat-18
			local label=W.label(card,"PlayerName",47,5,sx-52,24,row.name,W.ink,17,"left")
			label.TextScaled=false
			label.TextSize=17
			label.TextTruncate=Enum.TextTruncate.AtEnd
			local badge=C.titles[row.title] or C.titles[1]
			local theme=C.themes[row.theme] or C.themes[1]
			W.label(card,"Title",47,29,sx-52,20,mode==3 and theme.name or badge.title,mode==3 and theme.light or badge.color,13,"left")
			local score=(mode==1 and tostring(value) or P.compact(value))..methods[mode].suffix
			W.label(card,"Value",sx,9,stat,38,score,methods[mode].color,18)
			W.button(card,"Visit",width-extra-8,9,extra,38,mine and "Home" or "Visit",mine and "blue" or "green",function()
				ctx.visit(row.id)
			end,16)
		end
		list.CanvasSize=U(0,podium.Visible and not pair and bottom+30 or rowsHeight)
		list.CanvasPosition=pos
	end
	for i,option in methods do
		local bw=(rw-38)/3
		sorts[i]=W.button(right,"Sort"..i,11+(i-1)*(bw+8),9,bw,36,option.name,"dim",function()
			mode=i ctx.memory.order=i
			list.CanvasPosition=Vector2.zero
			redraw()
		end,16)
	end
	local function updateClock(now)
		clock.Text=C.formatTime((ctx.info.club.round+1)*C.roundSeconds-now)
		redraw()
	end
	return {animate=animate,clock=updateClock,update=function() updateClock(workspace:GetServerTimeNow()) end}
end
