local w=workspace.NeuroGarden local V=Vector3.new
for _,m in {w,game.ServerStorage.EmptyYard} do
	for _,p in m:GetDescendants() do
		if p.Name=="Upright" then p.Size-=V(0,.4,0) p.Position+=V(0,.2,0)
		elseif p.Parent==w.Grove and p:IsA("BasePart") and math.abs(p.Position.Z-50)<2.5 and math.abs((p.Position.X+7+44)%88-44)<3 then p.Position-=V(0,0,14) end
	end
end
for _,p in workspace.NeuroGarden.Grove:GetChildren() do if math.abs(p.Position.Z-49)<.05 and math.abs((p.Position.X-37+44)%88-44)<3 then p.Position-=Vector3.new(0,0,14) end end
for _,g in {workspace.NeuroGarden,game.ServerStorage.EmptyYard} do for _,p in g:GetDescendants() do if p:IsA("Part") and p:FindFirstChild("Print") and p.Parent.Name=="Yard" then p.BackSurface=Enum.SurfaceType.Smooth p.FrontSurface=Enum.SurfaceType.Smooth end end end
