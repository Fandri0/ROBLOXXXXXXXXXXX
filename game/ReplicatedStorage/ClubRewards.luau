local W=require(script.Parent.ClubStyle)
local C=require(script.Parent.ClubCatalog)
local P=require(script.Parent.Protocol)
local H=Color3.fromHex
local Rewards={}
local questIcons={Throws=5,Train=8,Meters=15,Perfect=14,Chips=19}
local questNames={Train="Train at the PC",Meters="Total distance"}
local units={Train=" s",Meters=" m"}
local badges={joined=4,styled=3,species=1,trips=15,stars=18,perfects=14,petLevel=11,wins=10,bestStreak=13,hearts=17,record=9,quests=16}

function Rewards.daily(ctx)
	local root,w,h,tall=ctx.body,ctx.w,ctx.h,ctx.tall
	local lw,lh=tall and w or 264,tall and h-330 or h
	local left=W.card(root,"Streak",0,0,lw,lh,"gold")
	local x,y,rw=tall and 0 or lw+12,tall and lh+12 or 0,tall and w or w-lw-12
	local chest=tall and 116 or 130
	W.emblem(left,tall and 9 or (lw-chest)/2,tall and 4 or 35,chest,chest,"chest")
	local tx=tall and 127 or 12
	local tw=lw-tx-12
	W.label(left,"Login",tx,tall and 13 or 7,tw,30,"Daily chest",W.ink,24)
	local line=W.label(left,"Reward",tx,tall and 44 or 156,tw,36,"",W.ink,30)
	local days=W.label(left,"Count",tx,tall and 82 or 192,tw,23,"",W.ink,16)
	local ticks={}
	local dayCount=#C.streakSeconds
	local spacing=(lw-20)/dayCount
	for i=1,dayCount do
		local cell=W.box(left,"Day"..i,10+(i-.5)*spacing-14,lh-97,28,28,"26334E",6)
		W.edge(cell,W.border,2)
		local digit=W.label(cell,"Mark",0,0,28,28,tostring(i),W.soft,16)
		ticks[i]={box=cell,text=digit}
	end
	local function collect(i)
		local state=ctx.info.club
		local row=state.daily[i]
		if not row.ready or row.done then return end
		ctx.request("ClaimDaily",{index=i,day=state.day})
	end
	local login=W.button(left,"Claim",12,lh-57,lw-24,44,"Open chest","green",function() collect(1) end,19)
	local board=W.box(root,"Tasks",x,y,rw,h-y)
	W.label(board,"Heading",3,1,155,30,"Daily quests",W.ink,22,"left")
	local timeLeft=W.label(board,"Reset",164,1,rw-167,30,"",W.soft,15,"right")
	local cards={}
	local color={W.mint,"65DFFF","FF915D"}
	for i=1,3 do
		local top=38+(i-1)*96
		local card=W.card(board,"Quest"..i,0,top,rw,86)
		local side=tall and 46 or 56
		local tile=W.box(card,"Activity",10,(86-side)/2,side,side)
		local start=side+20
		local width=rw-start-112
		local goal=W.label(card,"Goal",start,8,width,25,"",W.ink,19,"left")
		W.label(card,"Tier",start,35,60,20,C.difficulty[i],color[i],14,"left")
		local count=W.label(card,"Count",start+63,35,width-63,20,"",W.soft,14,"right")
		local progress=W.bar(card,"Meter",start,62,width,10,color[i])
		local payout=W.label(card,"Coins",rw-104,29,94,28,"",W.gold,19)
		local claim=W.button(card,"Claim",rw-104,35,94,41,"Claim","green",function() collect(i+1) end,16)
		local done=W.label(card,"Done",rw-104,45,94,23,"✓ Claimed",W.mint,14)
		cards[i]={tile=tile,count=count,goal=goal,progress=progress,claim=claim,coins=payout,done=done}
	end
	local function clock(now)
		timeLeft.Text="New in "..C.formatTime((ctx.info.club.day+1)*86400-now)
	end
	local function update()
		local r=ctx.info.club
		local index=(r.streak-1)%dayCount+1
		days.Text=r.streak.."-day streak"
		line.Text="+$"..P.compact(r.daily[1].coins)
		for i,elem in ticks do
			local past=i<index or i==index and r.daily[1].done
			elem.box.BackgroundColor3=H(if past then "17AE6E" elseif i==index then "32BFFF" else "26334E")
			elem.text.TextColor3=H(i<=index and W.ink or W.soft)
			elem.text.Text=if past then "✓" else tostring(i)
		end
		login.Caption.Text=if r.daily[1].done then "✓ Collected" else "Open chest"
		W.tint(login,if r.daily[1].done then "dim" else "green")
		for i,entry in cards do
			local row=r.daily[i+1]
			local quest=C.task(r.day,i)
			if entry.key~=quest.key then
				if entry.image then entry.image:Destroy() end
				local size=entry.tile.Size.X.Offset
				entry.image=W.icon(entry.tile,questIcons[quest.key] or 18,0,0,size,size)
				entry.key=quest.key
			end
			entry.count.Text=row.count.." / "..quest.target..(units[quest.key] or "")
			entry.goal.Text=questNames[quest.key] or quest.name
			entry.progress(row.count/quest.target)
			entry.coins.Text="+$"..P.compact(row.coins)
			entry.claim.Visible=row.ready and not row.done
			entry.done.Visible=row.done
			entry.coins.Position=UDim2.fromOffset(rw-104,if row.done then 17 elseif row.ready then 5 else 29)
		end
		clock(workspace:GetServerTimeNow())
	end
	return {clock=clock,update=update}
end

function Rewards.titles(ctx)
	local root,w,h,tall=ctx.body,ctx.w,ctx.h,ctx.tall
	local header=W.card(root,"TitleCard",0,0,w,68,"purple")
	W.icon(header,16,7,4,60,60)
	local title=W.label(header,"Equipped",72,6,w-166,30,"",W.ink,25,"left")
	local note=W.label(header,"Info",72,37,w-166,22,"",W.ink,14,"left")
	local total=W.label(header,"Count",w-87,8,78,27,"",W.gold,22)
	W.label(header,"State",w-87,36,78,21,"Unlocked",W.ink,14)
	local columns=tall and 1 or 2
	local width=math.floor((w-14-(columns-1)*10)/columns)
	-- Show six complete titles in either orientation.
	local stride=math.floor((h-76)/(tall and 6 or 3))
	local list=W.scroll(root,"Badges",0,76,w,h-76,math.ceil(#C.titles/columns)*stride)
	local cards={}
	for i,item in C.titles do
		local x,y=3+(i-1)%columns*(width+10),4+math.floor((i-1)/columns)*stride
		local card=W.card(list,"Badge"..i,x,y,width,stride-8)
		W.icon(card,badges[item.key] or 16,8,12,48,48)
		W.label(card,"Name",63,9,width-158,26,item.title,item.color,19,"left")
		W.label(card,"Goal",63,37,width-158,23,item.caption,W.soft,13,"left")
		local status=W.label(card,"Status",width-87,24,77,24,"",W.soft,14)
		local bar=W.bar(card,"Progress",width-87,46,77,8,item.color)
		local select=W.button(card,"Equip",width-87,15,77,42,"Equip","purple",function()
			local r=ctx.info.club
			if r.values[item.key]>=item.goal and r.title~=i then ctx.request("EquipTitle",{id=i}) end
		end,16)
		cards[i]={card=card,button=select,status=status,bar=bar}
	end
	local function update()
		local r=ctx.info.club
		title.Text=C.titles[r.title].title
		note.Text=r.garden.sign==#C.signs and "In the Cup • Sign off" or "On your sign and in the Cup"
		local n=0
		for i,entry in cards do
			local item=C.titles[i]
			local have=math.min(item.goal,r.values[item.key])
			local unlocked=have>=item.goal
			local active=i==r.title
			if unlocked then n+=1 end
			local progress=not unlocked and item.goal>1
			W.paint(entry.card,active and "selected" or nil)
			entry.button.Visible=unlocked and not active
			entry.card.Progress.Visible=progress
			if progress then entry.bar(have/item.goal) end
			entry.status.Visible=not entry.button.Visible
			entry.status.Position=UDim2.fromOffset(width-87,progress and 15 or 24)
			entry.status.TextColor3=H(active and W.mint or W.soft)
			entry.status.Text=if active then "✓ Wearing" elseif progress then have.." / "..item.goal else "Locked"
		end
		total.Text=n.." / "..#C.titles
	end
	return {update=update}
end
return table.freeze(Rewards)
