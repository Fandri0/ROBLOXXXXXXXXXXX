local display=require(game.ReplicatedStorage.DisplayNames)
local scene=workspace:WaitForChild("NeuroGarden")
local P=require(game.ReplicatedStorage.Protocol)
local owners={}
local Plots={origin=P.origin}
local function get(p) return scene:FindFirstChild(P.plotName(p.plotId)) end

function Plots.render(p)
	local g=get(p)
	if not g or g:GetAttribute("OwnerId")~=p.userId then return end
	local yard=g.Yard
	local price=require(script.Parent.Profiles).price(p.baseSlots)
	yard.Upgrade.Print.Value.Text=price and p.baseSlots.." → "..(p.baseSlots+1) or "MAX"
	yard.Price.Print.Value.Text=price and "$"..P.compact(price) or "30 slots"
	yard.Rate.Print.Value.Text=P.compact(p.savedRate10/10).." $/s"
	local used=0
	for _,m in g.Models:GetChildren() do
		if not p.slots[m:GetAttribute("Uid")] then m:Destroy() end
	end
	for uid,pos in p.slots do
		used+=1
		local row=p.byUid[uid]
		local name="AI_"..uid
		local model=g.Models:FindFirstChild(name)
		local cf=g:GetPivot()*CFrame.new(pos.x,row.giant and 5.12 or 3.61,pos.z)*CFrame.Angles(0,pos.rot*math.pi/2,0)
		if not model then
			-- Only the interaction point replicates. Each client owns its visual parts.
			model=Instance.new("Model") model.WorldPivot=cf
			model.ModelStreamingMode=Enum.ModelStreamingMode.Atomic
			model:SetAttribute("CoreId",row.id) model:SetAttribute("Skin",row.skin)
			model:SetAttribute("Giant",row.giant==true) model:SetAttribute("Hue",row.hue)
			model.Name=name model:SetAttribute("Uid",uid)
			local pole=Instance.new("Part")
			pole.Name="Handle" pole.Size=Vector3.new(2,2,2) pole.CFrame=cf
			pole.Anchored=true pole.Transparency=1 pole.CanCollide=false pole.CanTouch=false pole.CanQuery=false
			pole.Parent=model model.PrimaryPart=pole
			pole:AddTag("GardenCore")
			local label=Instance.new("BillboardGui") label.Name="Tag" label.Size=UDim2.fromOffset(170,48)
			label.StudsOffsetWorldSpace=Vector3.new(0,row.giant and 5.8 or 4,0)
			label.MaxDistance=53 label.Parent=pole
			local text=Instance.new("TextLabel") text.Size=UDim2.fromScale(1,1) text.BackgroundTransparency=1
			text.Text=display(row.title).."\n+"..P.compact(row.rate10/10).." $/s" text.Font=Enum.Font.GothamBlack
			text.TextSize=16 text.TextColor3=Color3.fromRGB(228,255,134) text.Parent=label
			local outline=Instance.new("UIStroke") outline.Thickness=2 outline.Parent=text
			model.Parent=g.Models
		elseif (model:GetPivot().Position-cf.Position).Magnitude>.01 or model:GetPivot().LookVector:Dot(cf.LookVector)<.99 then
			model:PivotTo(cf)
		end
		model:SetAttribute("Dialogue",uid==p.pulse and "Prompt" or uid==p.plex and "Reply" or nil)
	end
	yard.Rate.Print.Value.Text="$"..P.compact(p.savedRate10/10).."/s"
end

function Plots.assign(p,name)
	local id=p.plotId
	if owners[id] then assert(owners[id]==p.userId) return get(p) end
	local garden=get(p)
	if not garden then
		garden=game.ServerStorage.EmptyYard:Clone()
		garden.Name=P.plotName(id)
		garden:PivotTo(P.origin(id))
		garden.Parent=scene
	end
	owners[id]=p.userId
	garden:SetAttribute("OwnerId",p.userId)
	garden:SetAttribute("PlotId",id)
	local tag=garden.Yard.Owner.Print
	tag.Value.Text=(name or tostring(id)).."'s Garden"
	tag.Portrait.Image="rbxthumb://type=AvatarHeadShot&id="..p.userId.."&w=150&h=150"
	tag.Portrait.Visible=p.userId>0
	Plots.render(p)
	return garden
end

function Plots.release(p)
	local g=get(p)
	if not g or owners[p.plotId]~=p.userId then return end
	owners[p.plotId]=nil
	if p.plotId>5 then g:Destroy() return end
	g:SetAttribute("OwnerId",nil)
	g.Models:ClearAllChildren()
	g.Yard.Owner.Print.Portrait.Visible=false
	local ref=game.ServerStorage.EmptyYard.Yard
	for _,k in {"Owner","Rate","Upgrade","Price"} do g.Yard[k].Print.Value.Text=ref[k].Print.Value.Text end
end
return Plots


