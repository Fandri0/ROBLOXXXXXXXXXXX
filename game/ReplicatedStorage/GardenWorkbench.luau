local W=require(script.Parent.ClubStyle)
local style=require(script.Parent.HUDStyle)
local C=require(script.Parent.ClubCatalog)
local P=require(script.Parent.Protocol)
local Money=require(script.Parent.Money)
local art=require(script.Parent.GardenDesign)
local H,V=Color3.fromHex,Vector3.new
local function price(s,old)
	local n=Money.zero
	for i,theme in C.themes do
		if not C.has(old.themes,i) and (s.floor==i or s.fence==i) then n=Money.add(n,theme.price) end
	end
	for i,prop in C.decor do
		if C.has(s.show,i) and not C.has(old.decor,i) then n=Money.add(n,prop.price) end
	end
	return n
end

-- Match the tiles and rails on the miniature garden. The same theme always
-- occupies the same column, even when floor and fence are mixed.
local function swatch(button,key,item,width)
	if key=="sign" then
		local top=H(item.color)
		button.UIGradient.Color=ColorSequence.new(top,top:Lerp(H("1A1642"),.4))
		W.label(button,"Name",2,0,width-4,33,item.name,W.ink,15)
	elseif key=="fence" then
		W.box(button,"Rail",7,11,width-14,12,item.rail[2],3)
		W.box(button,"Beam",7,11,width-14,3,item.rail[3],2)
		for _,x in {8,width/2-3,width-14} do
			W.box(button,"Post",x,6,6,22,item.rail[1],3)
		end
	else
		local side=(width-8)/3
		for row=0,1 do
			for col=0,2 do
				W.box(button,"Tile",4+col*side,4+row*12.5,side,12.5,item.floor[1+(row+col)%2],1)
			end
		end
	end
end

return function(ctx)
	local root,tall,w,h=ctx.body,ctx.tall,ctx.w,ctx.h
	local pw,ph=tall and w or 304,tall and h-319 or h
	local x,y,rw=tall and 0 or pw+12,tall and ph+9 or 0,tall and w or w-pw-12
	local prev=ctx.info.club.garden
	local s=ctx.memory.design or table.clone(prev)
	ctx.memory.design=s
	local quote,dirty,viewModel,step,yaw
	local left=W.card(root,"Diorama",0,0,pw,ph,"meadow")
	style.shine(left)
	local view,cam=W.viewport(left,"Preview",4,tall and 21 or 5,pw-8,ph-(tall and 49 or 82),30)
	local name=W.label(left,"Theme",14,9,pw-110,32,"",W.ink,24,"left")
	local rotate=W.button(left,"Rotate",pw-81,10,69,34,"Turn","blue",nil,17)
	yaw=ctx.memory.yaw or .35
	local function position()
		local center=V(0,3.8,0)
		local pos=V(math.sin(yaw),.66,math.cos(yaw))
		local length=if tall then 84 else 89
		cam.CFrame=CFrame.lookAt(center+pos*length,center)
	end
	position()
	rotate.Activated:Connect(function()
		yaw+=math.pi*.5 ctx.memory.yaw=yaw
		position()
	end)
	local thumbs={}
	local function preview()
		if viewModel then viewModel:Destroy() end
		viewModel,step=art.preview(s)
		viewModel.Parent=view
		for i,thumb in thumbs do
			if thumb.floor~=s.floor then
				thumb.props:ClearAllChildren()
				art.decorPreview(thumb.props,i,s.floor)
				thumb.floor=s.floor
			end
		end
		name.Text=if s.floor==s.fence then C.themes[s.floor].name else C.themes[s.floor].name.." + "..C.themes[s.fence].name
	end
	local summary=W.label(left,"Description",8,ph-(tall and 29 or 84),pw-16,24,"",W.ink,16)
	local right=W.card(root,"Options",x,y,rw,h-y)
	local function rowTitle(name,y)
		W.label(right,"Label"..name,13,y,68,20,name,W.ink,17,"left")
		return W.label(right,name.."Value",82,y,rw-95,20,"",W.soft,14,"right")
	end
	local floor=rowTitle("Floor",7)
	local fence=rowTitle("Fence",66)
	local sign=rowTitle("Sign",125)
	local desc=rowTitle("Decor",184)
	local refresh
	local groups={}
	local function swatches(label,key,yy,items)
		local size=(rw-26-(#items-1)*7)/#items
		local nodes={}
		groups[key]=nodes
		for i,item in items do
			local b=W.box(right,label..i,13+(i-1)*(size+7),yy,size,33,W.white,5,true)
			style.enamel(b,"566D96","2B3958",2.4)
			swatch(b,key,item,size)
			nodes[i]=b
			b.Activated:Connect(function()
				s[key]=i
				preview() refresh()
			end)
		end
	end
	swatches("Floor","floor",29,C.themes)
	swatches("Fence","fence",88,C.themes)
	swatches("Sign","sign",147,C.signs)
	local props={}
	for i,item in C.decor do
		local width=(rw-26-14)/3
		local b=W.option(right,"Decor"..i,13+(i-1)*(width+7),208,width,tall and 44 or 77,"panel")
		if not tall then
			local thumb,camera=W.viewport(b,"Preview",0,2,width,36,30)
			local center=V(0,({8.6,3.8,7.3})[i],0)
			camera.CFrame=CFrame.lookAt(center+V(.32,.33,1)*({33,17,28})[i],center)
			thumbs[i]={props=W.new("Model",thumb,{Name="Decor"})}
		end
		W.label(b,"Name",3,tall and 2 or 36,width-6,20,item.name,W.ink,15)
		W.label(b,"Cost",2,tall and 22 or 55,width-4,18,"",W.gold,14)
		b.Activated:Connect(function()
			s.show=bit32.bxor(s.show,2^(i-1))
			preview() refresh()
		end)
		props[i]=b
	end
	local tip="Each pack unlocks a floor and a fence."
	if not tall then W.label(right,"Tip",10,289,rw-20,26,tip,W.soft,14) end
	local actionParent=tall and right or left
	local aw=tall and rw or pw
	local ay=tall and 263 or ph-54
	local reset=W.button(actionParent,"Reset",12,ay,77,42,"Reset","dim",function()
		s=table.clone(prev) ctx.memory.design=s preview() refresh()
	end,15)
	local submit=W.button(actionParent,"Apply",99,ay,aw-111,42,"Apply","green",function()
		if not dirty then return end
		if Money.compare(ctx.info.coins,quote)<0 then
			ctx.toast("Need $"..P.compact(Money.sub(quote,ctx.info.coins)).." more")
			return
		end
		ctx.request("StyleGarden",{floor=s.floor,fence=s.fence,show=s.show,sign=s.sign,quote=quote})
	end,16)
	refresh=function()
		for key,nodes in groups do
			for i,b in nodes do
				b.UIStroke.Color=H(s[key]==i and W.cyan or W.border)
			end
		end
		for i,b in props do
			local on=C.has(s.show,i)
			local owned=C.has(prev.decor,i)
			W.paint(b,on and "selected" or "panel")
			b.Cost.Text=if not owned then "$"..P.compact(C.decor[i].price) elseif on then "Added" else "Owned"
			b.Cost.TextColor3=H(if not owned then W.gold elseif on then W.mint else W.soft)
		end
		local function pack(label,i)
			local owned=C.has(prev.themes,i)
			label.TextColor3=H(owned and W.mint or W.gold)
			label.Text=C.themes[i].name..(owned and "    Owned" or "    Pack $"..P.compact(C.themes[i].price))
		end
		pack(floor,s.floor) pack(fence,s.fence)
		sign.Text="Free" sign.TextColor3=H(W.mint)
		desc.Text=prev.decor==7 and "All owned" or "Tap to add or remove"
		dirty=s.floor~=prev.floor or s.fence~=prev.fence or s.sign~=prev.sign or s.show~=prev.show
		quote=price(s,prev)
		local afford=Money.compare(ctx.info.coins,quote)>=0
		local free=Money.compare(quote,Money.zero)==0
		submit.Caption.Text=if not dirty then "Applied" elseif free then "Apply style"
			elseif afford then "Buy & apply  $"..P.compact(quote) else "Need $"..P.compact(Money.sub(quote,ctx.info.coins))
		W.tint(submit,if not dirty or not afford then "dim" elseif free then "green" else "gold")
		W.tint(reset,dirty and "rose" or "dim")
		summary.Text=if tall then tip else "♥ "..ctx.info.club.values.hearts.."    @"..game.Players.LocalPlayer.Name
	end
	preview()
	return {
		update=function()
			prev=ctx.info.club.garden
			refresh()
		end,
		animate=function(t) if step then step(t) end end,
	}
end
