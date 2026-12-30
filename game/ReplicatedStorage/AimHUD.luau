-- Client-only selection. The server independently checks range and times each throw.
local protocol=require(script.Parent.Protocol)
local display=require(script.Parent.DisplayNames)
local U,P=UDim2.fromOffset,UDim2.new
return function(ui,bar,box,txt,outline,anchor,button,new)
	local aim={}
	local zone=box(ui,"Target",0,0,368,51,"0B1628",7)
	local scale=anchor(zone,.5,0)
	local title=outline(txt(zone,"Zone",6,2,224,25,"",17,"95FFCB"),2)
	title.TextScaled=true new("UITextSizeConstraint",title,{MaxTextSize=17})
	local band=txt(zone,"Power",6,26,224,21,"",14,"FFFFFF")
	local clear=button(zone,"FullRange",235,6,127,39,"Full range","55C4FF","2076E5")
	clear.Caption.TextSize=16
	local range=box(bar,"TargetBand",-7,-5,73,28,"2090FF",6)
	range.BackgroundTransparency=.43
	new("UIStroke",range,{Color=Color3.fromHex("31CDFF"),Thickness=4})
	range.ZIndex=1 bar.Needle.ZIndex=2
	zone.Visible=false range.Visible=false
	function aim.clear()
		aim.target=nil
		zone.Visible=false range.Visible=false
	end
	clear.Activated:Connect(aim.clear)
	local previous,lastId
	function aim.update(p,near)
		local selected=aim.target
		local tutorial=near and p and p.distance>=60 and p.distance<140 and p.research.farthest<2
		local id=near and (selected or tutorial and 2)
		zone.Visible=selected~=nil and near
		range.Visible=not not id
		if not id then return end
		if previous~=p or id~=lastId then
			previous=p lastId=id
			local z=p.course[id]
			local low=protocol.targetPower(p.reach or p.distance,z.min,z.max)
			range.Size=U(73,28+284*(1-low))
			title.Text="Z"..id.."   "..display(z.name)
			local power=if low==0 then "Any power" elseif low>.99 then "PERFECT" else math.ceil(low*100).."% or more"
			band.Text="Up to "..math.min(p.distance,z.max).." m   •   "..power
		end
		local v=ui.AbsoluteSize
		local s=math.min(1.14,(v.X-22)/368,math.max(.78,v.Y/590))
		scale.Scale=s
		local badge=ui:FindFirstChild("Starfall")
		local top=if badge then badge.AbsolutePosition.Y-ui.AbsolutePosition.Y+badge.AbsoluteSize.Y+7 else 62
		zone.Position=P(.5,0,0,top)
		if selected then return "TAP IN THE HIGHLIGHT!" end
		return "ZONE 2    TAP AT PERFECT!"
	end
	function aim.result(p,data)
		if data.target then
			local short=p.course[data.target].min-data.d
			return if short>0 then short.." m short of Z"..data.target.."   •   Aim higher" else "Target reached   •   Zone "..data.target
		end
		if data.zoneId==1 and p.research.farthest<2 and not data.first then
			local short=p.course[2].min-data.d
			return if p.distance>=60 then short.." m short of Z2   •   Aim for PERFECT" else "Train at your PC for "..(60-p.distance).." m more range"
		end
	end
	return aim
end
