local icons=require(script.Parent.InterfaceArt)
local C,U=Color3.fromHex,UDim2.fromOffset
local font=Font.fromEnum(Enum.Font.GothamBlack)
local palette={
	{"BAF4FF","45B9FF","0D7FDB","123357"},
	{"FF007C","F00055","E00026","4C081A"},
	{"FFF9AE","FFDB54","F2A226","563516"},
	{"FFEC99","FFD168","F8A733","583414"},
	{"EC0072","F00054","E80024","490B1D"},
}
local function shine(parent)
	local glass=Instance.new("Frame")
	glass.Name="Gloss" glass.Size=UDim2.fromScale(1,1) glass.BackgroundColor3=C("FFFFFF") glass.BorderSizePixel=0 glass.Parent=parent
	local g=Instance.new("UIGradient")
	local K=NumberSequenceKeypoint.new
	g.Transparency=NumberSequence.new({
		K(0,.8),K(.14,.99),K(.397,1),K(.401,.87),K(.443,.82),K(.446,1),
		K(.55,1),K(.553,.82),K(.568,.82),K(.572,1),K(.608,1),K(.611,.9),K(.635,.9),K(.639,1),K(1,1)
	})
	g.Rotation=61 g.Parent=glass
end
local function letters(t,w,color)
	t.FontFace=font
	local s=t:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke",t)
	s.Thickness=w s.Color=C(color or "0E0F1B")
end
local function panel(b,i)
	local a=palette[i]
	b.BackgroundColor3=C("FFFFFF")
	local g=b:FindFirstChildOfClass("UIGradient") or Instance.new("UIGradient",b)
	local k=ColorSequenceKeypoint.new
	g.Color=ColorSequence.new({k(0,C(a[1])),k(.64,C(a[2])),k(1,C(a[3]))})
	g.Rotation=90
	local edge=b.UIStroke
	edge.Thickness=1.65 edge.Color=C(a[4]) edge.LineJoinMode=Enum.LineJoinMode.Miter
	local corner=b:FindFirstChildOfClass("UICorner")
	if corner then corner:Destroy() end
	local lip=b.Lip lip.Size=U(80,5) lip.Position=U(0,75)
	lip.BackgroundTransparency=.18 lip.BackgroundColor3=C(a[4])
	if lip:FindFirstChildOfClass("UICorner") then lip.UICorner:Destroy() end
	local under=b.Inset under.Size=U(77,72) under.Position=U(1.5,1.5)
	if under:FindFirstChildOfClass("UICorner") then under.UICorner:Destroy() end
	under.UIStroke.Thickness=1.15 under.UIStroke.Transparency=.23 under.UIStroke.LineJoinMode=Enum.LineJoinMode.Miter
	if not b:FindFirstChild("Gloss") then shine(b) end
	local size=({68,70,65,65,65})[i]
	local y=({-2,-5,-5,-3,-2})[i]
	icons(b,i,(80-size)/2,y,size,size)
	local t=b.Label
	t.Text=({"Index","Shop","Garden","AIs","Throw"})[i]
	t.Position=U(-3,54) t.Size=U(86,23) t.TextSize=({19,19,17,19,18})[i]
	t.ZIndex=3
	letters(t,2.75,a[4])
end
return function(gui)
	local ui=gui.Actions
	local wallet=ui.Wallet
	local tabs={ui.Equipment.Tab1,ui.Equipment.Tab2,ui.Garden.Tab3,ui.Garden.Tab4,ui.Garden.Launch}
	for i,b in tabs do
		for _,v in b:GetChildren() do if v.Name=="Symbol" then v:Destroy() end end
		panel(b,i)
	end
	for _,child in {wallet,wallet.PC} do
		for _,v in child:GetChildren() do if v.Name=="Symbol" then v:Destroy() end end
	end
	icons(wallet,9,-2,-2,46,46)
	icons(wallet,6,-2,45,46,46)
	icons(wallet.PC,7,0,0,40,40)
	letters(wallet.Reach,3.2,"09152E")
	letters(wallet.Coins,3.3,"0B3208")
	wallet.Reach.TextColor3=C("58B8FF") wallet.Reach.TextSize=28
	wallet.Coins.TextColor3=C("93FF13") wallet.Coins.TextSize=31
	local sheet=gui.Inspect
	for _,v in {sheet.WindowName,sheet.Title,sheet.Close.Cross,ui.TapHint,ui.Timing.Needle.Value} do letters(v,2.65) end
	for _,v in gui:GetDescendants() do
		if v:IsA("TextLabel") and (v.Name=="Caption" or v.Name=="Guide" or v:IsDescendantOf(gui.Discover)) then
			v.FontFace=font
		end
	end
	local header=sheet.Header
	if not header:FindFirstChild("Gloss") then shine(header) end
	local emblem=sheet.Emblem
	emblem.BackgroundTransparency=1
	emblem.UIStroke.Enabled=false
	local touch=game:GetService("UserInputService").TouchEnabled
	ui.Equipment.Position=UDim2.new(0,10,.5,touch and -12 or 0)
	ui.Garden.Position=UDim2.new(1,-10,.5,touch and -12 or 0)
	for i,b in tabs do
		b.Position=U(0,92*(i<=2 and i-1 or i-3)-(touch and 0 or 22))
	end
	local function styleSlot(slot)
		if not slot.Parent or not slot:IsA("GuiButton") or not slot.Name:match("^Slot") or slot:FindFirstChild("Glow") then return end
		local halo=Instance.new("Frame")
		halo.Name="Glow" halo.BackgroundTransparency=1 halo.Size=U(76,76) halo.ZIndex=1
		for j=0,9 do
			local ray=Instance.new("Frame")
			ray.AnchorPoint=Vector2.new(.5,.5) ray.Position=U(38,37) ray.Size=U(65,4)
			ray.BorderSizePixel=0 ray.Rotation=j*18 ray.BackgroundTransparency=.86 ray.BackgroundColor3=C("FFDDA8")
			local k=NumberSequenceKeypoint.new
			local gradient=Instance.new("UIGradient")
			gradient.Transparency=NumberSequence.new({k(0,1),k(.5,.1),k(1,1)}) gradient.Parent=ray
			ray.Parent=halo
		end
		halo.Parent=slot
		for _,o in slot:GetChildren() do
			if o:IsA("ViewportFrame") or o:IsA("TextLabel") then o.ZIndex=2 end
			if o:IsA("TextLabel") then o.FontFace=font end
		end
	end
	for _,slot in ui.Hotbar:GetChildren() do styleSlot(slot) end
	if not ui.Hotbar:GetAttribute("Themed") then
		ui.Hotbar:SetAttribute("Themed",true)
		ui.Hotbar.ChildAdded:Connect(function(slot) task.defer(styleSlot,slot) end)
	end
end
