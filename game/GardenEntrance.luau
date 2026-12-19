local w=workspace.NeuroGarden
local C,V,F=Color3.fromHex,Vector3.new,CFrame.new
local old={Frame=true,Trim=true,Face=true,Cap=true,Rivet=true,Upright=true,Boot=true}
local function redo(g)
	local cf=g:GetPivot()
	local y=g.Yard
	if y:GetAttribute("LanternGate") then return end
	for _,p in y:GetChildren() do
		if old[p.Name] and p:IsA("BasePart") and cf:PointToObjectSpace(p.Position).Z>34.7 then p:Destroy() end
	end
	local function block(name,x,h,z,a,b,d,tint)
		local p=Instance.new("Part")
		p.Name=name p.Size=V(a,b,d) p.CFrame=cf*F(x,h,z)
		p.Color=C(tint) p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false
		p.TopSurface=Enum.SurfaceType.Smooth p.BottomSurface=Enum.SurfaceType.Smooth
		p.Parent=y return p
	end
	for _,p in y:GetChildren() do
		if p.Name=="Gate" or p.Name=="Light" then
			local x=math.sign(cf:PointToObjectSpace(p.Position).X)*6
			if p.Name=="Gate" then
				p.CFrame=cf*F(x,2,34) p.Size=V(1.75,4,1.75) p.Color=C("854322")
				block("Pedestal",x,.38,34,2.15,.68,2.15,"61341F")
				block("Crown",x,4.1,34,2.16,.42,2.16,"B46B34")
				block("Base",x,4.46,34,1.64,.28,1.64,"40312D")
				for _,i in {-1,1} do for _,j in {-1,1} do block("Bar",x+i*.61,5.24,34+j*.61,.16,1.38,.16,"463038") end end
				block("Roof",x,6.02,34,1.79,.27,1.79,"493134")
				block("Knob",x,6.30,34,.89,.32,.89,"754634")
			else
				p.Size=V(1.16,1.32,1.16) p.CFrame=cf*F(x,5.26,34)
				p.Color=C("FFD773") p.Material=Enum.Material.Neon
			end
		end
	end
	local x=13.7
	for _,i in {-1,1} do
		block("Support",x+i*4.68,2.85,35.41,.83,5.7,.92,"773E23")
		block("Shoe",x+i*4.68,.34,35.41,1.06,.55,1.15,"573020")
		block("Pin",x+i*4.68,4.74,35.94,.33,.33,.25,"FFCA6E")
		block("Pin",x+i*4.68,2.15,35.94,.33,.33,.25,"FFCA6E")
	end
	block("Board",x,3.55,35.32,9.86,4.12,.66,"81431F")
	block("Moulding",x,1.51,35.37,10.35,.32,1.16,"64331D")
	block("Eave",x,5.69,35.36,10.83,.45,1.37,"592F1E")
	block("TurfCap",x,6.02,35.36,11.08,.27,1.52,"63C834").TopSurface=Enum.SurfaceType.Studs
	for _,key in {"Owner","Rate","Upgrade","Price"} do
		local p=y[key] p.CanCollide=false p.CanQuery=false p.CastShadow=false
		local label=p.Print.Value
		label.Parent=nil p.Print:Destroy()
		local board=key=="Price" or key=="Upgrade"
		local f=Instance.new(board and "SurfaceGui" or "BillboardGui") f.Name="Print" f.LightInfluence=0
		if board then
			local up=key=="Upgrade"
			p.Size=V(8.48,up and 1.91 or 1.72,.1) p.CFrame=cf*F(x,up and 4.48 or 2.62,35.74)
			p.Color=C("A36133")
			f.Face=Enum.NormalId.Back f.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud
			f.PixelsPerStud=65 f.MaxDistance=92
			label.Size=UDim2.fromScale(up and .96 or .84,.89)
			label.Position=UDim2.fromScale(up and .02 or .08,.055)
			label.Text=up and "12 → 13" or "$120"
			if not up then
				label.BackgroundTransparency=0 label.BackgroundColor3=C("43C964")
				label.BorderSizePixel=0
				local corner=Instance.new("UICorner") corner.CornerRadius=UDim.new(.17,0) corner.Parent=label
				local frame=Instance.new("UIStroke") frame.ApplyStrokeMode=Enum.ApplyStrokeMode.Border frame.Color=C("2A4919") frame.Thickness=6 frame.Parent=label
			end
		else
			p.Transparency=1 p.Size=V(.2,.2,.2) p.CFrame=cf*F(0,13,3)
			f.Size=UDim2.new(23,0,12,0) f.MaxDistance=105 f.AlwaysOnTop=false
			label.Size=UDim2.fromScale(1,key=="Owner" and .26 or .21)
			label.Position=UDim2.fromScale(0,key=="Owner" and .48 or .76)
			label.Text=key=="Owner" and "Свободно" or ""
			if key=="Owner" then
				local face=Instance.new("ImageLabel") face.Name="Portrait" face.Size=UDim2.fromScale(.217,.416)
				face.AnchorPoint=Vector2.new(.5,0) face.Position=UDim2.fromScale(.5,.025)
				face.BackgroundColor3=C("282239") face.Visible=false
				local round=Instance.new("UICorner") round.CornerRadius=UDim.new(1,0) round.Parent=face
				local st=Instance.new("UIStroke") st.Color=C("FFE479") st.Thickness=2 st.Parent=face
				face.Parent=f
			end
		end
		label.Font=Enum.Font.BuilderSansExtraBold label.TextScaled=true
		label.TextColor3=C(key=="Owner" and "FFE98B" or key=="Rate" and "ADFF79" or "FFFFFF")
		local line=label:FindFirstChildOfClass("UIStroke") line.Color=C("211323") line.Thickness=board and 5 or 2.2
		label.Parent=f f.Parent=p
	end
	y:SetAttribute("LanternGate",true)
end
for _,g in w:GetChildren() do if g:FindFirstChild("Yard") then redo(g) end end
redo(game.ServerStorage.EmptyYard)
local function fix(g)
	for _,k in {"Upgrade","Price"} do
		local f=g.Yard[k].Print f.PixelsPerStud=18
		f.Value.Size=UDim2.fromScale(.91,.98)
		f.Value.Position=UDim2.fromScale(.045,.01)
		for _,v in f.Value:GetChildren() do
			if v:IsA("UIStroke") then v.Thickness=v.ApplyStrokeMode==Enum.ApplyStrokeMode.Border and 1.4 or 1.85 end
		end
		g.Yard[k].CanQuery=true
	end
end
for _,g in workspace.NeuroGarden:GetChildren() do if g:FindFirstChild("Yard") then fix(g) end end
fix(game.ServerStorage.EmptyYard)
return "ok"


