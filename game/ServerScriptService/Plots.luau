local B=require(game.ServerStorage.Balance)
local display=require(game.ReplicatedStorage.DisplayNames)
local scene=workspace:WaitForChild("NeuroGarden")
local P=require(game.ReplicatedStorage.Protocol)
local size=require(game.ReplicatedStorage.ArtifactScale)
local owners={}
local Plots={origin=P.origin}
local Bonds=require(game.ServerStorage.Bonds)
local Profiles=require(script.Parent.Profiles)
local function get(p) return scene:FindFirstChild(P.plotName(p.plotId)) end
local boosted={}
local function showRate(g,p)
	boosted[p.plotId]=p.shopBoosts~=nil and p.shopBoosts.money>0
	g.Yard.Rate.Print.Value.Text="$"..P.compact(Profiles.incomeRate(p)).."/s"
end

function Plots.render(p)
	local g=get(p)
	if not g or g:GetAttribute("OwnerId")~=p.userId then return end
	local yard=g.Yard
	local price=Profiles.price(p.baseSlots)
	local capacity=if Profiles.capacity then Profiles.capacity(p) else p.baseSlots
	yard.Upgrade.Print.Value.Text=price and capacity.." → "..(capacity+1) or "MAX"
	yard.Price.Print.Value.Text=price and "$"..P.compact(price) or capacity.." slots"
	local links=Bonds.state(p)
	for _,m in g.Models:GetChildren() do
		if not p.slots[m:GetAttribute("Uid")] then m:Destroy() end
	end
	for uid,pos in p.slots do
		local row=p.byUid[uid]
		local name="AI_"..uid
		local model=g.Models:FindFirstChild(name)
		local cf=g:GetPivot()*CFrame.new(pos.x,size.lift(row.id,row.giant),pos.z)*CFrame.Angles(0,pos.rot*math.pi/2,0)
		if not model then
			-- Only the interaction point replicates. Each client owns its visual parts.
			model=Instance.new("Model") model.WorldPivot=cf
			model.ModelStreamingMode=Enum.ModelStreamingMode.Atomic
			model:SetAttribute("CoreHeight",size.height(row.id,row.giant))
			model:SetAttribute("CoreId",row.id) model:SetAttribute("Skin",row.skin)
			model:SetAttribute("Giant",row.giant==true) model:SetAttribute("Hue",row.hue)
			model.Name=name model:SetAttribute("Uid",uid)
			local pole=Instance.new("Part")
			pole.Name="Handle" pole.Size=Vector3.new(2,2,2) pole.CFrame=cf
			pole.Anchored=true pole.Transparency=1 pole.CanCollide=false pole.CanTouch=false pole.CanQuery=false
			pole.Parent=model model.PrimaryPart=pole
			pole:AddTag("GardenCore")
			local label=Instance.new("BillboardGui") label.Name="Tag" label.Size=UDim2.fromOffset(190,60)
			label.StudsOffsetWorldSpace=Vector3.new(0,size.height(row.id,row.giant)*.5+1.65,0)
			label.MaxDistance=53 label.Parent=pole
			local text=Instance.new("TextLabel") text.Size=UDim2.fromScale(1,1) text.BackgroundTransparency=1
			local variant=if row.skin>1 then display(B.skins[row.skin]).." " else ""
			text.Text=string.upper((row.giant and "XL  " or "")..variant..display(row.title))
				.."\n"..display(B.models[row.id].rarity).."\n$"..P.compact(row.rate).."/s"
			text.Font=Enum.Font.GothamBlack
			text.TextScaled=true Instance.new("UITextSizeConstraint",text).MaxTextSize=16
			text.TextColor3=Color3.fromRGB(228,255,134) text.Parent=label
			local outline=Instance.new("UIStroke") outline.Thickness=2 outline.Parent=text
			model.Parent=g.Models
		elseif (model:GetPivot().Position-cf.Position).Magnitude>.01 or model:GetPivot().LookVector:Dot(cf.LookVector)<.99 then
			model:PivotTo(cf)
		end
		local key=links.used[uid]
		local link=key and links.active[key]
		model:SetAttribute("BondKey",key)
		model:SetAttribute("Partner",link and uid==link.a and link.b or nil)
		model:SetAttribute("EclipseReady",key==3 and uid==link.a and link.elapsed>=35 or nil)
		model:SetAttribute("Dialogue",uid==p.pulse and "Prompt" or uid==p.plex and "Reply" or nil)
	end
	showRate(g,p)
end

-- Refresh the sign on boost expiry without repivoting all the models.
function Plots.charge(p)
	if boosted[p.plotId]~=(p.shopBoosts~=nil and p.shopBoosts.money>0) then
		local g=get(p)
		if g and g:GetAttribute("OwnerId")==p.userId then showRate(g,p) end
	end
	local state=p.bonds
	local pair=state and state.active[3]
	if not pair or pair.elapsed<35 then return end
	local g=get(p)
	if not g or g:GetAttribute("OwnerId")~=p.userId then return end
	local m=g.Models:FindFirstChild("AI_"..pair.a)
	if m and not m:GetAttribute("EclipseReady") then m:SetAttribute("EclipseReady",true) end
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
	boosted[p.plotId]=nil
	if p.plotId>5 then g:Destroy() return end
	g:SetAttribute("OwnerId",nil)
	for _,name in {"GroundStyle","RailStyle","GardenDecor","SignStyle","GardenHearts"} do
		g:SetAttribute(name,nil)
	end
	g.Models:ClearAllChildren()
	g.Yard.Owner.Print.Portrait.Visible=false
	local ref=game.ServerStorage.EmptyYard.Yard
	for _,k in {"Owner","Rate","Upgrade","Price"} do g.Yard[k].Print.Value.Text=ref[k].Print.Value.Text end
end
return Plots
